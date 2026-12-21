import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../config/api_config.dart';
import '../../main_widgets/app_toast.dart';
import '../../services/partnership_page_service.dart';
import '../../services/store_service.dart';
import '../discover/store_detail/store_detail_screen.dart';
import '../discover/store_detail/widgets/store_design.dart';

/// The two stores of a partnership, side by side: logo, name and «بروفايل المتجر».
class PartnerStoreCards extends StatelessWidget {
  final List<PartnerStoreRef> stores;
  final void Function(PartnerStoreRef store) onOpen;
  const PartnerStoreCards({super.key, required this.stores, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Row(
      children: [
        for (var i = 0; i < stores.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              key: Key('partner-store-${stores[i].id}'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onOpen(stores[i]),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: StoreDesign.line)),
                child: Row(
                  children: [
                    PartnerLogo(url: stores[i].logoUrl, name: stores[i].name, size: 42),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(stores[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: StoreDesign.ink)),
                          const SizedBox(height: 2),
                          Text(isAr ? 'بروفايل المتجر' : 'Store profile', style: const TextStyle(fontSize: 11, color: StoreDesign.muted)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_left_rounded, size: 20, color: StoreDesign.muted),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class PartnerLogo extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  const PartnerLogo({super.key, required this.url, required this.name, this.size = 42});

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '؟' : String.fromCharCode(name.trim().runes.first);
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: StoreDesign.cream, shape: BoxShape.circle, border: Border.all(color: StoreDesign.hairline)),
      child: (url ?? '').isNotEmpty
          ? Image.network(ApiConfig.assetUrl(url!), fit: BoxFit.cover, errorBuilder: (_, _, _) => _letter(letter))
          : _letter(letter),
    );
  }

  Widget _letter(String l) => Center(child: Text(l, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: StoreDesign.ink)));
}

/// A picture from the dashboard, or [fallback] when there is none (or it cannot be loaded).
class PartnerPicture extends StatelessWidget {
  final String? url;
  final Widget fallback;
  final BoxFit fit;
  const PartnerPicture({super.key, required this.url, required this.fallback, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    if ((url ?? '').isEmpty) return fallback;
    return Image.network(ApiConfig.assetUrl(url!), fit: fit, errorBuilder: (_, _, _) => fallback);
  }
}

/// Opens a store's page from its id (the partner's profile, or where the order is placed).
Future<void> openPartnerStore(BuildContext context, PartnerStoreRef store) async {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  final nav = Navigator.of(context);
  try {
    final item = await StoreService.fetchById(store.id);
    nav.push(MaterialPageRoute(builder: (_) => StoreDetailScreen(store: item)));
  } catch (_) {
    if (context.mounted) AppToast.show(context, isAr ? 'تعذّر فتح المتجر الآن' : 'Could not open the store right now');
  }
}

Future<void> sharePartnerLink(String text, String url) async {
  await SharePlus.instance.share(ShareParams(text: '$text\n$url'));
}
