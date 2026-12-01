import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Picks images with `image_picker` and copies them into app-private storage
/// so Hive only ever stores a stable local path (never a temp cache path).
class FileStorageService {
  FileStorageService._();
  static final FileStorageService instance = FileStorageService._();

  final ImagePicker _picker = ImagePicker();

  Future<String?> ensurePhotoDir() async {
    try {
      final Directory docs = await getApplicationDocumentsDirectory();
      final Directory dir = Directory(p.join(docs.path, 'outdoorly_photos'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir.path;
    } catch (_) {
      return null;
    }
  }

  /// Opens camera/gallery, downsizes the image and copies it into
  /// `<documents>/outdoorly_photos/img_<millis>.jpg`.
  /// Returns the saved path, or `null` when the user cancels / an error occurs.
  Future<String?> pickAndSaveImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return null;

      final String? dirPath = await ensurePhotoDir();
      if (dirPath == null) return null;

      final String fileName = 'img_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}';
      final String destination = p.join(dirPath, fileName);

      await File(picked.path).copy(destination);
      return destination;
    } catch (_) {
      return null;
    }
  }

  /// Best-effort delete (ignores missing files).
  Future<void> deleteImage(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final File file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore
    }
  }

  /// `File` only when the path really exists (prevents red-screen Image errors).
  File? fileIfExists(String? path) {
    if (path == null || path.isEmpty) return null;
    final File file = File(path);
    return file.existsSync() ? file : null;
  }
}
