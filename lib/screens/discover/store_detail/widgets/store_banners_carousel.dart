import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../config/api_config.dart';
import '../../../../services/socket_service.dart';
import '../../../../services/store_banner_service.dart';
import 'store_design.dart';

/// The store's banners: the merchant's picture and nothing else. The banner already carries whatever it has to
/// say, so no text is laid over it. Swipeable, rotating every 10 seconds, with pager dashes on the picture and a
/// tap that follows the banner's link. Live: `store-banners-change` refreshes it without a reopen.
/// With no banner there is nothing to show, so the block takes no room.
class StoreBannersCarousel extends StatefulWidget {
  final String businessId;
  final void Function(StoreBannerItem banner)? onTapBanner;

  const StoreBannersCarousel({
    super.key,
    required this.businessId,
    this.onTapBanner,
  });

  @override
  State<StoreBannersCarousel> createState() => _StoreBannersCarouselState();
}

class _StoreBannersCarouselState extends State<StoreBannersCarousel>
    with AutomaticKeepAliveClientMixin {
  final PageController _controller = PageController();
  List<StoreBannerItem> _banners = [];
  Timer? _timer;
  int _index = 0;

  /// Kept alive inside the store page's ListView so scrolling away and back
  /// does not blank the card until the next fetch.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _banners = StoreBannerService.cached(
      widget.businessId,
    ).where((b) => (b.imageUrl ?? '').isNotEmpty).toList();
    _load();
    SocketService.connect();
    SocketService.socket.on('store-banners-change', _onBannersChange);
  }

  @override
  void dispose() {
    _timer?.cancel();
    SocketService.socket.off('store-banners-change', _onBannersChange);
    SocketService.disconnect();
    _controller.dispose();
    super.dispose();
  }

  void _onBannersChange(dynamic payload) {
    final biz = payload is Map
        ? (payload['data'] is Map ? payload['data']['business_id'] : null)
        : null;
    if (biz != null && biz.toString() != widget.businessId) return;
    _load();
  }

  String _abs(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    return '${ApiConfig.serverUrl}$url';
  }

  Future<void> _load() async {
    try {
      final rows = await StoreBannerService.fetch(widget.businessId);
      if (!mounted) return;
      setState(() {
        _banners = rows.where((b) => (b.imageUrl ?? '').isNotEmpty).toList();
        if (_index >= _banners.length) _index = 0;
      });
      _startTimer();
      if (_banners.isNotEmpty && _controller.hasClients) {
        _controller.jumpToPage(_index);
      }
    } catch (_) {
      // No banners is a valid state: the card falls back to the store picture.
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (_banners.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_index + 1) % _banners.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_banners.isEmpty) return const SizedBox.shrink();
    final count = _banners.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        key: const Key('store-hero'),
        height: 170,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: StoreDesign.cream,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Stack(
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: count,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.onTapBanner?.call(_banners[i]),
                child: _picture(_banners[i]),
              ),
            ),
            if (count > 1)
              PositionedDirectional(
                bottom: 10,
                start: 0,
                end: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(count, (i) {
                    final active = i == _index;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      width: active ? 18 : 4,
                      height: 3,
                      decoration: BoxDecoration(
                        color: active
                            ? StoreDesign.orange
                            : Colors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The picture, filling the card edge to edge.
  Widget _picture(StoreBannerItem b) {
    final src = _abs(b.imageUrl);
    if (src.toLowerCase().endsWith('.svg')) {
      return SvgPicture.network(
        src,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }
    return Image.network(
      src,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => Container(color: StoreDesign.cream),
    );
  }
}
