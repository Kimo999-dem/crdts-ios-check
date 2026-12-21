import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';
import '../../main_widgets/themes/themes.dart';
import '../../services/auth_service.dart';
import '../../main_widgets/app_toast.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String phone;
  final bool autoSend;

  /// Replaces the request that checks the code (tests).
  final Future<void> Function(String code)? verifier;

  const OtpVerificationScreen({
    super.key,
    this.phone = '',
    this.autoSend = false,
    this.verifier,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _codeController = TextEditingController();
  final _focusNode = FocusNode();
  bool _verifying = false;
  bool _resending = false;
  late String _phone;
  String? _pendingChangePhone;

  @override
  void initState() {
    super.initState();
    _phone = widget.phone;
    // The boxes are drawn from the controller, so focus alone needs a repaint.
    _focusNode.addListener(() => setState(() {}));
    // The design lands on this screen with the first box already live, so the
    // keypad is up without a tap.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
    if (widget.autoSend) {
      AuthService.sendOtp();
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _codeController.dispose();
    super.dispose();
  }

  /// The last digit signs the person in: no button to press. A pasted code does the same.
  void _onCodeChanged(String value) {
    setState(() {});
    if (value.trim().length == 6 && !_verifying) _verify();
  }

  Future<void> _verify() async {
    final code = _codeController.text.trim();
    if (code.length < 4 || _verifying) return;
    setState(() => _verifying = true);
    try {
      if (_pendingChangePhone != null) {
        await AuthService.confirmPhoneChange(_pendingChangePhone!, code);
      } else {
        await (widget.verifier ?? AuthService.verifyOtp)(code);
      }
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (r) => false);
    } catch (e) {
      if (!mounted) return;
      // A wrong code is cleared so the next one can be typed straight away (it signs in again at the sixth digit).
      _codeController.clear();
      setState(() => _verifying = false);
      AppToast.snack(
        context,
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    bool ok;
    try {
      if (_pendingChangePhone != null) {
        ok = await AuthService.requestPhoneChange(_pendingChangePhone!);
      } else {
        ok = await AuthService.sendOtp();
      }
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _resending = false);
    final loc = AppLocalizations.of(context);
    AppToast.snack(
      context,
      SnackBar(content: Text(loc.tr(ok ? 'otp_resent' : 'otp_resend_failed'))),
    );
  }

  void _changeNumber() {
    final ctrl = TextEditingController(text: _phone);
    bool busy = false;
    final loc = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                loc.tr('otp_new_phone_title'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  hintText: loc.tr('phone_placeholder'),
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final newPhone = ctrl.text.trim();
                          if (newPhone.isEmpty) return;
                          setSheet(() => busy = true);
                          try {
                            await AuthService.requestPhoneChange(newPhone);
                            if (ctx.mounted) Navigator.pop(ctx, newPhone);
                          } catch (e) {
                            setSheet(() => busy = false);
                            if (ctx.mounted) {
                              AppToast.snack(
                                ctx,
                                SnackBar(
                                  content: Text(
                                    e.toString().replaceFirst(
                                      'Exception: ',
                                      '',
                                    ),
                                  ),
                                ),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    loc.tr('otp_send_code'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).then((v) {
      if (v is String && v.isNotEmpty && mounted) {
        setState(() {
          _pendingChangePhone = v;
          _phone = v;
          _codeController.clear();
        });
        AppToast.snack(
          context,
          SnackBar(
            content: Text(AppLocalizations.of(context).tr('otp_code_sent_new')),
          ),
        );
      }
    });
  }

  /// Display-only grouping ("+20 127 454 9299"); the stored `_phone` stays
  /// exactly what the API sent, so verification and change-number keep
  /// submitting the raw value.
  String _formattedPhone() {
    final digits = _phone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    String national;
    if (digits.startsWith('20') && digits.length == 12) {
      national = digits.substring(2);
    } else if (digits.startsWith('0020')) {
      national = digits.substring(4);
    } else if (digits.startsWith('0') && digits.length == 11) {
      national = digits.substring(1);
    } else {
      return _phone;
    }
    if (national.length != 10) return _phone;
    return '+20 ${national.substring(0, 3)} ${national.substring(3, 6)} ${national.substring(6)}';
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final code = _codeController.text;
    final focusedIndex = _focusNode.hasFocus ? (code.length.clamp(0, 5)) : -1;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _heroCard(loc),
                const SizedBox(height: 28),
                Text(
                  loc.tr('otp_title'),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  loc.tr('otp_subtitle_whatsapp'),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 20),
                _phoneCard(loc),
                const SizedBox(height: 26),
                Text(
                  loc.tr('otp_code_label'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                _codeBoxes(code, focusedIndex),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _verifying ? null : _verify,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.authButtonPrimary,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _verifying
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : Text(
                            loc.tr('otp_verify'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      Text(
                        loc.tr('otp_not_received'),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      GestureDetector(
                        onTap: _resending ? null : _resend,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Text(
                            loc.tr('otp_resend'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.accent,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                _securityNote(loc),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heroCard(AppLocalizations loc) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: AppColors.authRegisterCardBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          // Text first: in RTL that puts it on the right and the artwork on the
          // left, which is where the design frame has them.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  loc.tr('otp_hero_title'),
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    height: 1.25,
                    color: AppColors.authRegisterCardText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  loc.tr('otp_hero_subtitle'),
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.authRegisterCardSub,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Image.asset('assets/pics/pin.png', width: 96, height: 96),
        ],
      ),
    );
  }

  Widget _phoneCard(AppLocalizations loc) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.authFormCardBorder, width: 1),
      ),
      child: Row(
        // spaceBetween, not a Spacer: a Spacer is itself a flex child and would
        // split the leftover width with the label, truncating "Change number".
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // The number is always read left-to-right, even in an RTL layout.
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              _formattedPhone(),
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: GestureDetector(
              onTap: _changeNumber,
              child: Text(
                loc.tr('otp_change_short'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Six boxes that read from one hidden [TextField]: the field keeps paste,
  /// the numeric keyboard and the existing submit-on-fill behaviour, while the
  /// boxes are pure presentation.
  ///
  /// The row is forced LTR: a code reads left-to-right even in an Arabic
  /// layout, so box #1 is the one on the left and the caret moves with it.
  Widget _codeBoxes(String code, int focusedIndex) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          Row(
            children: List.generate(6, (i) {
              final filled = i < code.length;
              final active = i == focusedIndex;
              return Expanded(
                child: Container(
                  height: 56,
                  margin: EdgeInsets.only(right: i == 5 ? 0 : 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: active ? AppColors.accent : AppColors.inputBorder,
                      width: active ? 1.6 : 1,
                    ),
                  ),
                  child: Text(
                    filled ? code[i] : '–',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: filled
                          ? AppColors.textPrimary
                          : AppColors.textHint,
                    ),
                  ),
                ),
              );
            }),
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0.01,
              child: TextField(
                controller: _codeController,
                focusNode: _focusNode,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: _onCodeChanged,
                onSubmitted: (_) => _verify(),
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                  // The app theme gives every field a filled, outlined look; here the surrounding box is the field.
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  filled: false,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _securityNote(AppLocalizations loc) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.authNoteBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Image.asset('assets/pics/Lock icon.png', width: 18, height: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              loc.tr('otp_security_note'),
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.5,
                fontWeight: FontWeight.w600,
                color: AppColors.authNoteText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
