import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/membership_subscribe_service.dart';
import 'payment_method_tile.dart';

class PaymentMethodStep extends StatelessWidget {
  final bool loading;
  final List<StorePaymentMethodItem> methods;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  const PaymentMethodStep({
    super.key,
    required this.loading,
    required this.methods,
    required this.selectedId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (loading) {
      return const SkeletonList(count: 3, leading: 44);
    }
    if (methods.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            t.tr('membership_no_methods'),
            style: const TextStyle(color: AppColors.textHint),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: methods.length,
      separatorBuilder: (_, index) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final m = methods[i];
        final selected = selectedId == m.id;
        return PaymentMethodTile(
          method: m,
          selected: selected,
          onTap: () => onSelect(m.id),
        );
      },
    );
  }
}
