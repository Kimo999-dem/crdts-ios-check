import 'dart:io';
import 'package:flutter/material.dart';
import '../../../main_widgets/themes/themes.dart';

class ProfileAvatar extends StatelessWidget {
  final File? imageFile;
  final VoidCallback onPickImage;

  const ProfileAvatar({super.key, this.imageFile, required this.onPickImage});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPickImage,
      child: Stack(
        children: [
          CircleAvatar(
            radius: 56,
            backgroundColor: AppColors.inputBorder,
            backgroundImage: imageFile != null ? FileImage(imageFile!) : null,
            child: imageFile == null
                ? const Icon(Icons.person, size: 48, color: AppColors.textHint)
                : null,
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: AppColors.buttonPrimary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.camera_alt,
                size: 18,
                color: AppColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
