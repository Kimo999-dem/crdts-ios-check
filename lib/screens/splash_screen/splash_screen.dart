import 'dart:async';
import 'package:flutter/material.dart';
import '../../config/token_storage.dart';
import '../../services/profile_service.dart';
import '../../services/notification_service.dart';
import '../auth/otp_verification_screen.dart';
import '../onboarding/onboarding_screen.dart';
import 'widgets/splash_animation.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    debugPrint('[splash] checkAuth start');
    await Future.delayed(const Duration(seconds: 3));
    final token = await getToken();
    debugPrint('[splash] token present: ${token != null}');
    if (!mounted) return;

    if (token == null) {
      // first time in the app: the onboarding, between the splash and the sign-in
      final seen = await onboardingSeen();
      if (!mounted) return;
      if (!seen) {
        debugPrint('[splash] first launch -> onboarding');
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const OnboardingScreen()));
        return;
      }
      debugPrint('[splash] no token -> /auth');
      Navigator.of(context).pushReplacementNamed('/auth');
      return;
    }

    // someone already signed in has no use for it, not even after signing out
    markOnboardingSeen();
    NotificationService.syncLocale();

    try {
      // Belt and suspenders on top of the service-level timeout: the splash
      // must NEVER hang forever. On timeout we fall through to /auth, and the
      // breadcrumb above tells us exactly which step stalled.
      debugPrint('[splash] fetching profile...');
      final profile = await ProfileService.getProfile().timeout(
        const Duration(seconds: 25),
      );
      debugPrint('[splash] profile ok: ${profile != null}');
      if (!mounted) return;

      if (profile == null || profile['user_id'] == null) {
        Navigator.of(context).pushReplacementNamed('/auth');
        return;
      }

      final roles =
          (profile['roles'] as List?)?.map((e) => e.toString()).toList() ?? [];
      final isCustomer =
          roles.contains('customer') &&
          !roles.contains('admin') &&
          !roles.contains('staff') &&
          !roles.contains('super_admin');
      final verified =
          profile['phone_verified'] == 1 || profile['phone_verified'] == true;

      if (isCustomer && !verified) {
        final phone = (profile['phone'] as String? ?? '').trim();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => OtpVerificationScreen(phone: phone, autoSend: true),
          ),
        );
      } else {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    } catch (e) {
      debugPrint('[splash] checkAuth failed ($e) -> /auth');
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/auth');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [const SplashAnimation()],
        ),
      ),
    );
  }
}
