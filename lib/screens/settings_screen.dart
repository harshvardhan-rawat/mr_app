import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _darkMode = false;
  bool _notifications = true;
  bool _biometric = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Preferences",
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1F36))),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 15,
                        offset: const Offset(0, 5))
                  ]),
              child: Column(
                children: [
                  _buildSwitchTile(
                      "Dark Mode",
                      "Use dark theme across the app",
                      _darkMode,
                      (v) => setState(() => _darkMode = v),
                      Icons.dark_mode_outlined),
                  const Divider(),
                  _buildSwitchTile(
                      "Notifications",
                      "Receive updates about visits",
                      _notifications,
                      (v) => setState(() => _notifications = v),
                      Icons.notifications_none_rounded),
                  const Divider(),
                  _buildSwitchTile(
                      "Biometric Login",
                      "Use FaceID / Fingerprint",
                      _biometric,
                      (v) => setState(() => _biometric = v),
                      Icons.fingerprint),
                ],
              ),
            ),
            const SizedBox(height: 32),
            const Text("Account",
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1F36))),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 15,
                        offset: const Offset(0, 5))
                  ]),
              child: Column(
                children: [
                  _buildActionTile("Edit Profile", "Change name, contact info",
                      Icons.person_outline, () => {}),
                  const Divider(),
                  _buildActionTile("Change Password", "Update your access code",
                      Icons.lock_outline, () => {}),
                  const Divider(),
                  _buildActionTile(
                      "Log Out", "Sign out of your account", Icons.logout,
                      () async {
                    await AuthService().logout();
                    if (context.mounted) {
                      Navigator.pushAndRemoveUntil(context,
                          FadeRoute(page: const LoginScreen()), (r) => false);
                    }
                  }, isDestructive: true),
                ],
              ),
            ),
            const SizedBox(height: 40),
            Center(
              child: Column(
                children: [
                  Text("Visual Pro CRM v2.1.0",
                      style: TextStyle(
                          color: Colors.grey.shade400,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text("Made for High Performance Teams",
                      style:
                          TextStyle(color: Colors.grey.shade300, fontSize: 12)),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile(String title, String subtitle, bool value,
      Function(bool) onChanged, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: const Color(0xFF4E5AE8))),
          const SizedBox(width: 16),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                Text(subtitle,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12))
              ])),
          Switch(
              value: value,
              onChanged: onChanged,
              activeColor: Theme.of(context).primaryColor)
        ],
      ),
    );
  }

  Widget _buildActionTile(
      String title, String subtitle, IconData icon, VoidCallback onTap,
      {bool isDestructive = false}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: isDestructive
                        ? Colors.red.shade50
                        : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon,
                    color:
                        isDestructive ? Colors.red : const Color(0xFF4E5AE8))),
            const SizedBox(width: 16),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDestructive ? Colors.red : Colors.black87)),
                  Text(subtitle,
                      style:
                          TextStyle(color: Colors.grey.shade500, fontSize: 12))
                ])),
            Icon(Icons.chevron_right, color: Colors.grey.shade300)
          ],
        ),
      ),
    );
  }
}
