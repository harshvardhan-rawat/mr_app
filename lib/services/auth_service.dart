import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 1. Get (or create) a Unique ID for this specific phone/tablet
  Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString('device_unique_id');

    if (deviceId == null) {
      deviceId = const Uuid().v4(); // Generate a random unique ID
      await prefs.setString('device_unique_id', deviceId);
    }
    return deviceId;
  }

  // 2. The Login Logic (Using Transactions for Atomicity)
  Future<String?> loginWithCode(String code) async {
    try {
      // Release a code left over from an offline logout before taking a new one
      await retryPendingRelease();

      final String deviceId = await getDeviceId();

      return await _db.runTransaction<String?>((transaction) async {
        // A. Find the code in Database
        final QuerySnapshot result = await _db
            .collection('access_codes')
            .where('code', isEqualTo: code)
            .limit(1)
            .get();

        if (result.docs.isEmpty) {
          return "Invalid Access Code.";
        }

        final DocumentSnapshot doc = result.docs.first;
        final DocumentReference docRef = doc.reference;

        // B. Re-read document inside transaction for safety
        final DocumentSnapshot freshDoc = await transaction.get(docRef);
        final data = freshDoc.data() as Map<String, dynamic>;

        final bool isActive = data['is_active'] ?? false;
        final String currentDevice = data['current_device_id'] ?? "";

        // C. Check if active on ANOTHER device
        if (isActive && currentDevice != deviceId) {
          return "Code already active on another device. Logout there first.";
        }

        // D. Success! Mark as active on THIS device
        transaction.update(docRef, {
          'is_active': true,
          'current_device_id': deviceId,
          'last_login': FieldValue.serverTimestamp(),
        });

        // Save locally - this is outside the DB transaction but safe to do here
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_code', code);

        return null; // No error
      });
    } catch (e) {
      return "Connection Error: $e";
    }
  }

  static const String _pendingReleaseKey = 'pending_code_release';

  // 3. The Logout Logic
  /// Releases this device's access code in Firestore.
  ///
  /// Returns true when the code was released (or there was nothing to
  /// release). Returns false when Firestore couldn't be reached: the code is
  /// then kept locally and marked for release, and [retryPendingRelease]
  /// releases it later (it runs automatically before the next login).
  Future<bool> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final String? code = prefs.getString('user_code');

    if (code == null) {
      await prefs.remove(_pendingReleaseKey);
      return true;
    }

    try {
      final String deviceId = await getDeviceId();

      // Find code and release it in Firestore
      final QuerySnapshot result = await _db
          .collection('access_codes')
          .where('code', isEqualTo: code)
          .limit(1)
          .get();

      if (result.docs.isNotEmpty) {
        final docRef = result.docs.first.reference;
        await _db.runTransaction((transaction) async {
          final fresh = await transaction.get(docRef);
          final data = fresh.data() as Map<String, dynamic>? ?? {};
          // Only release the code if THIS device holds it, so logging out
          // here never kicks out another device that is using the code now.
          if ((data['current_device_id'] ?? '') == deviceId) {
            transaction.update(docRef, {
              'is_active': false,
              'current_device_id': "",
            });
          }
        });
      }
    } catch (e) {
      debugPrint('Firestore logout error: $e');
      // Keep user_code so the release can be retried later.
      await prefs.setBool(_pendingReleaseKey, true);
      return false;
    }

    // ONLY remove auth-related keys, NOT prefs.clear() which wipes everything!
    await prefs.remove('user_code');
    await prefs.remove(_pendingReleaseKey);
    // Note: We keep device_unique_id so the device remains consistent if they log back in
    return true;
  }

  /// Retries releasing a code whose logout happened while offline.
  Future<void> retryPendingRelease() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_pendingReleaseKey) ?? false) {
      await logout();
    }
  }
}
