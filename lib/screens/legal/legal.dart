import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../config/api_config.dart';
import '../../config/token_storage.dart';
import '../../main_widgets/themes/themes.dart';

/// What Google Play requires the app itself to offer: the privacy policy and terms, account deletion, and a clear
/// explanation before the location permission is asked.

const privacyUrl = 'https://crdts.app/privacy';
const termsUrl = 'https://crdts.app/terms';

bool _arabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

Future<void> openLegal(String url) async {
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

/// «By …, you agree to the Terms and the Privacy Policy.» with both tappable.
class LegalConsentLine extends StatefulWidget {
  /// The action, e.g. «بالمتابعة» / «By continuing».
  final String ar;
  final String en;
  const LegalConsentLine({
    super.key,
    this.ar = 'بالمتابعة',
    this.en = 'By continuing',
  });

  @override
  State<LegalConsentLine> createState() => _LegalConsentLineState();
}

class _LegalConsentLineState extends State<LegalConsentLine> {
  final _terms = TapGestureRecognizer()..onTap = () => openLegal(termsUrl);
  final _privacy = TapGestureRecognizer()..onTap = () => openLegal(privacyUrl);

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = _arabic(context);
    const link = TextStyle(
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
      color: AppColors.textPrimary,
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: isAr
                ? '${widget.ar} أنت توافق على '
                : '${widget.en} you agree to the ',
          ),
          TextSpan(
            text: isAr ? 'الشروط والأحكام' : 'Terms',
            style: link,
            recognizer: _terms,
          ),
          TextSpan(text: isAr ? ' و' : ' and the '),
          TextSpan(
            text: isAr ? 'سياسة الخصوصية' : 'Privacy Policy',
            style: link,
            recognizer: _privacy,
          ),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 11.5,
        height: 1.6,
        color: AppColors.textSecondary,
      ),
    );
  }
}

/// Asks for the location permission the way Play wants it: say what is read and why first, and only ask the system
/// after the person agrees. True when the app may read the location.
Future<bool> ensureLocationPermission(BuildContext context) async {
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.always ||
      permission == LocationPermission.whileInUse) {
    return true;
  }
  if (permission == LocationPermission.deniedForever || !context.mounted) {
    return false;
  }
  final isAr = _arabic(context);
  final agreed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialog) => AlertDialog(
      icon: const Icon(Icons.location_on_outlined),
      title: Text(isAr ? 'استخدام موقعك' : 'Using your location'),
      content: Text(
        isAr
            ? 'كريدتس بيقرأ موقع جهازك علشان يحدد عنوان التوصيل على الخريطة ويعرض أقرب فرع، وبيتبعت لخوادمنا وللمتجر اللي بتطلب منه. بنقراه وأنت فاتح التطبيق بس.'
            : 'Crdts reads your device location to set your delivery address on the map and show the nearest branch. It is sent to our servers and to the store you order from. It is read only while you use the app.',
        style: const TextStyle(height: 1.6, fontSize: 14),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: Text(isAr ? 'مش دلوقتي' : 'Not now'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialog).pop(true),
          child: Text(isAr ? 'موافق' : 'I agree'),
        ),
      ],
    ),
  );
  if (agreed != true) return false;
  permission = await Geolocator.requestPermission();
  return permission == LocationPermission.always ||
      permission == LocationPermission.whileInUse;
}

/// «حذف الحساب»: what goes, and the request itself.
class DeleteAccountScreen extends StatefulWidget {
  /// Replaces the request (tests). Returns true when it was received.
  final Future<bool> Function()? sender;
  const DeleteAccountScreen({super.key, this.sender});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  bool _agreed = false;
  bool _busy = false;
  bool _done = false;
  bool _failed = false;

  Future<bool> _send() async {
    try {
      final token = await getToken();
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/my-account/deletion-request'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({}),
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok = await (widget.sender ?? _send)();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _done = ok;
      _failed = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = _arabic(context);
    const body = TextStyle(
      fontSize: 14,
      height: 1.8,
      color: AppColors.textSecondary,
    );
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'حذف الحساب' : 'Delete account')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: _done
            ? [
                const Icon(Icons.check_circle_outline, size: 56),
                const SizedBox(height: 12),
                Text(
                  isAr
                      ? 'استلمنا طلبك. هنتأكد منك ونحذف الحساب وبياناته خلال ٣٠ يومًا.'
                      : 'We received your request. After confirming it is you, the account and its data are deleted within 30 days.',
                  textAlign: TextAlign.center,
                  style: body,
                ),
              ]
            : [
                Text(
                  isAr
                      ? 'هيتحذف حسابك وبياناتك الشخصية ونقاطك والكاش باك والمكافآت وبطاقات الولاء، ومش هينفع ترجعها. بعض سجلات الطلبات والمعاملات ممكن نحتفظ بيها للمدة اللي القانون يطلبها. التنفيذ خلال ٣٠ يومًا من تأكيد الطلب.'
                      : 'Your account, personal data, points, cashback, rewards and stamp cards will be deleted and cannot be restored. Some order and payment records may be kept as long as the law requires. This is done within 30 days of confirmation.',
                  style: body,
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  key: const Key('delete-agree'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _agreed,
                  onChanged: (v) => setState(() => _agreed = v ?? false),
                  title: Text(
                    isAr
                        ? 'أطلب حذف حسابي وبياناتي نهائيًا'
                        : 'I ask for my account and data to be deleted permanently',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                if (_failed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      isAr
                          ? 'ما قدرناش نبعت الطلب، حاول تاني.'
                          : 'The request could not be sent, try again.',
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                const SizedBox(height: 8),
                FilledButton(
                  key: const Key('delete-send'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: _agreed && !_busy ? _submit : null,
                  child: Text(isAr ? 'إرسال طلب الحذف' : 'Send deletion request'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => openLegal(privacyUrl),
                  child: Text(isAr ? 'سياسة الخصوصية' : 'Privacy Policy'),
                ),
              ],
      ),
    );
  }
}
