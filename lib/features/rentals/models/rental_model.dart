import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';

part 'rental_model.g.dart';

/// One rental order. Field indices follow the business-spec layout (0–17);
/// [HiveService] migrates older boxes whose layout was incompatible.
@HiveType(typeId: 1)
class RentalModel extends HiveObject {
  RentalModel({
    required this.id,
    required this.renterName,
    this.renterPhone = '',
    this.gearId = '',
    required this.gearTitle,
    required this.startDate,
    required this.endDate,
    required this.durationDays,
    this.pricePerDay = 0,
    required this.totalPrice,
    this.depositFee = 0,
    this.discountAmount = 0,
    this.lateFee = 0,
    this.status = statusPendingPayment,
    this.conditionPhotoBefore,
    this.conditionPhotoAfter,
    this.paymentTimestamp,
    this.quantity = 1,
    this.customerId = '',
    this.vendorId = '',
  });

  /// Order ID, e.g. `OUT-20261201-8X9A`.
  @HiveField(0)
  String id;

  @HiveField(1)
  String renterName;

  /// Renter WhatsApp number, normalised to `62…`.
  @HiveField(2)
  String renterPhone;

  /// Id of the gear in the catalog.
  @HiveField(3)
  String gearId;

  @HiveField(4)
  String gearTitle;

  @HiveField(5)
  DateTime startDate;

  @HiveField(6)
  DateTime endDate;

  @HiveField(7)
  int durationDays;

  @HiveField(8)
  double pricePerDay;

  @HiveField(9)
  double totalPrice;

  @HiveField(10)
  double depositFee;

  /// 10% bundle discount applied to the rental subtotal.
  @HiveField(11)
  double discountAmount;

  /// Late-return penalty, settled against the deposit on return.
  @HiveField(12)
  double lateFee;

  /// `pending_payment` | `active` | `returned` | `overdue`
  @HiveField(13)
  String status;

  /// Physical condition photo taken when the gear leaves the store.
  @HiveField(14)
  String? conditionPhotoBefore;

  /// Physical condition photo taken when the gear comes back.
  @HiveField(15)
  String? conditionPhotoAfter;

  @HiveField(16)
  DateTime? paymentTimestamp;

  /// How many units of the same gear this order covers (always ≥ 1).
  ///
  /// Older records written before the quantity feature simply lack this field —
  /// the adapter falls back to `1`, so no Hive migration is required.
  @HiveField(17)
  int quantity;

  /// UID of the customer who placed this rental.
  String customerId;

  /// UID of the vendor who owns the rented gear.
  String vendorId;

  static const String statusPendingPayment = 'pending_payment';
  static const String statusActive = 'active';
  static const String statusReturned = 'returned';
  static const String statusOverdue = 'overdue';

  /// Legacy constant kept for helpers written against the old model.
  static const String statusBooked = 'booked';

  bool get isPendingPayment => status == statusPendingPayment;
  bool get isReturned => status == statusReturned;

  /// Paid and not yet returned.
  bool get isOpen => status != statusPendingPayment && status != statusReturned;

  /// Deposit left to hand back after deducting the late fee (never negative).
  double get depositRefund => lateFee >= depositFee ? 0 : depositFee - lateFee;

  RentalModel copyWith({
    String? id,
    String? renterName,
    String? renterPhone,
    String? gearId,
    String? gearTitle,
    DateTime? startDate,
    DateTime? endDate,
    int? durationDays,
    double? pricePerDay,
    double? totalPrice,
    double? depositFee,
    double? discountAmount,
    double? lateFee,
    String? status,
    String? conditionPhotoBefore,
    String? conditionPhotoAfter,
    DateTime? paymentTimestamp,
    int? quantity,
    String? customerId,
    String? vendorId,
  }) {
    return RentalModel(
      id: id ?? this.id,
      renterName: renterName ?? this.renterName,
      renterPhone: renterPhone ?? this.renterPhone,
      gearId: gearId ?? this.gearId,
      gearTitle: gearTitle ?? this.gearTitle,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      durationDays: durationDays ?? this.durationDays,
      pricePerDay: pricePerDay ?? this.pricePerDay,
      totalPrice: totalPrice ?? this.totalPrice,
      depositFee: depositFee ?? this.depositFee,
      discountAmount: discountAmount ?? this.discountAmount,
      lateFee: lateFee ?? this.lateFee,
      status: status ?? this.status,
      conditionPhotoBefore: conditionPhotoBefore ?? this.conditionPhotoBefore,
      conditionPhotoAfter: conditionPhotoAfter ?? this.conditionPhotoAfter,
      paymentTimestamp: paymentTimestamp ?? this.paymentTimestamp,
      quantity: quantity ?? this.quantity,
      customerId: customerId ?? this.customerId,
      vendorId: vendorId ?? this.vendorId,
    );
  }

  factory RentalModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return RentalModel(
      id: doc.id,
      renterName: (data['renterName'] as String?) ?? '',
      renterPhone: (data['renterPhone'] as String?) ?? '',
      gearId: (data['gearId'] as String?) ?? '',
      gearTitle: (data['gearTitle'] as String?) ?? '',
      startDate: _parseDate(data['startDate']) ?? DateTime.now(),
      endDate: _parseDate(data['endDate']) ?? DateTime.now(),
      durationDays: ((data['durationDays'] as num?) ?? 1).toInt(),
      pricePerDay: ((data['pricePerDay'] as num?) ?? 0).toDouble(),
      totalPrice: ((data['totalPrice'] as num?) ?? 0).toDouble(),
      depositFee: ((data['depositFee'] as num?) ?? 0).toDouble(),
      discountAmount: ((data['discountAmount'] as num?) ?? 0).toDouble(),
      lateFee: ((data['lateFee'] as num?) ?? 0).toDouble(),
      status: (data['status'] as String?) ?? statusPendingPayment,
      conditionPhotoBefore: data['conditionPhotoBefore'] as String?,
      conditionPhotoAfter: data['conditionPhotoAfter'] as String?,
      paymentTimestamp: _parseDate(data['paymentTimestamp']),
      quantity: ((data['quantity'] as num?) ?? 1).toInt(),
      customerId: (data['customerId'] as String?) ?? '',
      vendorId: (data['vendorId'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'renterName': renterName,
      'renterPhone': renterPhone,
      'gearId': gearId,
      'gearTitle': gearTitle,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'durationDays': durationDays,
      'pricePerDay': pricePerDay,
      'totalPrice': totalPrice,
      'depositFee': depositFee,
      'discountAmount': discountAmount,
      'lateFee': lateFee,
      'status': status,
      'conditionPhotoBefore': conditionPhotoBefore,
      'conditionPhotoAfter': conditionPhotoAfter,
      'paymentTimestamp': paymentTimestamp != null
          ? Timestamp.fromDate(paymentTimestamp!)
          : null,
      'quantity': quantity,
      'customerId': customerId,
      'vendorId': vendorId,
    };
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    return null;
  }
}
