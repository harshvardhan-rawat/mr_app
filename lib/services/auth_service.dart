import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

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

  // 2. The Login Logic
  Future<String?> loginWithCode(String code) async {
    try {
      final String deviceId = await getDeviceId();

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
      final data = doc.data() as Map<String, dynamic>;
      final bool isActive = data['is_active'] ?? false;
      final String currentDevice = data['current_device_id'] ?? "";

      // B. Check if active on ANOTHER device
      if (isActive && currentDevice != deviceId) {
        return "Code already active on another device. Logout there first.";
      }

      // C. Success! Mark as active on THIS device
      await _db.collection('access_codes').doc(doc.id).update({
        'is_active': true,
        'current_device_id': deviceId,
        'last_login': FieldValue.serverTimestamp(),
      });

      // Save locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_code', code);

      return null; // No error

    } catch (e) {
      return "Connection Error: $e";
    }
  }

  // 3. The Logout Logic
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final String? code = prefs.getString('user_code');

    if (code != null) {
      // Find code and release it
      final QuerySnapshot result = await _db
          .collection('access_codes')
          .where('code', isEqualTo: code)
          .limit(1)
          .get();

      if (result.docs.isNotEmpty) {
        await _db.collection('access_codes').doc(result.docs.first.id).update({
          'is_active': false,
          'current_device_id': "",
        });
      }
      await prefs.clear();
    }
  }
}
