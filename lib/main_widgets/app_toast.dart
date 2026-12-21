import 'dart:async';

import 'package:flutter/material.dart';

import '../config/app_navigator.dart';
import 'themes/themes.dart';

/// The kind of message a toast carries; it picks the icon and its colour.
enum AppToastKind { info, success, error }

/// App notifications that slide in from the TOP of the screen, over whatever
/// page is open, instead of the default snack bar at the bottom.
///
/// [snack] takes the same `SnackBar` the old calls built, so a call site only
/// swaps `ScaffoldMessenger.of(context).showSnackBar(` for `AppToast.snack(context, `.
/// The bar's `backgroundColor` picks the kind (error red, success green), its
/// `content` is the message and its `action` becomes a small button.
class AppToast {
  AppToast._();

  static OverlayEntry? _entry;
  static _ToastController? _controller;

  /// Shows [message] at the top. Replaces the toast already on screen.
  static void show(
    BuildContext? context,
    String message, {
    AppToastKind kind = AppToastKind.info,
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _present(
      context,
      Text(message),
      kind,
      duration,
      actionLabel,
      onAction,
      SnackBar(content: Text(message)),
    );
  }

  /// Drop-in for `ScaffoldMessenger.of(context).showSnackBar(snackBar)`.
  static void snack(BuildContext? context, SnackBar bar) {
    final color = bar.backgroundColor;
    final kind = color == null
        ? AppToastKind.info
        : (color == AppColors.error || color == Colors.red)
        ? AppToastKind.error
        : (color == AppColors.success ||
              color == AppColors.successGreen ||
              color == Colors.green)
        ? AppToastKind.success
        : AppToastKind.info;
    final action = bar.action;
    _present(
      context,
      bar.content,
      kind,
      action == null && bar.duration == const Duration(milliseconds: 4000)
          ? const Duration(seconds: 3)
          : (action != null ? const Duration(seconds: 5) : bar.duration),
      action?.label,
      action?.onPressed,
      bar,
    );
  }

  /// Removes the toast at once and stops its timers (for tests and sign-out).
  static void reset() => _remove();

  static void dismiss() {
    final c = _controller;
    if (c == null) {
      _remove();
    } else {
      c.hide(_remove);
    }
  }

  static void _remove() {
    try {
      _entry?.remove();
    } catch (_) {}
    _entry = null;
    _controller = null;
  }

  static void _present(
    BuildContext? context,
    Widget content,
    AppToastKind kind,
    Duration duration,
    String? actionLabel,
    VoidCallback? onAction,
    SnackBar? fallback,
  ) {
    final overlay =
        appNavigatorKey.currentState?.overlay ??
        (context != null && context.mounted
            ? Overlay.maybeOf(context, rootOverlay: true)
            : null);
    if (overlay == null) {
      // No overlay to draw on (a bare test app): use the normal snack bar.
      if (context != null && context.mounted && fallback != null) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(fallback);
      }
      return;
    }
    _remove();
    final controller = _ToastController();
    _controller = controller;
    _entry = OverlayEntry(
      builder: (_) => _ToastView(
        controller: controller,
        content: content,
        kind: kind,
        actionLabel: actionLabel,
        onAction: onAction,
        onClose: dismiss,
        autoClose: duration,
      ),
    );
    overlay.insert(_entry!);
  }
}

class _ToastController {
  void Function(VoidCallback done)? _hide;
  void hide(VoidCallback done) {
    final h = _hide;
    if (h == null) {
      done();
    } else {
      _hide = null;
      h(done);
    }
  }
}

class _ToastView extends StatefulWidget {
  final _ToastController controller;
  final Widget content;
  final AppToastKind kind;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onClose;
  final Duration autoClose;

  const _ToastView({
    required this.controller,
    required this.content,
    required this.kind,
    required this.onClose,
    required this.autoClose,
    this.actionLabel,
    this.onAction,
  });

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    reverseDuration: const Duration(milliseconds: 200),
  );

  @override
  void initState() {
    super.initState();
    widget.controller._hide = (done) {
      if (!mounted) {
        done();
        return;
      }
      _anim.reverse().whenCompleteOrCancel(done);
    };
    _anim.forward();
    _timer = Timer(widget.autoClose, widget.onClose);
  }

  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  (IconData, Color, Color) get _style {
    switch (widget.kind) {
      case AppToastKind.success:
        return (Icons.check_rounded, const Color(0xFF1FA463), Colors.white);
      case AppToastKind.error:
        return (
          Icons.priority_high_rounded,
          const Color(0xFFE5484D),
          Colors.white,
        );
      case AppToastKind.info:
        return (
          Icons.notifications_active_rounded,
          const Color(0xFFFFE133),
          const Color(0xFF151512),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (icon, tint, onTint) = _style;
    final top = MediaQuery.paddingOf(context).top + 10;
    final curved = CurvedAnimation(
      parent: _anim,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return Positioned(
      top: top,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -1.4),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(
          opacity: curved,
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onClose,
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) < 0) widget.onClose();
              },
              child: Container(
                key: const Key('app-toast'),
                padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
                decoration: BoxDecoration(
                  color: const Color(0xFF151512),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: tint,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 19, color: onTint),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DefaultTextStyle(
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        child: widget.content,
                      ),
                    ),
                    if (widget.actionLabel != null) ...[
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () {
                          widget.onAction?.call();
                          widget.onClose();
                        },
                        child: Text(
                          widget.actionLabel!,
                          style: const TextStyle(
                            color: Color(0xFFFFE133),
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
