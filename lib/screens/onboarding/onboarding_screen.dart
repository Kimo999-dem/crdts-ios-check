import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widgets/onboarding_art.dart';

const _seenKey = 'onboarding_seen';

/// The onboarding shows once, the first time the app is opened by someone who is not signed in.
Future<bool> onboardingSeen() async {
  try {
    return (await SharedPreferences.getInstance()).getBool(_seenKey) ?? false;
  } catch (_) {
    return true; // never keep anyone from the sign-in because storage failed
  }
}

Future<void> markOnboardingSeen() async {
  try {
    await (await SharedPreferences.getInstance()).setBool(_seenKey, true);
  } catch (_) {}
}

const _page = Color(0xFFFAFBF5);
const _ink = Color(0xFF1B1C16);
const _muted = Color(0xFF74766B);
const _orange = Color(0xFFF75C0A);
const _yellow = Color(0xFFFFE133);
const _line = Color(0xFFE7E8DE);

class _Texts {
  final String skip, back, next, start, title1, title2, body, badge;
  const _Texts({required this.skip, required this.back, required this.next, required this.start, required this.title1, required this.title2, required this.body, required this.badge});
}

List<_Texts> _texts(bool ar) => ar
    ? const [
        _Texts(skip: 'تخطّي', back: 'رجوع', next: 'التالي', start: 'ابدأ مع كريدتس', title1: 'بتشتري من محلات؟', title2: 'خلّيها ترجعلك.', body: 'جمع نقاط وكاش باك من المتاجر المشاركة،\nوشوف رصيدك عند كل متجر في ماي كريدتس.', badge: '+ ١٠٠ نقطة'),
        _Texts(skip: 'تخطّي', back: 'رجوع', next: 'التالي', start: 'ابدأ مع كريدتس', title1: 'عند الكاشير؟', title2: 'استخدم رصيدك.', body: 'من ماي كريدتس، اختار المتجر والمزايا اللي تناسبك.\nورّي الكود للكاشير عشان تستخدمها في طلبك.', badge: 'تمّ المسح'),
      ]
    : const [
        _Texts(skip: 'Skip', back: 'Back', next: 'Next', start: 'Start with Crdts', title1: 'Shopping at stores?', title2: 'Make it pay you back.', body: 'Collect points and cashback at participating stores,\nand see your balance at each one in My Crdts.', badge: '+ 100 points'),
        _Texts(skip: 'Skip', back: 'Back', next: 'Next', start: 'Start with Crdts', title1: 'At the till?', title2: 'Use your balance.', body: 'In My Crdts, pick the store and the perks you want.\nShow the code to the cashier to use them on your order.', badge: 'Scanned'),
      ];

