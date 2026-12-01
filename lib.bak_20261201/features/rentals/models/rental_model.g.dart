// GENERATED CODE - DO NOT MODIFY BY HAND
// This file matches the byte format produced by `hive_generator` for RentalModel (typeId: 1).

part of 'rental_model.dart';

class RentalModelAdapter extends TypeAdapter<RentalModel> {
  @override
  final int typeId = 1;

  @override
  RentalModel read(BinaryReader reader) {
    final int numFields = reader.readByte();
    final Map<int, dynamic> fields = <int, dynamic>{};
    for (int i = 0; i < numFields; i++) {
      final int fieldIndex = reader.readByte();
      fields[fieldIndex] = reader.read();
    }
    return RentalModel(
      id: fields[0] as String,
      renterName: fields[1] as String,
      gearTitle: fields[2] as String,
      startDate: fields[3] as DateTime,
      endDate: fields[4] as DateTime,
      durationDays: fields[5] as int,
      totalPrice: (fields[6] as num).toDouble(),
      deposit: (fields[7] as num).toDouble(),
      status: fields[8] as String,
      conditionPhotoBefore: fields[9] as String?,
      conditionPhotoAfter: fields[10] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, RentalModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.renterName)
      ..writeByte(2)
      ..write(obj.gearTitle)
      ..writeByte(3)
      ..write(obj.startDate)
      ..writeByte(4)
      ..write(obj.endDate)
      ..writeByte(5)
      ..write(obj.durationDays)
      ..writeByte(6)
      ..write(obj.totalPrice)
      ..writeByte(7)
      ..write(obj.deposit)
      ..writeByte(8)
      ..write(obj.status)
      ..writeByte(9)
      ..write(obj.conditionPhotoBefore)
      ..writeByte(10)
      ..write(obj.conditionPhotoAfter);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => identical(this, other) || other is RentalModelAdapter && runtimeType == other.runtimeType && typeId == other.typeId;
}