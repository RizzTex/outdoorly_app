import 'package:hive/hive.dart';

part 'rental_model.g.dart';

@HiveType(typeId: 1)
class RentalModel extends HiveObject {
  RentalModel({
    required this.id,
    required this.renterName,
    required this.gearTitle,
    required this.startDate,
    required this.endDate,
    required this.durationDays,
    required this.totalPrice,
    required this.deposit,
    required this.status,
    this.conditionPhotoBefore,
    this.conditionPhotoAfter,
  });

  @HiveField(0)
  String id;

  @HiveField(1)
  String renterName;

  @HiveField(2)
  String gearTitle;

  @HiveField(3)
  DateTime startDate;

  @HiveField(4)
  DateTime endDate;

  @HiveField(5)
  int durationDays;

  @HiveField(6)
  double totalPrice;

  @HiveField(7)
  double deposit;

  @HiveField(8)
  String status; // 'booked' | 'active' | 'returned' | 'overdue'

  @HiveField(9)
  String? conditionPhotoBefore;

  @HiveField(10)
  String? conditionPhotoAfter;

  static const String statusBooked = 'booked';
  static const String statusActive = 'active';
  static const String statusReturned = 'returned';
  static const String statusOverdue = 'overdue';

  RentalModel copyWith({
    String? id,
    String? renterName,
    String? gearTitle,
    DateTime? startDate,
    DateTime? endDate,
    int? durationDays,
    double? totalPrice,
    double? deposit,
    String? status,
    String? conditionPhotoBefore,
    String? conditionPhotoAfter,
  }) {
    return RentalModel(
      id: id ?? this.id,
      renterName: renterName ?? this.renterName,
      gearTitle: gearTitle ?? this.gearTitle,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      durationDays: durationDays ?? this.durationDays,
      totalPrice: totalPrice ?? this.totalPrice,
      deposit: deposit ?? this.deposit,
      status: status ?? this.status,
      conditionPhotoBefore: conditionPhotoBefore ?? this.conditionPhotoBefore,
      conditionPhotoAfter: conditionPhotoAfter ?? this.conditionPhotoAfter,
    );
  }
}