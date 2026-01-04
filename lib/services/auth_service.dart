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

  // 3. The Logout Logic
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final String? code = prefs.getString('user_code');

    if (code != null) {
      try {
        // Find code and release it in Firestore
        final QuerySnapshot result = await _db
            .collection('access_codes')
            .where('code', isEqualTo: code)
            .limit(1)
            .get();

        if (result.docs.isNotEmpty) {
          await _db
              .collection('access_codes')
              .doc(result.docs.first.id)
              .update({
            'is_active': false,
            'current_device_id': "",
          });
        }
      } catch (e) {
        debugPrint('Firestore logout error: $e');
      }

      // ONLY remove auth-related keys, NOT prefs.clear() which wipes everything!
      await prefs.remove('user_code');
      // Note: We keep device_unique_id so the device remains consistent if they log back in
    }
  }
}
