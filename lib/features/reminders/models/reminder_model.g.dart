// GENERATED CODE - DO NOT MODIFY BY HAND
// This file matches the byte format produced by `hive_generator` for ReminderModel (typeId: 2).

part of 'reminder_model.dart';

class ReminderModelAdapter extends TypeAdapter<ReminderModel> {
  @override
  final int typeId = 2;

  @override
  ReminderModel read(BinaryReader reader) {
    final int numFields = reader.readByte();
    final Map<int, dynamic> fields = <int, dynamic>{};
    for (int i = 0; i < numFields; i++) {
      final int fieldIndex = reader.readByte();
      fields[fieldIndex] = reader.read();
    }
    return ReminderModel(
      id: fields[0] as int,
      title: fields[1] as String,
      dueDate: fields[2] as DateTime,
      repeatType: fields[3] as String,
      isActive: fields[4] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, ReminderModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.dueDate)
      ..writeByte(3)
      ..write(obj.repeatType)
      ..writeByte(4)
      ..write(obj.isActive);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => identical(this, other) || other is ReminderModelAdapter && runtimeType == other.runtimeType && typeId == other.typeId;
}