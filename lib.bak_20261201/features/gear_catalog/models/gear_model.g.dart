// GENERATED CODE - DO NOT MODIFY BY HAND
// This file matches the byte format produced by `hive_generator` for GearModel (typeId: 0).

part of 'gear_model.dart';

class GearModelAdapter extends TypeAdapter<GearModel> {
  @override
  final int typeId = 0;

  @override
  GearModel read(BinaryReader reader) {
    final int numFields = reader.readByte();
    final Map<int, dynamic> fields = <int, dynamic>{};
    for (int i = 0; i < numFields; i++) {
      final int fieldIndex = reader.readByte();
      fields[fieldIndex] = reader.read();
    }
    return GearModel(
      id: fields[0] as String,
      name: fields[1] as String,
      category: fields[2] as String,
      pricePerDay: (fields[3] as num).toDouble(),
      depositFee: (fields[4] as num).toDouble(),
      stock: fields[5] as int,
      imagePath: fields[6] as String?,
      isAvailable: fields[7] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, GearModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.category)
      ..writeByte(3)
      ..write(obj.pricePerDay)
      ..writeByte(4)
      ..write(obj.depositFee)
      ..writeByte(5)
      ..write(obj.stock)
      ..writeByte(6)
      ..write(obj.imagePath)
      ..writeByte(7)
      ..write(obj.isAvailable);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => identical(this, other) || other is GearModelAdapter && runtimeType == other.runtimeType && typeId == other.typeId;
}