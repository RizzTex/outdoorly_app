import 'package:hive_flutter/hive_flutter.dart';

import '../../features/gear_catalog/models/gear_model.dart';
import '../../features/rentals/models/rental_model.dart';
import '../../features/reminders/models/reminder_model.dart';

/// Manages the Hive boxes: `gears`, `rentals`, `reminders` + a `meta` box used
/// for schema bookkeeping. Every init/seed call is guarded with try/catch so
/// native plugin failures never crash `runApp()`.
class HiveService {
  HiveService._();
  static final HiveService instance = HiveService._();

  static const String _gearsBoxName = 'gears';
  static const String _rentalsBoxName = 'rentals';
  static const String _remindersBoxName = 'reminders';
  static const String _metaBoxName = 'meta';

  /// v1 = the old 11-field rental layout, v2 = the business-spec 17-field
  /// layout. The two are byte-incompatible (index 3 changed from `DateTime` to
  /// `String gearId`), so v1 data is dropped and reseeded instead of migrated
  /// field by field.
  ///
  /// Field 17 (`quantity`) was appended later and is read as `?? 1` when
  /// missing, so multi-unit support did **not** need a version bump.
  static const int rentalSchemaVersion = 2;

  Box<GearModel>? _gearsBox;
  Box<RentalModel>? _rentalsBox;
  Box<ReminderModel>? _remindersBox;
  Box<dynamic>? _metaBox;

  bool _ready = false;

  bool get isReady => _ready;
  Box<GearModel>? get gearsBox => _gearsBox;
  Box<RentalModel>? get rentalsBox => _rentalsBox;
  Box<ReminderModel>? get remindersBox => _remindersBox;
  Box<dynamic>? get metaBox => _metaBox;

