import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../../../core/utils/date_helpers.dart';
import '../../gear_catalog/models/gear_model.dart';
import '../../gear_catalog/providers/gear_provider.dart';
import '../../reminders/providers/reminder_provider.dart';
import '../models/rental_model.dart';

/// Rental transactions (active + history) and the rent/return flows.
class RentalProvider extends ChangeNotifier {
  RentalProvider({
    Box<RentalModel>? hiveBox,
    required GearProvider gearCatalog,
    required ReminderProvider reminders,
  })  : _box = hiveBox,
        _gearProvider = gearCatalog,
        _reminderProvider = reminders {
    _load();
  }

  final Box<RentalModel>? _box;
  final GearProvider _gearProvider;
  final ReminderProvider _reminderProvider;

  final List<RentalModel> _rentals = <RentalModel>[];

  List<RentalModel> get rentals => List<RentalModel>.unmodifiable(_rentals);

  /// Active = anything not returned, sorted by nearest end date.
  List<RentalModel> get activeRentals {
    final List<RentalModel> list = _rentals
        .where((RentalModel r) => r.status != RentalModel.statusReturned)
        .toList()
      ..sort((RentalModel a, RentalModel b) => a.endDate.compareTo(b.endDate));
    return List<RentalModel>.unmodifiable(list);
  }

  /// Finished = returned, newest first.
  List<RentalModel> get history {
    final List<RentalModel> list = _rentals
        .where((RentalModel r) => r.status == RentalModel.statusReturned)
        .toList()
      ..sort((RentalModel a, RentalModel b) => b.endDate.compareTo(a.endDate));
    return List<RentalModel>.unmodifiable(list);
  }

  RentalModel? get nextDue {
    final List<RentalModel> active = activeRentals;
    return active.isEmpty ? null : active.first;
  }

  int get activeCount => activeRentals.length;
  int get finishedCount => history.length;

  int get dueTodayCount => activeRentals
      .where((RentalModel r) => DateHelpers.daysLeft(r.endDate) == 0)
      .length;

  int get overDueCount => activeRentals
      .where((RentalModel r) => DateHelpers.daysLeft(r.endDate) < 0)
      .length;

  double get totalSpent =>
      _rentals.fold(0, (double sum, RentalModel r) => sum + r.totalPrice);

  /// `{ 'Tenda': 3, 'Masak': 2, ... }` for the analytics doughnut.
  Map<String, int> get categoryCounts {
    final Map<String, int> counts = <String, int>{};
    for (final RentalModel rental in _rentals) {
      final String category = _gearProvider.categoryOfTitle(rental.gearTitle);
      counts[category] = (counts[category] ?? 0) + 1;
    }
    return counts;
  }

  void _load() {
    try {
      final Box<RentalModel>? box = _box;
      if (box != null) {
        _rentals
          ..clear()
          ..addAll(box.values);
      }
      if (_rentals.isEmpty) {
        _rentals.addAll(_seedRentals());
      }
    } catch (e) {
      debugPrint('RentalProvider load failed: $e');
      if (_rentals.isEmpty) _rentals.addAll(_seedRentals());
    }
  }
  /// Creates a rental, decrements stock and schedules a return reminder.
  /// Returns `null` on success or a user-facing validation message.
  Future<String?> addRental({
    required GearModel gear,
    required String renterName,
    required DateTime startDate,
    required DateTime endDate,
    String? conditionPhotoBefore,
  }) async {
    if (renterName.trim().isEmpty) return 'Nama penyewa wajib diisi';
    if (gear.stock < 1 || !gear.isAvailable) {
      return 'Stok alat ini sedang tidak tersedia';
    }

    final DateTime start =
        DateTime(startDate.year, startDate.month, startDate.day);
    final DateTime end = DateTime(endDate.year, endDate.month, endDate.day);
    if (end.isBefore(start)) {
      return 'Tanggal kembali tidak boleh sebelum tanggal ambil';
    }

    final int days = _durationDays(start, end);
    final RentalModel rental = RentalModel(
      id: 'rent_${DateTime.now().millisecondsSinceEpoch}',
      renterName: renterName.trim(),
      gearTitle: gear.name,
      startDate: start,
      endDate: end,
      durationDays: days,
      totalPrice: gear.pricePerDay * days + gear.depositFee,
      deposit: gear.depositFee,
      status: start.isAfter(DateTime.now())
          ? RentalModel.statusBooked
          : RentalModel.statusActive,
      conditionPhotoBefore: conditionPhotoBefore,
    );

    _rentals.insert(0, rental);
    await _persist(rental);
    await _gearProvider.adjustStock(gear, -1);
    await _reminderProvider.addReminderForRental(
      rentalId: rental.id,
      gearTitle: gear.name,
      dueDate: end,
    );

    notifyListeners();
    return null;
  }

