import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';

/// مربع «اختر الفرع» — كارت أبيض بالعنوان جواه + خانات الفروع
/// (ومش لازم يحصل أي فيضان حتى لو البيانات طويلة أو الفروع كتير).
class BranchPickerSection extends StatefulWidget {
  final bool loading;
  final List<Map<String, dynamic>> branches;
  final Map<String, double> distances;
  final String? selectedBranchId;
  final ValueChanged<String> onSelect;

  const BranchPickerSection({
    super.key,
    required this.loading,
    required this.branches,
    required this.distances,
    required this.selectedBranchId,
    required this.onSelect,
  });

  @override
  State<BranchPickerSection> createState() => _BranchPickerSectionState();
}

class _BranchPickerSectionState extends State<BranchPickerSection> {
  /// «عرض المزيد»: false = the nearest branch only (plus the one already chosen).
  bool _all = false;

  bool get loading => widget.loading;
  List<Map<String, dynamic>> get branches => widget.branches;
  Map<String, double> get distances => widget.distances;
  String? get selectedBranchId => widget.selectedBranchId;
  ValueChanged<String> get onSelect => widget.onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.tr('checkout_select_branch'),
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          if (loading)
            const SkeletonSection(lines: 2)
          else if (branches.isEmpty)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                t.tr('checkout_no_branches'),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            )
          else ...[
            ...(() {
              String? nearestId;
              double? minDist;
              distances.forEach((id, d) {
                if (minDist == null || d < minDist!) {
                  minDist = d;
                  nearestId = id;
                }
              });
              // nearest first; the collapsed list is the nearest branch alone (and the chosen one, if it is another)
              final ordered = [...branches]..sort((a, b) {
                  final da = distances[a['id'].toString()];
                  final db = distances[b['id'].toString()];
                  if (da == null && db == null) return 0;
                  if (da == null) return 1;
                  if (db == null) return -1;
                  return da.compareTo(db);
                });
              final firstId = nearestId ?? (ordered.isNotEmpty ? ordered.first['id'].toString() : null);
              final shown = _all
                  ? ordered
                  : ordered.where((b) {
                      final id = b['id'].toString();
                      return id == firstId || id == selectedBranchId;
                    }).toList();
              final hidden = ordered.length - shown.length;
              final cards = shown.map((b) {
                final id = b['id'].toString();
                final selected = selectedBranchId == id;
                final isNearest = id == nearestId;
                final name = b['name']?.toString() ?? '';
                final address = b['address']?.toString() ?? '';
                final phone = b['phone']?.toString() ?? '';
                final governorate = b['city']?.toString() ?? '';
                final dist = distances[id];
                final distanceText = dist != null
                    ? (isNearest
                          ? t
                                .tr('checkout_branch_nearest_distance')
                                .replaceAll('{dist}', dist.toStringAsFixed(1))
                          : t
                                .tr('checkout_branch_distance')
                                .replaceAll('{dist}', dist.toStringAsFixed(1)))
                    : null;
                return GestureDetector(
                  onTap: () => onSelect(id),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.orangeLight
                          : AppColors.grey100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.storefront_outlined,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? AppColors.accentDark
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (isNearest) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.orangeLight,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        t.tr('checkout_branch_nearest'),
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.accentDark,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (address.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  address,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                              if (phone.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.phone_outlined,
                                      size: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        '${t.tr('checkout_branch_phone')}: $phone',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              if (governorate.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_city_outlined,
                                      size: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        '${t.tr('checkout_governorate')}: $governorate',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              if (distanceText != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  distanceText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accentDark,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (selected)
                          const Padding(
                            padding: EdgeInsetsDirectional.only(start: 8),
                            child: Icon(
                              Icons.check_circle,
                              color: AppColors.accent,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }).toList();
              return [
                ...cards,
                if (hidden > 0 || (_all && ordered.length > 1))
                  Center(
                    child: TextButton.icon(
                      key: const Key('branches-toggle'),
                      onPressed: () => setState(() => _all = !_all),
                      icon: Icon(_all ? Icons.expand_less : Icons.expand_more, size: 18, color: AppColors.accentDark),
                      label: Text(
                        _all ? t.tr('checkout_branches_less') : '${t.tr('checkout_branches_more')} ($hidden)',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.accentDark),
                      ),
                    ),
                  ),
              ];
            })(),
          ],
        ],
      ),
    );
  }
}