class OnboardingScreen extends StatefulWidget {
  /// What happens after the last page or «skip»; by default the sign-in.
  final VoidCallback? onDone;
  const OnboardingScreen({super.key, this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  final _pages = PageController();
  late final AnimationController _loop = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
  late final AnimationController _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  int _index = 0;
  bool _finishing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // a phone set to reduce motion gets the finished pictures, still
    if (MediaQuery.of(context).disableAnimations) {
      _loop.stop();
      _loop.value = 0.65;
      _enter.value = 1;
    } else if (!_loop.isAnimating) {
      _loop.repeat();
      _enter.forward();
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _loop.dispose();
    _enter.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    await markOnboardingSeen();
    if (!mounted) return;
    if (widget.onDone != null) {
      widget.onDone!();
    } else {
      Navigator.of(context).pushReplacementNamed('/auth');
    }
  }

  void _go(int page) => _pages.animateToPage(page, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);

  void _changed(int page) {
    setState(() => _index = page);
    if (!MediaQuery.of(context).disableAnimations) {
      _enter.forward(from: 0);
      _loop
        ..reset()
        ..repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final texts = _texts(ar);
    final last = _index == texts.length - 1;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: PopScope(
        canPop: _index == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && _index > 0) _go(_index - 1);
        },
        child: Scaffold(
          backgroundColor: _page,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 9, 18, 24),
                  child: Row(
                    children: [
                      Image.asset(ar ? 'assets/pics/credits_ar.png' : 'assets/pics/credits_en.png', height: 34, fit: BoxFit.contain, semanticLabel: 'Crdts'),
                      const Spacer(),
                      if (_index == 0)
                        _Pill(key: const Key('onboarding-skip'), onTap: _finish, child: Text(texts[0].skip, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _muted)))
                      else
                        _Pill(
                          key: const Key('onboarding-back'),
                          onTap: () => _go(_index - 1),
                          round: true,
                          child: Icon(Icons.chevron_left_rounded, color: _ink, size: 22, semanticLabel: texts[_index].back),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: texts.length,
                    onPageChanged: _changed,
                    itemBuilder: (context, i) => _Slide(index: i, count: texts.length, texts: texts[i], loop: _loop, enter: _enter, active: i == _index),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                  child: SizedBox(
                    height: 58,
                    width: double.infinity,
                    child: ElevatedButton(
                      key: const Key('onboarding-next'),
                      onPressed: last ? _finish : () => _go(_index + 1),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _ink,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 10),
                          Expanded(child: Text(last ? texts[_index].start : texts[_index].next, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                          Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(color: _yellow, shape: BoxShape.circle),
                            // points onwards: left in Arabic, right in English
                            child: const Icon(Icons.arrow_forward_rounded, color: _ink, size: 18),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  final bool round;
  const _Pill({super.key, required this.onTap, required this.child, this.round = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: StadiumBorder(side: const BorderSide(color: _line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minWidth: round ? 38 : 54, minHeight: 38),
          padding: EdgeInsets.symmetric(horizontal: round ? 0 : 16),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  final int index;
  final int count;
  final _Texts texts;
  final Animation<double> loop;
  final Animation<double> enter;
  final bool active;
  const _Slide({required this.index, required this.count, required this.texts, required this.loop, required this.enter, required this.active});

  /// Slides up into place just after the picture.
  Widget _rise(double from, Widget child) => AnimatedBuilder(
        animation: enter,
        child: child,
        builder: (context, child) {
          final v = !active ? 1.0 : Curves.easeOutCubic.transform(((enter.value - from) / (1 - from)).clamp(0.0, 1.0));
          return Opacity(opacity: v, child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: child));
        },
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // under the header as in the design; on a short phone the picture is what shrinks
          Flexible(
            child: AspectRatio(
              aspectRatio: artSize.width / artSize.height,
              child: AnimatedBuilder(
                animation: Listenable.merge([loop, enter]),
                builder: (context, _) => index == 0
                    ? WalletArt(key: const Key('onboarding-art-wallet'), t: loop.value, enter: enter.value, badge: texts.badge)
                    : TillArt(key: const Key('onboarding-art-till'), t: loop.value, enter: enter.value, scanned: texts.badge),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              // the dots start on the reading side, the counter on the other
              for (var i = 0; i < count; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  margin: const EdgeInsetsDirectional.only(end: 6),
                  width: i == index ? 32 : 9,
                  height: 5,
                  decoration: BoxDecoration(color: i == index ? _orange : const Color(0xFFD9DACF), borderRadius: BorderRadius.circular(4)),
                ),
              const Spacer(),
              Text('0${index + 1} / 0$count', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _muted)),
            ],
          ),
          const SizedBox(height: 18),
          _rise(
            .2,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(fit: BoxFit.scaleDown, child: Text(texts.title1, maxLines: 1, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: _ink, height: 1.35))),
                FittedBox(fit: BoxFit.scaleDown, child: Text(texts.title2, maxLines: 1, style: const TextStyle(fontSize: 31, fontWeight: FontWeight.w800, color: _ink, height: 1.3))),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _rise(.35, Text(texts.body, style: const TextStyle(fontSize: 13, color: _muted, height: 1.75))),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
