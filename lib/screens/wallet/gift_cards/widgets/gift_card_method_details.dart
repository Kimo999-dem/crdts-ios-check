import 'package:flutter/material.dart';
import '../../../../config/api_config.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/membership_subscribe_service.dart';

class GiftCardMethodDetails extends StatelessWidget {
  final StorePaymentMethodItem method;

  const GiftCardMethodDetails({super.key, required this.method});

  @override
  Widget build(BuildContext context) {
    final details = method.parsedAccountDetails;
    final qr = details?['qr_image']?.toString() ?? details?['qr']?.toString();
    final instructions =
        method.instructions ?? details?['instructions']?.toString();

    final hasImage = method.imageUrl != null && method.imageUrl!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasImage)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    ApiConfig.assetUrl(method.imageUrl!),
                    height: 120,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          if (qr != null && qr.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    ApiConfig.assetUrl(qr),
                    height: 160,
                    width: 160,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.qr_code_2,
                      size: 80,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
              ),
            ),
          if (details != null)
            ...details.entries
                .where(
                  (e) =>
                      e.key != 'qr_image' &&
                      e.key != 'qr' &&
                      e.key != 'instructions',
                )
                .map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            e.key.replaceAll('_', ' '),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: SelectableText(
                            e.value?.toString() ?? '',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          if (instructions != null && instructions.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              instructions,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
