import 'package:flutter/material.dart';
import '../../../main_widgets/themes/themes.dart';

/// The white panel the auth fields sit in, matching the design frames.
///
/// It exists so the light-grey fields read against a white surface while the
/// page behind them is grey.
class AuthFormCard extends StatelessWidget {
  final Widget child;

  const AuthFormCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.authFormCardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.authFormCardBorder),
      ),
      child: child,
    );
  }
}
