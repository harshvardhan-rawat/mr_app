import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/common_widgets.dart';
import '../../providers/app_state.dart';
import 'login_screen.dart';
import 'dart:ui' as ui;

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StaggeredItem(
              index: 0,
              child: const Text("Account",
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1F36))),
            ),
            const SizedBox(height: 16),
            StaggeredItem(
              index: 1,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.6)),
                    boxShadow: [
                      BoxShadow(
                          color: const Color(0xFF5B58EB).withOpacity(0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 5))
                    ]),
                child: Column(
                  children: [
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
            ),
            const SizedBox(height: 40),
            StaggeredItem(
              index: 2,
              child: Center(
                child: Column(
                  children: [
                    Text("Visual Pro CRM v2.1.0",
                        style: TextStyle(
                            color: Colors.grey.shade400,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            )
          ],
        ),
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
                        ? Colors.red.withOpacity(0.1)
                        : const Color(0xFF5B58EB).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon,
                    color:
                        isDestructive ? Colors.red : const Color(0xFF5B58EB))),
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
