import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../providers/auth_provider.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LayoutBuilder(builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 1000;
        final margin = isCompact ? 20.0 : 32.0;
        return SingleChildScrollView(
          padding: EdgeInsets.all(margin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Account Section
              const StaggeredItem(
                index: 0,
                child: Text("Account",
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
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.6)),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4))
                      ]),
                  child: Column(
                    children: [
                      _buildActionTile(context, "Log Out",
                          "Sign out of your account", Icons.logout, () async {
                        final authProvider = context.read<AuthProvider>();

                        // 1. Release the access code in Firebase
                        final released = await AuthService().logout();

                        // 2. Mark as logged out in state provider
                        await authProvider.logout();

                        if (!released && context.mounted) {
                          await showDialog<void>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                    title: const Text("Logged out offline"),
                                    content: const Text(
                                        "You're logged out on this device, but the "
                                        "access code couldn't be released because "
                                        "there's no connection. It will be released "
                                        "the next time you log in on this device. "
                                        "Until then, the code can't be used on "
                                        "another device."),
                                    actions: [
                                      TextButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          child: const Text("OK"))
                                    ],
                                  ));
                        }

                        if (context.mounted) {
                          Navigator.pushAndRemoveUntil(
                              context,
                              FadeRoute(page: const LoginScreen()),
                              (r) => false);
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
                      Text("Visual Pro CRM v2.2.0 (Optimized)",
                          style: TextStyle(
                              color: Colors.grey.shade400,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text("Performance optimized build",
                          style: TextStyle(
                              color: Colors.grey.shade300, fontSize: 11)),
                    ],
                  ),
                ),
              )
            ],
          ),
        );
      }),
    );
  }

  Widget _buildActionTile(BuildContext context, String title, String subtitle,
      IconData icon, VoidCallback onTap,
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
                        ? Colors.red.withValues(alpha: 0.1)
                        : const Color(0xFF5B58EB).withValues(alpha: 0.1),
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
