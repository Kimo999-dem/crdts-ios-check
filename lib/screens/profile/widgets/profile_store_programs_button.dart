import 'package:flutter/material.dart';

/// «برامج ولاء متاجرك» — cream row under the account card that opens the
/// stores the customer has visited, each with its own points and perks.
class ProfileStoreProgramsButton extends StatelessWidget {
  final VoidCallback onTap;

  const ProfileStoreProgramsButton({super.key, required this.onTap});

  static const _cream = Color(0xFFFFF3C9);
  static const _ink = Color(0xFF151512);
  static const _muted = Color(0xFF77776B);

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Material(
      color: _cream,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Image.asset('assets/pics/place.png', width: 44, height: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isAr
                          ? 'برامج ولاء متاجرك'
                          : 'Your stores\' loyalty programs',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAr
                          ? 'نقاطك ومزاياك لكل متجر على حدة'
                          : 'Your points and perks, store by store',
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                isAr ? Icons.chevron_left : Icons.chevron_right,
                size: 22,
                color: _ink,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
