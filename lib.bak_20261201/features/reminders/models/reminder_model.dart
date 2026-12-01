import 'package:hive/hive.dart';

part 'reminder_model.g.dart';

@HiveType(typeId: 2)
class ReminderModel extends HiveObject {
  ReminderModel({
    required this.id,
    required this.title,
    required this.dueDate,
    this.repeatType = 'none',
    this.isActive = true,
  });

  @HiveField(0)
  int id;

  @HiveField(1)
  String title;

  @HiveField(2)
  DateTime dueDate;

  @HiveField(3)
  String repeatType; // 'none' | 'daily' | 'weekly'

  @HiveField(4)
  bool isActive;

  ReminderModel copyWith({
    int? id,
    String? title,
    DateTime? dueDate,
    String? repeatType,
    bool? isActive,
  }) {
    return ReminderModel(
      id: id ?? this.id,
      title: title ?? this.title,
      dueDate: dueDate ?? this.dueDate,
      repeatType: repeatType ?? this.repeatType,
      isActive: isActive ?? this.isActive,
    );
  }
}