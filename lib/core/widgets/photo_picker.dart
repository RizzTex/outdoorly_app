import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/config/app_colors.dart';
import '../services/file_storage_service.dart';

/// Dashed-style photo drop zone (tap to open the gallery).
///
/// Stores a path in app-private storage via [FileStorageService]; shows the
/// picked image immediately and never crashes on a deleted file.
class PhotoPicker extends StatelessWidget {
  const PhotoPicker({
    super.key,
    required this.path,
    required this.onChanged,
    required this.emptyLabel,
    this.changeLabel = 'Ganti foto',
    this.height = 120,
    this.source = ImageSource.gallery,
  });

  final String? path;
  final ValueChanged<String> onChanged;
  final String emptyLabel;
  final String changeLabel;
  final double height;

  /// Camera for on-the-spot inspection photos, gallery for catalog images.
  final ImageSource source;

  Future<void> _pick() async {
    final String? saved =
        await FileStorageService.instance.pickAndSaveImage(source: source);
    if (saved != null) onChanged(saved);
  }

  @override
  Widget build(BuildContext context) {
    final File? file = FileStorageService.instance.fileIfExists(path);
    final bool hasImage = file != null;

    return GestureDetector(
      onTap: _pick,
      child: Container(
        height: height,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: hasImage ? AppColors.surface : AppColors.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: hasImage
                ? AppColors.tealLight.withValues(alpha: 0.6)
                : const Color(0xFF9CC4BF),
            width: 1.5,
          ),
        ),
        child: hasImage
            ? Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.file(file, fit: BoxFit.cover),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      color: AppColors.ink.withValues(alpha: 0.55),
                      child: Text(
                        changeLabel,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  const Icon(
                    Icons.photo_camera_outlined,
                    size: 26,
                    color: AppColors.mute,
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      emptyLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: AppColors.mute),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
