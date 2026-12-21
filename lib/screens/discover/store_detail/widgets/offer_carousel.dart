import 'package:crdts/main_widgets/themes/themes.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../config/api_config.dart';
import '../../../../services/offer_service.dart';
import '../../../../services/event_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../offer_details/offer_details_screen.dart';
import 'event_details_sheet.dart';

class OfferCarousel extends StatefulWidget {
  final List<OfferItem> offers;
  final List<EventItem> events;
  final String businessId;

  const OfferCarousel({
    super.key,
    required this.offers,
    required this.events,
    required this.businessId,
  });

  @override
  State<OfferCarousel> createState() => _OfferCarouselState();
}

class _OfferCarouselState extends State<OfferCarousel> {
  late PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;

  List<Object> get _items => [...widget.offers, ...widget.events];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startAutoSlide();
  }

  @override
  void didUpdateWidget(OfferCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldLen = oldWidget.offers.length + oldWidget.events.length;
    final newLen = widget.offers.length + widget.events.length;
    if (newLen != oldLen) {
      _currentPage = 0;
      _pageController.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoSlide() {
    _timer?.cancel();
    if (_items.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final next = (_currentPage + 1) % _items.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();

    final width = MediaQuery.of(context).size.width;
    final height = width * 0.55;

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          PageView(
            controller: _pageController,
            onPageChanged: (i) => setState(() => _currentPage = i),
            children: [
              ...widget.offers.map((offer) => _buildOfferSlide(offer)),
              ...widget.events.map((e) => _buildEventSlide(e)),
            ],
          ),
          if (_items.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_items.length, (i) => _dot(i)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOfferSlide(OfferItem offer) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                OfferDetailsScreen(offer: offer, businessId: widget.businessId),
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (offer.imageUrl != null && offer.imageUrl!.isNotEmpty)
              Image.network(
                ApiConfig.assetUrl(offer.imageUrl!),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _placeholder(),
                loadingBuilder: (_, child, progress) {
                  if (progress == null) return child;
                  return _placeholder();
                },
              )
            else
              _placeholder(),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppColors.black.withValues(alpha: 0.6),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 32,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    offer.title,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (offer.description != null &&
                      offer.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      offer.description!,
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.85),
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    _discountText(offer),
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventSlide(EventItem e) {
    final t = AppLocalizations.of(context);
    return GestureDetector(
      onTap: () => showEventDetailsSheet(context, e, widget.businessId),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (e.imageUrl != null && e.imageUrl!.isNotEmpty)
              Image.network(
                ApiConfig.assetUrl(e.imageUrl!),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _eventPlaceholder(),
                loadingBuilder: (_, child, progress) {
                  if (progress == null) return child;
                  return _eventPlaceholder();
                },
              )
            else
              _eventPlaceholder(),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppColors.black.withValues(alpha: 0.6),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 32,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.successGreen,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      t.tr('event_live'),
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    e.title,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (e.description != null && e.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      e.description!,
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.85),
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    e.effectText(t),
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(int index) {
    final active = index == _currentPage;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 3),
      width: active ? 24 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: active
            ? AppColors.white
            : AppColors.white.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.grey300,
      child: const Center(
        child: Icon(
          Icons.local_offer_outlined,
          size: 48,
          color: AppColors.white54,
        ),
      ),
    );
  }

  Widget _eventPlaceholder() {
    return Container(
      color: AppColors.successDark,
      child: const Center(
        child: Icon(
          Icons.celebration_outlined,
          size: 48,
          color: AppColors.white54,
        ),
      ),
    );
  }

  String _discountText(OfferItem offer) {
    if (offer.discountType == 'percentage') {
      return '${offer.discountValue.toStringAsFixed(0)}% OFF';
    } else if (offer.discountType == 'fixed') {
      return '${offer.discountValue.toStringAsFixed(0)} EGP OFF';
    } else if (offer.discountType == 'buy_x_get_y') {
      return 'Buy X Get Y';
    }
    return '';
  }
}
