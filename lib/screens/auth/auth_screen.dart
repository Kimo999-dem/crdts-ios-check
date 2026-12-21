import 'dart:async';

import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../main_widgets/themes/themes.dart';
import '../../main_widgets/lottie_loading_overlay.dart';
import '../../services/auth_service.dart';
import 'otp_verification_screen.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_banner.dart';
import 'widgets/auth_welcome_section.dart';
import 'widgets/auth_note_card.dart';
import 'widgets/auth_form_card.dart';
import 'widgets/auth_toggle_tabs.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/auth_login_button.dart';
import 'widgets/auth_footer.dart';
import '../../main_widgets/app_toast.dart';
import '../legal/legal.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = true;
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  /// Jumps straight to the code screen.
  ///
  /// `autoSend` stays false on purpose: `/auth/login` and `/auth/register` both
  /// already call `issueOtp` and answer `otp_sent: true`. Asking the OTP screen
  /// to send as well delivered a second code, and because `checkOtp` only
  /// compares the newest row, the first code the user typed always failed.
  void _goToOtp(String phone) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => OtpVerificationScreen(phone: phone)),
    );
  }

  void _handleLogin() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) return;
    LottieLoadingOverlay.show(context);
    try {
      final result = await AuthService.login(phone: phone);
      if (!mounted) return;
      LottieLoadingOverlay.hide(context);
      _goToOtp(result.phone);
    } catch (e) {
      if (!mounted) return;
      LottieLoadingOverlay.hide(context);
      _showError(e);
    }
  }

  void _handleCreateAccount() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    if (name.isEmpty || phone.isEmpty) return;
    // Show the loader BEFORE the request: the button used to look dead for
    // the whole round-trip, so nobody knew whether the account was created.
    LottieLoadingOverlay.show(context);
    try {
      final result = await AuthService.register(name: name, phone: phone);
      if (!mounted) return;
      LottieLoadingOverlay.hide(context);
      // The account exists now and /auth/register already sent the code, so go
      // straight to the code screen without asking it to send again.
      _goToOtp(result.phone);
    } catch (e) {
      if (!mounted) return;
      LottieLoadingOverlay.hide(context);
      _showError(e);
    }
  }

  void _showError(Object e) {
    final isTimeout = e is TimeoutException;
    AppToast.snack(
      context,
      SnackBar(
        content: Text(
          isTimeout
              ? AppLocalizations.of(context).tr('auth_timeout')
              : e.toString().replaceFirst('Exception: ', ''),
        ),
        backgroundColor: AppColors.error,
      ),
    );
  }

  Widget _phoneField() {
    final loc = AppLocalizations.of(context).tr;
    return AuthTextField(
      controller: _phoneController,
      label: loc('phone_label'),
      hint: loc('phone_placeholder'),
      icon: Icons.phone_outlined,
      keyboardType: TextInputType.phone,
    );
  }

  Widget _buildLoginContent() {
    return Column(
      key: const ValueKey('login'),
      children: [
        AuthFormCard(child: _phoneField()),
        const SizedBox(height: 24),
        AuthLoginButton(onPressed: _handleLogin, isLogin: true),
        const SizedBox(height: 12),
        const LegalConsentLine(),
        const SizedBox(height: 20),
        AuthFooter(
          onAction: () => setState(() => _isLogin = false),
          isLogin: true,
        ),
      ],
    );
  }

  Widget _buildRegisterContent() {
    final loc = AppLocalizations.of(context).tr;
    return Column(
      key: const ValueKey('register'),
      children: [
        AuthFormCard(
          child: Column(
            children: [
              AuthTextField(
                controller: _nameController,
                label: loc('name_label'),
                hint: loc('name_placeholder'),
                icon: Icons.person_outline,
              ),
              const SizedBox(height: 16),
              _phoneField(),
            ],
          ),
        ),
        const SizedBox(height: 24),
        AuthLoginButton(onPressed: _handleCreateAccount, isLogin: false),
        const SizedBox(height: 12),
        const LegalConsentLine(ar: 'بإنشاء الحساب', en: 'By creating an account'),
        const SizedBox(height: 20),
        AuthFooter(
          onAction: () => setState(() => _isLogin = true),
          isLogin: false,
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.authPageBg,
      body: SafeArea(
        child: Column(
          children: [
            const AuthHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    const AuthBanner(),
                    AuthWelcomeSection(isLogin: _isLogin),
                    const SizedBox(height: 32),
                    AuthToggleTabs(
                      isLogin: _isLogin,
                      onLoginTap: () => setState(() => _isLogin = true),
                      onRegisterTap: () => setState(() => _isLogin = false),
                    ),
                    const SizedBox(height: 24),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) {
                        return SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.08),
                            end: Offset.zero,
                          ).animate(animation),
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        );
                      },
                      child: _isLogin
                          ? _buildLoginContent()
                          : _buildRegisterContent(),
                    ),
                    const SizedBox(height: 24),
                    const AuthNoteCard(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
