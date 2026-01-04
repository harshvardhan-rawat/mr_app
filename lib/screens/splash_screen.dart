import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';
import 'dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(duration: const Duration(seconds: 2), vsync: this);
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Timer(const Duration(seconds: 1), () {
          _navigateBasedOnAuthState();
        });
      }
    });
    _controller.forward();
  }

  void _navigateBasedOnAuthState() {
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();

    // Wait for auth state to load if still loading
    if (authProvider.isLoading) {
      Timer(const Duration(milliseconds: 500), () {
        _navigateBasedOnAuthState();
      });
      return;
    }

    if (authProvider.isLoggedIn) {
      // Already logged in - go directly to Dashboard
      Navigator.pushReplacement(
          context, FadeRoute(page: const DashboardScreen()));
    } else {
      // Not logged in - go to Login
      Navigator.pushReplacement(context, FadeRoute(page: const LoginScreen()));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
            child: FadeTransition(
                opacity: _animation,
                child: getUniversalImage('assets/logo.png',
                    fit: BoxFit.contain))));
  }
}
