import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../../../core/services/file_storage_service.dart';
import '../models/gear_model.dart';

/// Owns the gear catalog.
///
/// In production (`firestore != null`), streams gears from Cloud Firestore
/// scoped by session (`vendorId == uid` for vendors, full catalog for customers)
/// with no local dummy seeding. In tests (`firestore == null`), falls back to
/// Hive or an in-memory seed list.
class GearProvider extends ChangeNotifier {
  GearProvider({Box<GearModel>? hiveBox, this.firestore}) : _box = hiveBox {
    _load();
  }

  final Box<GearModel>? _box;
  final FirebaseFirestore? firestore;
  final List<GearModel> _gears = <GearModel>[];

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  bool _hasSynced = false;
  String? _uid;
  bool _isVendor = false;

  bool _loaded = false;
  bool get isLoaded => _loaded;

  List<GearModel> get gears => List<GearModel>.unmodifiable(_gears);

  List<String> get categories => GearModel.categories;

  List<GearModel> get availableGears => _gears
      .where((GearModel g) => g.isAvailable && g.stock > 0)
      .toList(growable: false);

  List<GearModel> byCategory(String category) {
    if (category == 'Semua') return gears;
    return List<GearModel>.unmodifiable(
      _gears.where((GearModel g) => g.category == category),
    );
  }

  GearModel? byId(String id) {
    for (final GearModel gear in _gears) {
      if (gear.id == id) return gear;
    }
    return null;
  }

  GearModel? byTitle(String title) {
    for (final GearModel gear in _gears) {
      if (gear.name == title) return gear;
    }
    return null;
  }

  /// Category for a rental that only stores `gearTitle`.
  String categoryOfTitle(String title) =>
      byTitle(title)?.category ?? 'Lainnya';

  void _load() {
    if (firestore != null) {
      // Production Firestore mode: wait for authenticated session, never seed dummy data.
      _loaded = true;
      return;
    }
    try {
      final Box<GearModel>? box = _box;
      if (box != null) {
        _gears
          ..clear()
          ..addAll(box.values);
      }
      if (_gears.isEmpty) {
        _gears.addAll(_seedGears());
      }
      _loaded = true;
    } catch (e) {
      debugPrint('GearProvider load failed: $e');
      if (_gears.isEmpty) {
        _gears.addAll(_seedGears());
      }
      _loaded = true;
    }
  }

  /// Subscribes to Firestore `gears` for the active user session.
  /// Guests (`uid == null`) and customers browse the public catalog; vendors
  /// see and manage only their own gears (`vendorId == uid`).
  void syncSession({required String? uid, required bool isVendor}) {
    if (firestore == null) return;
    if (_hasSynced && _uid == uid && _isVendor == isVendor) return;

    _subscription?.cancel();
    _subscription = null;
    _hasSynced = true;
    _uid = uid;
    _isVendor = isVendor;

    final Query<Map<String, dynamic>> query = (isVendor && uid != null)
        ? firestore!.collection('gears').where('vendorId', isEqualTo: uid)
        : firestore!.collection('gears');

    _subscription = query.snapshots().listen(
      (QuerySnapshot<Map<String, dynamic>> snapshot) {
        _gears
          ..clear()
          ..addAll(snapshot.docs.map(GearModel.fromFirestore));
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('GearProvider stream error: $e');
      },
    );
  }

  /// Adds a gear. Returns `null` on success or a user-facing error message.
  Future<String?> addGear({
    required String name,
    required String category,
    required double pricePerDay,
    required double depositFee,
    required int stock,
    bool isAvailable = true,
    String? imagePath,
  }) async {
    if (name.trim().isEmpty) return 'Nama alat wajib diisi';
    if (pricePerDay <= 0) return 'Harga per hari harus lebih dari 0';
    if (stock < 1) return 'Stok minimal 1';

    String? persistedImage = imagePath;
    if (firestore != null && imagePath != null && imagePath.isNotEmpty) {
      try {
        persistedImage =
            await FileStorageService.instance.encodeForDatabase(imagePath);
      } on FormatException catch (e) {
        return e.message;
      }
    }

    final GearModel gear = GearModel(
      id: 'gear_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      category: category,
      pricePerDay: pricePerDay,
      depositFee: depositFee < 0 ? 0 : depositFee,
      stock: stock,
      imagePath: persistedImage,
      isAvailable: isAvailable,
      vendorId: _uid ?? '',
    );

    if (firestore != null) {
      try {
        await firestore!.collection('gears').doc(gear.id).set(gear.toMap());
      } catch (e) {
        debugPrint('GearProvider.addGear Firestore failed: $e');
        return 'Gagal menyimpan alat ke database';
      }
      if (_gears.every((GearModel g) => g.id != gear.id)) {
        _gears.insert(0, gear);
        notifyListeners();
      }
      return null;
    }

    try {
      await _box?.put(gear.id, gear);
    } catch (e) {
      debugPrint('GearProvider.addGear persist failed: $e');
    }

    _gears.insert(0, gear);
    notifyListeners();
    return null;
  }

