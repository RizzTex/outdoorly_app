import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../../../core/services/file_storage_service.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/utils/phone_helper.dart';
import '../../gear_catalog/models/gear_model.dart';
import '../../gear_catalog/providers/gear_provider.dart';
import '../../reminders/providers/reminder_provider.dart';
import '../models/rental_model.dart';
import '../utils/late_fee_calculator.dart';
import '../utils/order_id_generator.dart';
import '../utils/pricing_engine.dart';

/// Rental orders, the QRIS payment flow and the return/late-fee flow.
///
/// Every mutation is mirrored to the Hive `rentals` box so stock levels and
/// history survive an app restart. When Hive is unavailable (unit tests, native
/// failure) the same logic runs against an in-memory seed list.
class RentalProvider extends ChangeNotifier {
  RentalProvider({
    Box<RentalModel>? hiveBox,
    this.firestore,
    required GearProvider gearCatalog,
    required ReminderProvider reminders,
    Random? random,
  }) : _box = hiveBox,
       _gearProvider = gearCatalog,
       _reminderProvider = reminders,
       _random = random ?? Random() {
    _load();
  }

  final Box<RentalModel>? _box;
  final FirebaseFirestore? firestore;
  final GearProvider _gearProvider;
  final ReminderProvider _reminderProvider;
  final Random _random;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  String? _uid;
  bool _isVendor = false;

  final List<RentalModel> _rentals = <RentalModel>[];

  /// Order awaiting QRIS payment — lives in memory until the payment is
  /// confirmed, so an abandoned modal never reserves stock.
  RentalModel? _draft;

  List<RentalModel> get rentals => List<RentalModel>.unmodifiable(_rentals);

  RentalModel? get draft => _draft;

  /// Paid rentals that have not come back yet, nearest end date first.
  List<RentalModel> get activeRentals {
    final List<RentalModel> list =
        _rentals.where((RentalModel r) => r.isOpen).toList()..sort(
          (RentalModel a, RentalModel b) => a.endDate.compareTo(b.endDate),
        );
    return List<RentalModel>.unmodifiable(list);
  }