  /// Initialize Hive, register adapters, open boxes and run migrations.
  Future<void> init() async {
    try {
      await Hive.initFlutter();

      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(GearModelAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(RentalModelAdapter());
      }
      if (!Hive.isAdapterRegistered(2)) {
        Hive.registerAdapter(ReminderModelAdapter());
      }

      _gearsBox = await Hive.openBox<GearModel>(_gearsBoxName);
      _rentalsBox = await Hive.openBox<RentalModel>(_rentalsBoxName);
      _remindersBox = await Hive.openBox<ReminderModel>(_remindersBoxName);
      _metaBox = await Hive.openBox<dynamic>(_metaBoxName);

      await _migrateRentalSchema();

      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  /// Drops rental/reminder records written with the old field layout.
  ///
  /// Rentals and reminders reference each other, so both boxes are cleared
  /// together; [seedIfEmpty] then restores the blueprint demo data.
  Future<void> _migrateRentalSchema() async {
    try {
      final int stored = (_metaBox?.get('rental_schema_version') as int?) ?? 1;
      if (stored >= rentalSchemaVersion) return;

      await _rentalsBox?.clear();
      await _remindersBox?.clear();
      await _metaBox?.put('rental_schema_version', rentalSchemaVersion);
    } catch (_) {
      // Best effort: providers fall back to in-memory seeds.
    }
  }

  /// Wipes legacy local Hive boxes left over from the pre-Firebase demo build.
  Future<void> clearLegacyBoxes() async {
    try {
      await init();
      await _gearsBox?.clear();
      await _rentalsBox?.clear();
      await _remindersBox?.clear();
      await _metaBox?.clear();
      await close();
    } catch (_) {
      // Best effort cleanup.
    }
  }

  /// Seed initial data (blueprint) only if all boxes are empty.
  Future<void> seedIfEmpty() async {
    if (!_ready) return;
    try {
      if (_gearsBox!.isNotEmpty ||
          _rentalsBox!.isNotEmpty ||
          _remindersBox!.isNotEmpty) {
        return;
      }
      await _seedGears();
      await _seedRentals();
      await _seedReminders();
    } catch (_) {
      // Swallow — app keeps running with whatever was seeded.
    }
  }

  // ---------------------------------------------------------------------
  // Blueprint seed data
  // ---------------------------------------------------------------------
  Future<void> _seedGears() async {
    final List<GearModel> gears = <GearModel>[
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
    for (final GearModel gear in gears) {
      await _gearsBox!.put(gear.id, gear);
    }
  }

  /// `yyyy-MM-dd` offset from today (negative = past).
  String _isoOffset(int days) {
    final DateTime d = DateTime.now().add(Duration(days: days));
    final String month = d.month.toString().padLeft(2, '0');
    final String day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$month-$day';
  }

  RentalModel _seedRental({
    required String id,
    required String renter,
    required String renterPhone,
    required String gearId,
    required String gearTitle,
    required int startOffset,
    required int endOffset,
    required int durationDays,
    required double pricePerDay,
    required double depositFee,
    String status = RentalModel.statusReturned,
  }) {
    final DateTime start = DateTime.parse(_isoOffset(startOffset));
    final DateTime end = DateTime.parse(_isoOffset(endOffset));
    return RentalModel(
      id: id,
      renterName: renter,
      renterPhone: renterPhone,
      gearId: gearId,
      gearTitle: gearTitle,
      startDate: start,
      endDate: end,
      durationDays: durationDays,
      pricePerDay: pricePerDay,
      totalPrice: pricePerDay * durationDays + depositFee,
      depositFee: depositFee,
      discountAmount: 0,
      lateFee: 0,
      status: status,
      paymentTimestamp: status == RentalModel.statusActive ? start : null,
    );
  }

  Future<void> _seedRentals() async {
    final List<RentalModel> rentals = <RentalModel>[
      // Active (blueprint: 3)
      _seedRental(
        id: 'rent_101',
        renter: 'Rama',
        renterPhone: '6281200000101',
        gearId: 'gear_001',
        gearTitle: 'Tenda Dome Kapasitas 4 Orang',
        startOffset: -1,
        endOffset: 1,
        durationDays: 2,
        pricePerDay: 35000,
        depositFee: 50000,
        status: RentalModel.statusActive,
      ),
      _seedRental(
        id: 'rent_102',
        renter: 'Sinta',
        renterPhone: '6281200000102',
        gearId: 'gear_003',
        gearTitle: 'Carrier 60L Eiger',
        startOffset: -2,
        endOffset: 0,
        durationDays: 2,
        pricePerDay: 25000,
        depositFee: 30000,
        status: RentalModel.statusActive,
      ),
      _seedRental(
        id: 'rent_103',
        renter: 'Dani',
        renterPhone: '6281200000103',
        gearId: 'gear_004',
        gearTitle: 'Kompor Portable + Nesting',
        startOffset: -5,
        endOffset: -2,
        durationDays: 3,
        pricePerDay: 15000,
        depositFee: 25000,
        status: RentalModel.statusActive,
      ),
      // Returned (blueprint: 7)
      _seedRental(
        id: 'rent_90',
        renter: 'Alya',
        renterPhone: '6281200000090',
        gearId: 'gear_001',
        gearTitle: 'Tenda Dome Kapasitas 4 Orang',
        startOffset: -20,
        endOffset: -18,
        durationDays: 2,
        pricePerDay: 35000,
        depositFee: 50000,
      ),
      _seedRental(
        id: 'rent_91',
        renter: 'Bayu',
        renterPhone: '6281200000091',
        gearId: 'gear_001',
        gearTitle: 'Tenda Dome Kapasitas 4 Orang',
        startOffset: -22,
        endOffset: -20,
        durationDays: 2,
        pricePerDay: 35000,
        depositFee: 50000,
      ),
      _seedRental(
        id: 'rent_92',
        renter: 'Citra',
        renterPhone: '6281200000092',
        gearId: 'gear_002',
        gearTitle: 'Tenda Ultralight 2 Orang',
        startOffset: -24,
        endOffset: -22,
        durationDays: 2,
        pricePerDay: 28000,
        depositFee: 40000,
      ),
      _seedRental(
        id: 'rent_93',
        renter: 'Eko',
        renterPhone: '6281200000093',
        gearId: 'gear_003',
        gearTitle: 'Carrier 60L Eiger',
        startOffset: -26,
        endOffset: -24,
        durationDays: 2,
        pricePerDay: 25000,
        depositFee: 30000,
      ),
      _seedRental(
        id: 'rent_94',
        renter: 'Fira',
        renterPhone: '6281200000094',
        gearId: 'gear_003',
        gearTitle: 'Carrier 60L Eiger',
        startOffset: -28,
        endOffset: -26,
        durationDays: 2,
        pricePerDay: 25000,
        depositFee: 30000,
      ),
      _seedRental(
        id: 'rent_95',
        renter: 'Gita',
        renterPhone: '6281200000095',
        gearId: 'gear_004',
        gearTitle: 'Kompor Portable + Nesting',
        startOffset: -30,
        endOffset: -28,
        durationDays: 2,
        pricePerDay: 15000,
        depositFee: 25000,
      ),
      _seedRental(
        id: 'rent_96',
        renter: 'Hadi',
        renterPhone: '6281200000096',
        gearId: 'gear_004',
        gearTitle: 'Kompor Portable + Nesting',
        startOffset: -32,
        endOffset: -30,
        durationDays: 2,
        pricePerDay: 15000,
        depositFee: 25000,
      ),
    ];
    for (final RentalModel rental in rentals) {
      await _rentalsBox!.put(rental.id, rental);
    }
  }

  Future<void> _seedReminders() async {
    final List<ReminderModel> reminders = <ReminderModel>[
      ReminderModel(
        id: 201,
        title: 'Kembalikan Tenda Dome (Sewa #101)',
        dueDate: DateTime.parse(_isoOffset(1)),
        isActive: true,
      ),
      ReminderModel(
        id: 202,
        title: 'Kembalikan Carrier 60L (Sewa #102)',
        dueDate: DateTime.parse(_isoOffset(0)),
        isActive: true,
      ),
    ];
    for (final ReminderModel reminder in reminders) {
      await _remindersBox!.put(reminder.id, reminder);
    }
  }

  Future<void> close() async {
    await _gearsBox?.close();
    await _rentalsBox?.close();
    await _remindersBox?.close();
    await _metaBox?.close();
    _ready = false;
  }
}