  /// Updates an existing gear in place (vendor "Edit Alat" flow).
  /// Returns `null` on success or a user-facing error message.
  ///
  /// Mirrors [addGear]'s validation, except an edit may drop the stock to `0`
  /// (sold out) — zero stock always forces `isAvailable` to `false` so the
  /// catalog card shows "Stok Habis".
  Future<String?> updateGear(GearModel gear) async {
    final int index = _gears.indexWhere((GearModel g) => g.id == gear.id);
    if (index == -1) return 'Alat tidak ditemukan';

    final String name = gear.name.trim();
    if (name.isEmpty) return 'Nama alat wajib diisi';
    if (gear.pricePerDay <= 0) return 'Harga per hari harus lebih dari 0';
    if (gear.stock < 0) return 'Stok tidak boleh negatif';

    String? persistedImage = gear.imagePath;
    if (firestore != null &&
        persistedImage != null &&
        persistedImage.isNotEmpty) {
      try {
        persistedImage = await FileStorageService.instance
            .encodeForDatabase(persistedImage);
      } on FormatException catch (e) {
        return e.message;
      }
    }

    final GearModel updated = gear.copyWith(
      name: name,
      depositFee: gear.depositFee < 0 ? 0 : gear.depositFee,
      imagePath: persistedImage,
      isAvailable: gear.stock > 0 ? gear.isAvailable : false,
    );

    if (firestore != null) {
      try {
        await firestore!
            .collection('gears')
            .doc(updated.id)
            .set(updated.toMap());
      } catch (e) {
        debugPrint('GearProvider.updateGear Firestore failed: $e');
        return 'Gagal memperbarui alat di database';
      }
      _gears[index] = updated;
      notifyListeners();
      return null;
    }

    _gears[index] = updated;

    try {
      await _box?.put(updated.id, updated);
    } catch (e) {
      debugPrint('GearProvider.updateGear persist failed: $e');
    }

    notifyListeners();
    return null;
  }

  /// Applies a stock delta (e.g. -1 on rent, +1 on return). Never below zero.
  ///
  /// `isAvailable` follows the stock automatically: reaching zero marks the
  /// gear unavailable (so the catalog shows "Stok Habis"), and a return always
  /// makes it available again.
  Future<void> adjustStock(GearModel gear, int delta) async {
    final int next = (gear.stock + delta).clamp(0, 9999);
    final bool available = delta > 0 ? true : next > 0;

    final int index = _gears.indexWhere((GearModel g) => g.id == gear.id);
    if (index == -1) return;
    if (_gears[index].stock == next && _gears[index].isAvailable == available) {
      return;
    }

    final GearModel updated =
        _gears[index].copyWith(stock: next, isAvailable: available);
    _gears[index] = updated;

    if (firestore != null) {
      try {
        await firestore!.collection('gears').doc(updated.id).update(
          <String, dynamic>{
            'stock': next,
            'isAvailable': available,
          },
        );
      } catch (e) {
        debugPrint('GearProvider.adjustStock Firestore failed: $e');
      }
      notifyListeners();
      return;
    }

    try {
      await _box?.put(updated.id, updated);
    } catch (e) {
      debugPrint('GearProvider.adjustStock persist failed: $e');
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  /// Replaces the whole catalog (used by Hive sync / tests).
  @visibleForTesting
  void replaceAll(List<GearModel> gears) {
    _gears
      ..clear()
      ..addAll(gears);
    notifyListeners();
  }

  static List<GearModel> _seedGears() => <GearModel>[
        GearModel(
          id: 'gear_001',
          name: 'Tenda Dome Kapasitas 4 Orang',
          category: 'Tenda',
          pricePerDay: 35000,
          depositFee: 50000,
          stock: 5,
        ),
        GearModel(
          id: 'gear_002',
          name: 'Tenda Ultralight 2 Orang',
          category: 'Tenda',
          pricePerDay: 28000,
          depositFee: 40000,
          stock: 3,
        ),
        GearModel(
          id: 'gear_003',
          name: 'Carrier 60L Eiger',
          category: 'Carrier',
          pricePerDay: 25000,
          depositFee: 30000,
          stock: 4,
        ),
        GearModel(
          id: 'gear_004',
          name: 'Kompor Portable + Nesting',
          category: 'Masak',
          pricePerDay: 15000,
          depositFee: 25000,
          stock: 6,
        ),
        GearModel(
          id: 'gear_005',
          name: 'Sleeping Bag Polar',
          category: 'Sleeping Bag',
          pricePerDay: 12000,
          depositFee: 20000,
          stock: 8,
        ),
        GearModel(
          id: 'gear_006',
          name: 'Headlamp 300 Lumen',
          category: 'Penerangan',
          pricePerDay: 8000,
          depositFee: 15000,
          stock: 10,
        ),
      ];
}
