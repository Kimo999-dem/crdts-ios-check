import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';

class GiftCardCashForm extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController messageController;
  final File? receipt;
  final VoidCallback onPickReceipt;

  const GiftCardCashForm({
    super.key,
    required this.nameController,
    required this.phoneController,
    required this.messageController,
    required this.receipt,
    required this.onPickReceipt,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      children: [
        TextField(
          controller: nameController,
          decoration: InputDecoration(
            labelText: t.tr('gift_card_sender_name'),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: phoneController,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: t.tr('gift_card_sender_phone'),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: messageController,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: t.tr('gift_card_message'),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: onPickReceipt,
          child: Container(
            height: 130,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.inputBorder),
            ),
            child: receipt != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(receipt!, fit: BoxFit.cover),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.upload_file,
                        size: 32,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        t.tr('gift_card_upload_receipt'),
                        style: const TextStyle(
                          color: AppColors.textHint,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
