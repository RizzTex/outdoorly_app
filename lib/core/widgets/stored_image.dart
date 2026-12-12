import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/file_storage_service.dart';

/// Renders an image from a Firestore data URI (`data:image/...;base64,...`),
/// a remote HTTP(S) URL, or an existing local file path, falling back to
/// [fallback] if unavailable.
class StoredImage extends StatelessWidget {
  const StoredImage({
    super.key,
    required this.source,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  final String? source;
  final Widget fallback;
  final BoxFit fit;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final FileStorageService storage = FileStorageService.instance;

    final Uint8List? memoryBytes = storage.decodeDataUri(source);
    if (memoryBytes != null) {
      return Image.memory(
        memoryBytes,
        fit: fit,
        width: width,
        height: height,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    if (storage.isRemoteUrl(source)) {
      return Image.network(
        source!,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    final File? file = storage.fileIfExists(source);
    if (file != null) {
      return Image.file(
        file,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return fallback;
  }
}
