import 'package:hive/hive.dart';

part 'gear_model.g.dart';

@HiveType(typeId: 0)
class GearModel extends HiveObject {
  GearModel({
    required this.id,
    required this.name,
    required this.category,
    required this.pricePerDay,
    required this.depositFee,
    required this.stock,
    this.imagePath,
    this.isAvailable = true,
  });

  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String category;

  @HiveField(3)
  double pricePerDay;

  @HiveField(4)
  double depositFee;

  @HiveField(5)
  int stock;

  @HiveField(6)
  String? imagePath;

  @HiveField(7)
  bool isAvailable;

  /// Categories defined in blueprint (kept as free text for flexibility).
  static const List<String> categories = <String>[
    'Tenda',
    'Carrier',
    'Sleeping Bag',
    'Penerangan',
    'Masak',
    'Accessories',
  ];

  GearModel copyWith({
    String? id,
    String? name,
    String? category,
    double? pricePerDay,
    double? depositFee,
    int? stock,
    String? imagePath,
    bool? isAvailable,
  }) {
    return GearModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      pricePerDay: pricePerDay ?? this.pricePerDay,
      depositFee: depositFee ?? this.depositFee,
      stock: stock ?? this.stock,
      imagePath: imagePath ?? this.imagePath,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }
}