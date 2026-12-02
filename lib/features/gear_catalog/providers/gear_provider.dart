import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../models/gear_model.dart';

/// Owns the gear catalog. Works with or without Hive (falls back to an
/// in-memory seed list when the box is unavailable).
class GearProvider extends ChangeNotifier {
  GearProvider({Box<GearModel>? hiveBox}) : _box = hiveBox {
    _load();
  }

  final Box<GearModel>? _box;
  final List<GearModel> _gears = <GearModel>[];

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

    final GearModel gear = GearModel(
      id: 'gear_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      category: category,
      pricePerDay: pricePerDay,
      depositFee: depositFee < 0 ? 0 : depositFee,
      stock: stock,
      imagePath: imagePath,
      isAvailable: isAvailable,
    );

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

    final GearModel updated = gear.copyWith(
      name: name,
      depositFee: gear.depositFee < 0 ? 0 : gear.depositFee,
      isAvailable: gear.stock > 0 ? gear.isAvailable : false,
    );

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

    try {
      await _box?.put(updated.id, updated);
    } catch (e) {
      debugPrint('GearProvider.adjustStock persist failed: $e');
    }

    notifyListeners();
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
