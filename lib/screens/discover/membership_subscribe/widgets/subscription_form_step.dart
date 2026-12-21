import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/membership_subscribe_service.dart';

class SubscriptionFormStep extends StatelessWidget {
  final StorePaymentMethodItem? method;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController detailsController;
  final File? receipt;
  final bool uploading;
  final VoidCallback onPickReceipt;
  final VoidCallback onRemoveReceipt;

  const SubscriptionFormStep({
    super.key,
    required this.method,
    required this.nameController,
    required this.phoneController,
    required this.detailsController,
    required this.receipt,
    required this.uploading,
    required this.onPickReceipt,
    required this.onRemoveReceipt,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (method != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.bannerBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.bannerBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${t.tr('membership_transfer_to')}: ${method!.name}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.bannerText,
                    ),
                  ),
                  if (method!.instructions != null &&
                      method!.instructions!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        method!.instructions!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  if (method!.parsedAccountDetails != null)
                    ...method!.parsedAccountDetails!.entries.map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '${e.key}: ${e.value}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],
          _fieldLabel(t.tr('membership_your_name')),
          _textField(nameController, t.tr('membership_your_name_hint')),
          const SizedBox(height: 14),
          _fieldLabel(t.tr('membership_sender_phone')),
          _textField(
            phoneController,
            t.tr('membership_phone_hint'),
            TextInputType.phone,
          ),
          const SizedBox(height: 14),
          _fieldLabel(t.tr('membership_details')),
          _textField(
            detailsController,
            t.tr('membership_details_hint'),
            TextInputType.multiline,
            3,
          ),
          const SizedBox(height: 14),
          _fieldLabel(t.tr('membership_upload_receipt')),
          GestureDetector(
            onTap: uploading ? null : onPickReceipt,
            child: Container(
              width: double.infinity,
              height: 160,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.divider,
                  style: BorderStyle.solid,
                ),
              ),
              child: receipt != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(receipt!, fit: BoxFit.cover),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: onRemoveReceipt,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: AppColors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                color: AppColors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.cloud_upload_outlined,
                          size: 38,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          uploading
                              ? t.tr('membership_uploading')
                              : t.tr('membership_pick_image'),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.tr('membership_receipt_hint'),
            style: const TextStyle(fontSize: 11, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
  );

  Widget _textField(
    TextEditingController c,
    String hint, [
    TextInputType type = TextInputType.text,
    int lines = 1,
  ]) {
    return TextField(
      controller: c,
      keyboardType: type,
      maxLines: lines,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
    );
  }
}