  /// Marks a rental as returned (after checklist + photo are captured).
  Future<void> returnRental(
    RentalModel rental, {
    required String conditionPhotoAfter,
  }) async {
    final int index =
        _rentals.indexWhere((RentalModel r) => r.id == rental.id);
    if (index == -1) return;

    final RentalModel updated = _rentals[index].copyWith(
      status: RentalModel.statusReturned,
      conditionPhotoAfter: conditionPhotoAfter,
    );
    _rentals[index] = updated;

    await _persist(updated);

    final GearModel? gear = _gearProvider.byTitle(updated.gearTitle);
    if (gear != null) {
      await _gearProvider.adjustStock(gear, 1);
    }
    await _reminderProvider.deactivateForRental(updated.id);

    notifyListeners();
  }

  /// Progress 0.0–1.0 of the nearest return (hero trail).
  double get nextDueProgress {
    final RentalModel? rental = nextDue;
    if (rental == null) return 0;
    final int percent = DateHelpers.rentalProgress(
      rental.startDate,
      rental.endDate,
    );
    return percent / 100;
  }

  Future<void> _persist(RentalModel rental) async {
    try {
      await _box?.put(rental.id, rental);
    } catch (e) {
      debugPrint('RentalProvider persist failed: $e');
    }
  }

  static int _durationDays(DateTime start, DateTime end) {
    final int raw = end.difference(start).inDays;
    return raw < 1 ? 1 : raw;
  }

  static String _iso(DateTime date) {
    final String month = date.month.toString().padLeft(2, '0');
    final String day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  String _isoOffset(int days) => _iso(DateTime.now().add(Duration(days: days)));

  // ---------------------------------------------------------------------
  // In-memory fallback seed (mirrors blueprint) when Hive is unavailable
  // ---------------------------------------------------------------------
  List<RentalModel> _seedRentals() {
    RentalModel build({
      required String id,
      required String renter,
      required String gearTitle,
      required int startOffset,
      required int endOffset,
      required int days,
      required double price,
      required double deposit,
      required String status,
    }) {
      return RentalModel(
        id: id,
        renterName: renter,
        gearTitle: gearTitle,
        startDate: DateTime.parse(_isoOffset(startOffset)),
        endDate: DateTime.parse(_isoOffset(endOffset)),
        durationDays: days,
        totalPrice: price * days + deposit,
        deposit: deposit,
        status: status,
      );
    }

    return <RentalModel>[
      build(id: 'rent_101', renter: 'Rama', gearTitle: 'Tenda Dome Kapasitas 4 Orang', startOffset: -1, endOffset: 1, days: 2, price: 35000, deposit: 50000, status: RentalModel.statusActive),
      build(id: 'rent_102', renter: 'Sinta', gearTitle: 'Carrier 60L Eiger', startOffset: -2, endOffset: 0, days: 2, price: 25000, deposit: 30000, status: RentalModel.statusActive),
      build(id: 'rent_103', renter: 'Dani', gearTitle: 'Kompor Portable + Nesting', startOffset: -5, endOffset: -2, days: 3, price: 15000, deposit: 25000, status: RentalModel.statusActive),
      build(id: 'rent_90', renter: 'Alya', gearTitle: 'Tenda Dome Kapasitas 4 Orang', startOffset: -20, endOffset: -18, days: 2, price: 35000, deposit: 50000, status: RentalModel.statusReturned),
      build(id: 'rent_91', renter: 'Bayu', gearTitle: 'Tenda Dome Kapasitas 4 Orang', startOffset: -22, endOffset: -20, days: 2, price: 35000, deposit: 50000, status: RentalModel.statusReturned),
      build(id: 'rent_92', renter: 'Citra', gearTitle: 'Tenda Ultralight 2 Orang', startOffset: -24, endOffset: -22, days: 2, price: 28000, deposit: 40000, status: RentalModel.statusReturned),
      build(id: 'rent_93', renter: 'Eko', gearTitle: 'Carrier 60L Eiger', startOffset: -26, endOffset: -24, days: 2, price: 25000, deposit: 30000, status: RentalModel.statusReturned),
      build(id: 'rent_94', renter: 'Fira', gearTitle: 'Carrier 60L Eiger', startOffset: -28, endOffset: -26, days: 2, price: 25000, deposit: 30000, status: RentalModel.statusReturned),
      build(id: 'rent_95', renter: 'Gita', gearTitle: 'Kompor Portable + Nesting', startOffset: -30, endOffset: -28, days: 2, price: 15000, deposit: 25000, status: RentalModel.statusReturned),
      build(id: 'rent_96', renter: 'Hadi', gearTitle: 'Kompor Portable + Nesting', startOffset: -32, endOffset: -30, days: 2, price: 15000, deposit: 25000, status: RentalModel.statusReturned),
    ];
  }



}
