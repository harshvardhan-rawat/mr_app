import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/auth_service.dart';
import '../widgets/common_widgets.dart';
import '../utils.dart';
import 'dashboard_screen.dart';
import '../theme/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _codeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  String? _errorMessage;

  void _attemptLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      // Every code is validated against Firebase (no hard-coded bypass codes)
      String? error =
          await _authService.loginWithCode(_codeController.text.trim());

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (error == null) {
        // Mark as logged in using AuthProvider
        await context.read<AuthProvider>().login();

        if (mounted) {
          Navigator.pushReplacement(
              context, FadeRoute(page: const DashboardScreen()));
        }
      } else {
        setState(() {
          _errorMessage = error;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
        builder: (context, constraints) => (constraints.maxWidth < 700)
            ? _buildSmallScreenLayout()
            : _buildSplitScreenLayout());
  }

  Widget _buildSplitScreenLayout() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Row(
        children: [
          Expanded(
              flex: 2,
              child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: const AnimatedGradientBox()))),
          Expanded(
            flex: 3,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: 450,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StaggeredItem(
                          index: 0,
                          child: Container(
                              height: 80,
                              alignment: Alignment.centerLeft,
                              child: getUniversalImage('assets/croplogo.jpg',
                                  fit: BoxFit.contain))),
                      const SizedBox(height: 24),
                      const StaggeredItem(
                          index: 1,
                          child: Text("Access Portal",
                              style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary))),
                      const SizedBox(height: 8),
                      const StaggeredItem(
                          index: 2,
                          child: Text("Enter your unique access code to begin.",
                              style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 16))),
                      const SizedBox(height: 40),
                      StaggeredItem(
                          index: 3,
                          child: Form(
                              key: _formKey,
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (_errorMessage != null) ...[
                                      Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                              color: Colors.red.shade50,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                  color: Colors.red.shade200)),
                                          child: Row(children: [
                                            const Icon(Icons.error_outline,
                                                color: Colors.red),
                                            const SizedBox(width: 8),
                                            Expanded(
                                                child: Text(_errorMessage!,
                                                    style: TextStyle(
                                                        color: Colors
                                                            .red.shade800)))
                                          ])),
                                      const SizedBox(height: 20)
                                    ],
                                    TextFormField(
                                        controller: _codeController,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1.2),
                                        decoration: const InputDecoration(
                                            labelText: "Unique Access Code",
                                            hintText: "Enter your access code",
                                            prefixIcon: Icon(Icons.qr_code,
                                                color: AppColors.primary)),
                                        validator: (value) =>
                                            (value == null || value.isEmpty)
                                                ? 'Please enter code'
                                                : null),
                                    const SizedBox(height: 30),
                                    Container(
                                        height: 60,
                                        decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            gradient: const LinearGradient(
                                                colors: AppColors.blueGradient,
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight),
                                            boxShadow: [
                                              BoxShadow(
                                                  color: AppColors.primary
                                                      .withValues(alpha: 0.4),
                                                  blurRadius: 20,
                                                  offset: const Offset(0, 8))
                                            ]),
                                        child: ElevatedButton(
                                            onPressed: _isLoading
                                                ? null
                                                : _attemptLogin,
                                            style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    Colors.transparent,
                                                shadowColor: Colors.transparent,
                                                foregroundColor: Colors.white,
                                                shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            16))),
                                            child: _isLoading
                                                ? const SizedBox(
                                                    height: 24,
                                                    width: 24,
                                                    child:
                                                        CircularProgressIndicator(
                                                            color: Colors.white,
                                                            strokeWidth: 2))
                                                : const Text("Unlock Dashboard",
                                                    style: TextStyle(
                                                        fontSize: 18,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        letterSpacing: 0.5))))
                                  ]))),
                      const SizedBox(height: 30),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("Need access credentials?",
                                style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500)),
                            InkWell(
                              onTap: () => launchUrl(
                                  Uri.parse("https://wa.me/919999999999"),
                                  mode: LaunchMode.externalApplication),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                    color: const Color(0xFFE8F5E9),
                                    borderRadius: BorderRadius.circular(20)),
                                child: const Row(
                                  children: [
                                    Icon(Icons.chat_bubble_outline,
                                        size: 14, color: Color(0xFF2E7D32)),
                                    SizedBox(width: 6),
                                    Text("Contact Admin",
                                        style: TextStyle(
                                            color: Color(0xFF2E7D32),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12))
                                  ],
                                ),
                              ),
                            )
                          ],
                        ),
                      )
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallScreenLayout() {
    return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      getUniversalImage('assets/logo.png', fit: BoxFit.contain),
                      const SizedBox(height: 20),
                      const Text("Visual Pro",
                          style: TextStyle(
                              fontSize: 24, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 40),
                      Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24)),
                          child: Form(
                              key: _formKey,
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (_errorMessage != null)
                                      Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 10),
                                          child: Text(_errorMessage!,
                                              style: const TextStyle(
                                                  color: Colors.red))),
                                    TextFormField(
                                        controller: _codeController,
                                        decoration: const InputDecoration(
                                            labelText: "Access Code",
                                            prefixIcon: Icon(Icons.qr_code)),
                                        validator: (value) =>
                                            (value == null || value.isEmpty)
                                                ? 'Enter code'
                                                : null),
                                    const SizedBox(height: 20),
                                    ElevatedButton(
                                        onPressed:
                                            _isLoading ? null : _attemptLogin,
                                        style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primary,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 16)),
                                        child: _isLoading
                                            ? const Text("Verifying...")
                                            : const Text("Unlock Dashboard"))
                                  ]))),
                      const SizedBox(height: 30),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("Need access credentials?",
                                style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500)),
                            InkWell(
                              onTap: () => launchUrl(
                                  Uri.parse("https://wa.me/919999999999"),
                                  mode: LaunchMode.externalApplication),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                    color: const Color(0xFFE8F5E9),
                                    borderRadius: BorderRadius.circular(20)),
                                child: const Row(
                                  children: [
                                    Icon(Icons.chat_bubble_outline,
                                        size: 14, color: Color(0xFF2E7D32)),
                                    SizedBox(width: 6),
                                    Text("Contact Admin",
                                        style: TextStyle(
                                            color: Color(0xFF2E7D32),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12))
                                  ],
                                ),
                              ),
                            )
                          ],
                        ),
                      )
                    ]))));
  }
}
