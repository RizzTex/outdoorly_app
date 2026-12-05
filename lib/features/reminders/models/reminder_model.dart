import 'package:cloud_firestore/cloud_firestore.dart';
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

  factory ReminderModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    final dynamic rawDue = data['dueDate'];
    final DateTime dueDate = rawDue is Timestamp
        ? rawDue.toDate()
        : (rawDue is DateTime ? rawDue : DateTime.now());
    final int? parsedId = int.tryParse(doc.id);

    return ReminderModel(
      id: parsedId ?? ((data['id'] as num?)?.toInt() ?? 0),
      title: (data['title'] as String?) ?? '',
      dueDate: dueDate,
      repeatType: (data['repeatType'] as String?) ?? 'none',
      isActive: (data['isActive'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'dueDate': Timestamp.fromDate(dueDate),
      'repeatType': repeatType,
      'isActive': isActive,
    };
  }
}