  /// Finished = returned, newest first.
  List<RentalModel> get history {
    final List<RentalModel> list =
        _rentals.where((RentalModel r) => r.isReturned).toList()..sort(
          (RentalModel a, RentalModel b) => b.endDate.compareTo(a.endDate),
        );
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

  /// Total paid by renters (includes deposit, excludes unpaid drafts).
  double get totalSpent => _rentals
      .where((RentalModel r) => !r.isPendingPayment)
      .fold(0.0, (double sum, RentalModel r) => sum + r.totalPrice);

  /// Late fees collected so far — surfaced on the return confirmation.
  double get totalLateFees =>
      _rentals.fold(0.0, (double sum, RentalModel r) => sum + r.lateFee);

  RentalModel? byId(String id) {
    for (final RentalModel rental in _rentals) {
      if (rental.id == id) return rental;
    }
    return null;
  }

  /// `{ 'Tenda': 3, 'Masak': 2, ... }` for the analytics doughnut.
  Map<String, int> get categoryCounts {
    final Map<String, int> counts = <String, int>{};
    for (final RentalModel rental in _rentals) {
      final String category =
          _gearProvider.byId(rental.gearId)?.category ??
          _gearProvider.categoryOfTitle(rental.gearTitle);
      counts[category] = (counts[category] ?? 0) + 1;
    }
    return counts;
  }

  void _load() {
    if (firestore != null) {
      // Production Firestore mode: rentals are streamed per authenticated account.
      return;
    }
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

  /// Subscribes to Firestore `rentals` scoped to the active account & role.
  void syncSession({required String? uid, required bool isVendor}) {
    if (firestore == null) return;
    if (_uid == uid && _isVendor == isVendor) return;

    _subscription?.cancel();
    _subscription = null;
    _uid = uid;
    _isVendor = isVendor;

    if (uid == null) {
      _rentals.clear();
      _draft = null;
      notifyListeners();
      return;
    }

    final Query<Map<String, dynamic>> query = isVendor
        ? firestore!.collection('rentals').where('vendorId', isEqualTo: uid)
        : firestore!.collection('rentals').where('customerId', isEqualTo: uid);

    _subscription = query.snapshots().listen(
      (QuerySnapshot<Map<String, dynamic>> snapshot) {
        _rentals
          ..clear()
          ..addAll(snapshot.docs.map(RentalModel.fromFirestore));
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('RentalProvider stream error: $e');
      },
    );
  }

  /// Builds (and remembers) a `pending_payment` order.
  ///
  /// [quantity] is the number of units rented in one transaction: the rental
  /// subtotal is multiplied by it, the deposit is charged per unit and
  /// [confirmPayment] deducts that many units from the stock.
  ///
  /// Nothing is persisted and no stock is reserved yet — [confirmPayment] does
  /// that once the simulated QRIS payment succeeds.
  /// Returns `null` on success or a user-facing validation message.
  Future<String?> createOrder({
    required GearModel gear,
    required String renterName,
    required String renterPhone,
    required DateTime startDate,
    required DateTime endDate,
    int quantity = 1,
    String? conditionPhotoBefore,
  }) async {
    final String name = renterName.trim();
    if (name.isEmpty) return 'Nama penyewa wajib diisi';

    final String? phone = PhoneHelper.normalize(renterPhone);
    if (phone == null) return 'Nomor WhatsApp tidak valid';

    if (quantity < 1) return 'Jumlah unit minimal 1';

    final GearModel latest = _gearProvider.byId(gear.id) ?? gear;
    // Check both the caller's snapshot (validated in the sheet) and the latest
    // catalog record (which may have sold out meanwhile).
    if (gear.stock < 1 ||
        !gear.isAvailable ||
        latest.stock < 1 ||
        !latest.isAvailable) {
      return 'Stok alat ini sedang tidak tersedia';
    }
    if (quantity > latest.stock) return 'Stok tersisa ${latest.stock} unit';

    final DateTime start = DateHelpers.toDateOnly(startDate);
    final DateTime end = DateHelpers.toDateOnly(endDate);
    if (end.isBefore(start)) {
      return 'Tanggal kembali tidak boleh sebelum tanggal ambil';
    }

    final int days = _durationDays(start, end);
    final RentalPricing pricing = PricingEngine.compute(
      pricePerDay: latest.pricePerDay,
      durationDays: days,
      depositFee: latest.depositFee,
      quantity: quantity,
    );

    String? persistedBeforePhoto = conditionPhotoBefore;
    if (firestore != null &&
        persistedBeforePhoto != null &&
        persistedBeforePhoto.isNotEmpty) {
      try {
        persistedBeforePhoto = await FileStorageService.instance
            .encodeForDatabase(persistedBeforePhoto, maxBytes: 300000);
      } on FormatException catch (e) {
        return e.message;
      }
    }

    final RentalModel order = RentalModel(
      id: _nextOrderId(),
      renterName: name,
      renterPhone: phone,
      gearId: latest.id,
      gearTitle: latest.name,
      startDate: start,
      endDate: end,
      durationDays: days,
      pricePerDay: latest.pricePerDay,
      totalPrice: pricing.total,
      // Stored per order (units × catalog deposit) so the refund maths and the
      // "Deposit Rp …" labels keep working for multi-unit rentals.
      depositFee: pricing.depositTotal,
      discountAmount: pricing.discountAmount,
      lateFee: 0,
      status: RentalModel.statusPendingPayment,
      conditionPhotoBefore: persistedBeforePhoto,
      quantity: quantity,
      customerId: _uid ?? '',
      vendorId: latest.vendorId,
    );

    _draft = order;
    notifyListeners();
    return null;
  }

  /// Simulated QRIS confirmation: activates the order, persists it, deducts
  /// stock and schedules the return reminder.
  /// Returns `null` on success or a user-facing message.
  Future<String?> confirmPayment(String orderId, {DateTime? paidAt}) async {
    final RentalModel? pending = _draft;
    if (pending == null || pending.id != orderId) {
      return 'Pesanan tidak ditemukan';
    }

    final GearModel? gear =
        _gearProvider.byId(pending.gearId) ??
        _gearProvider.byTitle(pending.gearTitle);
    if (gear == null) return 'Alat tidak ditemukan di katalog';
    if (gear.stock < 1 || !gear.isAvailable) {
      return 'Stok alat ini sudah habis';
    }
    if (gear.stock < pending.quantity) {
      return 'Stok tidak cukup untuk ${pending.quantity} unit';
    }

    final RentalModel order = pending.copyWith(
      status: RentalModel.statusActive,
      paymentTimestamp: paidAt ?? DateTime.now(),
    );

    _rentals.insert(0, order);
    _draft = null;

    final String? persistError = await _persist(order);
    if (persistError != null) {
      _rentals.removeWhere((RentalModel r) => r.id == order.id);
      _draft = pending;
      notifyListeners();
      return persistError;
    }
    await _gearProvider.adjustStock(gear, -order.quantity);
    await _reminderProvider.addReminderForRental(
      rentalId: order.id,
      gearTitle: order.gearTitle,
      dueDate: order.endDate,
    );

    notifyListeners();
    return null;
  }

  /// Throws away the unpaid draft (user closed/cancelled the QRIS modal).
  void discardDraft([String? orderId]) {
    if (_draft == null) return;
    if (orderId != null && _draft!.id != orderId) return;
    _draft = null;
    notifyListeners();
  }

  /// Marks a rental as returned (after checklist + photo are captured),
  /// settles the late fee against the deposit and restores stock.
  Future<LateFeeResult?> returnRental(
    RentalModel rental, {
    required String conditionPhotoAfter,
    DateTime? returnedAt,
  }) async {
    final int index = _rentals.indexWhere((RentalModel r) => r.id == rental.id);
    if (index == -1) return null;

    final RentalModel current = _rentals[index];
    final GearModel? gear =
        _gearProvider.byId(current.gearId) ??
        _gearProvider.byTitle(current.gearTitle);
    final double pricePerDay = current.pricePerDay > 0
        ? current.pricePerDay
        : (gear?.pricePerDay ?? 0);

    final LateFeeResult fee = LateFeeCalculator.compute(
      endDate: current.endDate,
      pricePerDay: pricePerDay,
      depositFee: current.depositFee,
      returnedAt: returnedAt,
    );

    String persistedAfterPhoto = conditionPhotoAfter;
    if (firestore != null && conditionPhotoAfter.isNotEmpty) {
      try {
        persistedAfterPhoto = (await FileStorageService.instance
                .encodeForDatabase(conditionPhotoAfter, maxBytes: 300000)) ??
            conditionPhotoAfter;
      } on FormatException {
        persistedAfterPhoto = conditionPhotoAfter;
      }
    }

    final RentalModel updated = current.copyWith(
      status: RentalModel.statusReturned,
      conditionPhotoAfter: persistedAfterPhoto,
      lateFee: fee.lateFee,
    );
    _rentals[index] = updated;

    final String? persistError = await _persist(updated);
    if (persistError != null) {
      _rentals[index] = current;
      notifyListeners();
      return null;
    }
    if (gear != null) {
      // Hand back every unit of this order, not just one.
      final int units = updated.quantity < 1 ? 1 : updated.quantity;
      await _gearProvider.adjustStock(gear, units);
    }
    await _reminderProvider.deactivateForRental(updated.id);

    notifyListeners();
    return fee;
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

  String _nextOrderId() {
    final Set<String> existing = <String>{
      for (final RentalModel rental in _rentals) rental.id,
      if (_draft != null) _draft!.id,
    };
    return OrderIdGenerator.generate(random: _random, existingIds: existing);
  }

  Future<String?> _persist(RentalModel rental) async {
    if (firestore != null) {
      try {
        await firestore!
            .collection('rentals')
            .doc(rental.id)
            .set(rental.toMap());
        return null;
      } catch (e) {
        debugPrint('RentalProvider Firestore persist failed: $e');
        return 'Gagal menyimpan transaksi ke database';
      }
    }
    try {
      await _box?.put(rental.id, rental);
    } catch (e) {
      debugPrint('RentalProvider persist failed: $e');
    }
    return null;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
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
      required String phone,
      required String gearId,
      required String gearTitle,
      required int startOffset,
      required int endOffset,
      required int days,
      required double price,
      required double deposit,
      required String status,
    }) {
      final DateTime start = DateTime.parse(_isoOffset(startOffset));
      final DateTime end = DateTime.parse(_isoOffset(endOffset));
      return RentalModel(
        id: id,
        renterName: renter,
        renterPhone: phone,
        gearId: gearId,
        gearTitle: gearTitle,
        startDate: start,
        endDate: end,
        durationDays: days,
        pricePerDay: price,
        totalPrice: price * days + deposit,
        depositFee: deposit,
        status: status,
        paymentTimestamp: status == RentalModel.statusActive ? start : null,
      );
    }

    return <RentalModel>[
      build(
        id: 'rent_101',
        renter: 'Rama',
        phone: '6281200000101',
        gearId: 'gear_001',
        gearTitle: 'Tenda Dome Kapasitas 4 Orang',
        startOffset: -1,
        endOffset: 1,
        days: 2,
        price: 35000,
        deposit: 50000,
        status: RentalModel.statusActive,
      ),
      build(
        id: 'rent_102',
        renter: 'Sinta',
        phone: '6281200000102',
        gearId: 'gear_003',
        gearTitle: 'Carrier 60L Eiger',
        startOffset: -2,
        endOffset: 0,
        days: 2,
        price: 25000,
        deposit: 30000,
        status: RentalModel.statusActive,
      ),
      build(
        id: 'rent_103',
        renter: 'Dani',
        phone: '6281200000103',
        gearId: 'gear_004',
        gearTitle: 'Kompor Portable + Nesting',
        startOffset: -5,
        endOffset: -2,
        days: 3,
        price: 15000,
        deposit: 25000,
        status: RentalModel.statusActive,
      ),
      build(
        id: 'rent_90',
        renter: 'Alya',
        phone: '6281200000090',
        gearId: 'gear_001',
        gearTitle: 'Tenda Dome Kapasitas 4 Orang',
        startOffset: -20,
        endOffset: -18,
        days: 2,
        price: 35000,
        deposit: 50000,
        status: RentalModel.statusReturned,
      ),
      build(
        id: 'rent_91',
        renter: 'Bayu',
        phone: '6281200000091',
        gearId: 'gear_001',
        gearTitle: 'Tenda Dome Kapasitas 4 Orang',
        startOffset: -22,
        endOffset: -20,
        days: 2,
        price: 35000,
        deposit: 50000,
        status: RentalModel.statusReturned,
      ),
      build(
        id: 'rent_92',
        renter: 'Citra',
        phone: '6281200000092',
        gearId: 'gear_002',
        gearTitle: 'Tenda Ultralight 2 Orang',
        startOffset: -24,
        endOffset: -22,
        days: 2,
        price: 28000,
        deposit: 40000,
        status: RentalModel.statusReturned,
      ),
      build(
        id: 'rent_93',
        renter: 'Eko',
        phone: '6281200000093',
        gearId: 'gear_003',
        gearTitle: 'Carrier 60L Eiger',
        startOffset: -26,
        endOffset: -24,
        days: 2,
        price: 25000,
        deposit: 30000,
        status: RentalModel.statusReturned,
      ),
      build(
        id: 'rent_94',
        renter: 'Fira',
        phone: '6281200000094',
        gearId: 'gear_003',
        gearTitle: 'Carrier 60L Eiger',
        startOffset: -28,
        endOffset: -26,
        days: 2,
        price: 25000,
        deposit: 30000,
        status: RentalModel.statusReturned,
      ),
      build(
        id: 'rent_95',
        renter: 'Gita',
        phone: '6281200000095',
        gearId: 'gear_004',
        gearTitle: 'Kompor Portable + Nesting',
        startOffset: -30,
        endOffset: -28,
        days: 2,
        price: 15000,
        deposit: 25000,
        status: RentalModel.statusReturned,
      ),
      build(
        id: 'rent_96',
        renter: 'Hadi',
        phone: '6281200000096',
        gearId: 'gear_004',
        gearTitle: 'Kompor Portable + Nesting',
        startOffset: -32,
        endOffset: -30,
        days: 2,
        price: 15000,
        deposit: 25000,
        status: RentalModel.statusReturned,
      ),
    ];
  }
}
