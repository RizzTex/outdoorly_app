import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Picks images with `image_picker`, copies them into app-private storage for
/// local preview, and encodes them as compact `data:image/...;base64,...` URIs
/// when persisting to Firestore so every device can display uploaded photos.
class FileStorageService {
  FileStorageService._();
  static final FileStorageService instance = FileStorageService._();

  final ImagePicker _picker = ImagePicker();
  final Map<String, Uint8List> _memoryCache = <String, Uint8List>{};

  static const int _maxCacheEntries = 40;

  bool isDataUri(String? value) =>
      value != null && value.startsWith('data:image/');

  bool isRemoteUrl(String? value) =>
      value != null &&
      (value.startsWith('http://') || value.startsWith('https://'));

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
        maxWidth: 720,
        imageQuality: 60,
      );
      if (picked == null) return null;

      final String? dirPath = await ensurePhotoDir();
      if (dirPath == null) return picked.path;

      final String ext = p.extension(picked.path).isNotEmpty
          ? p.extension(picked.path)
          : '.jpg';
      final String fileName = 'img_${DateTime.now().millisecondsSinceEpoch}$ext';
      final String destination = p.join(dirPath, fileName);

      await File(picked.path).copy(destination);
      return destination;
    } catch (_) {
      return null;
    }
  }

  /// Converts a local file path into a `data:image/...;base64,...` URI so it
  /// can be stored inside Firestore and rendered on any device.
  ///
  /// Remote URLs and existing data URIs are returned unchanged. Throws a
  /// [FormatException] if the file exceeds [maxBytes] (to stay safely below
  /// Firestore's 1 MiB document limit).
  Future<String?> encodeForDatabase(
    String? pathOrUrl, {
    int maxBytes = 450000,
  }) async {
    if (pathOrUrl == null || pathOrUrl.trim().isEmpty) return null;
    final String value = pathOrUrl.trim();
    if (isDataUri(value) || isRemoteUrl(value)) return value;

    final File file = File(value);
    if (!await file.exists()) return null;

    final Uint8List bytes = await file.readAsBytes();
    if (bytes.length > maxBytes) {
      throw const FormatException(
        'Ukuran foto terlalu besar untuk disimpan. Pilih foto yang lebih kecil.',
      );
    }

    final String ext = p.extension(value).toLowerCase();
    final String mime = ext == '.png'
        ? 'image/png'
        : ext == '.webp'
            ? 'image/webp'
            : 'image/jpeg';

    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  /// Decodes and caches bytes from a `data:image/...;base64,...` URI.
  Uint8List? decodeDataUri(String? value) {
    if (!isDataUri(value)) return null;
    final String key = value!;
    final Uint8List? cached = _memoryCache[key];
    if (cached != null) return cached;

    final int commaIndex = key.indexOf(',');
    if (commaIndex == -1 || commaIndex >= key.length - 1) return null;

    try {
      final Uint8List decoded = base64Decode(key.substring(commaIndex + 1));
      if (_memoryCache.length >= _maxCacheEntries) {
        _memoryCache.remove(_memoryCache.keys.first);
      }
      _memoryCache[key] = decoded;
      return decoded;
    } catch (_) {
      return null;
    }
  }

  /// Best-effort delete (ignores missing files and remote/data URIs).
  Future<void> deleteImage(String? path) async {
    if (path == null || path.isEmpty || isDataUri(path) || isRemoteUrl(path)) {
      return;
    }
    try {
      final File file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore
    }
  }

  /// `File` only when the path is a local path that exists on this device.
  File? fileIfExists(String? path) {
    if (path == null || path.isEmpty || isDataUri(path) || isRemoteUrl(path)) {
      return null;
    }
    final File file = File(path);
    return file.existsSync() ? file : null;
  }

  /// `true` when [source] points to a renderable image (data URI, URL, or
  /// an existing local file).
  bool hasImage(String? source) {
    if (source == null || source.isEmpty) return false;
    if (isDataUri(source)) return decodeDataUri(source) != null;
    if (isRemoteUrl(source)) return true;
    return fileIfExists(source) != null;
  }
}
