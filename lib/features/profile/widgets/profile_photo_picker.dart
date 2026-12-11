import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

class ProfilePhotoPicker extends StatelessWidget {
  const ProfilePhotoPicker({
    super.key,
    required this.onTap,
    this.photoBytes,
  });

  final VoidCallback onTap;
  final Uint8List? photoBytes;

  @override
  Widget build(BuildContext context) {
    final bytes = photoBytes;

    return Semantics(
      button: true,
      label: bytes == null ? 'Add a profile photo' : 'Change profile photo',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 88,
          height: 88,
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: AppColors.surfaceVariant,
            shape: BoxShape.circle,
          ),
          child: bytes == null
              ? const Icon(Icons.add, size: 34, color: AppColors.primary)
              : Image.memory(bytes, fit: BoxFit.cover),
        ),
      ),
    );
  }
}