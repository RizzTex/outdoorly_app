// GENERATED CODE - DO NOT MODIFY BY HAND
// This file matches the byte format produced by `hive_generator` for RentalModel (typeId: 1).
//
// Indices 0–17 follow the business-spec layout. Index 17 (`quantity`) is an
// append-only addition: records written before it existed fall back to `1`, so
// no schema migration is needed. `HiveService` still bumps
// `rental_schema_version` and reseeds boxes written with the old 11-field
// layout; every read below stays null-tolerant as a second safety net.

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
      id: fields[0] as String? ?? '',
      renterName: fields[1] as String? ?? '',
      renterPhone: fields[2] as String? ?? '',
      gearId: fields[3] as String? ?? '',
      gearTitle: fields[4] as String? ?? '',
      startDate: fields[5] as DateTime? ?? DateTime.now(),
      endDate: fields[6] as DateTime? ?? DateTime.now(),
      durationDays: fields[7] as int? ?? 1,
      pricePerDay: (fields[8] as num?)?.toDouble() ?? 0,
      totalPrice: (fields[9] as num?)?.toDouble() ?? 0,
      depositFee: (fields[10] as num?)?.toDouble() ?? 0,
      discountAmount: (fields[11] as num?)?.toDouble() ?? 0,
      lateFee: (fields[12] as num?)?.toDouble() ?? 0,
      status: fields[13] as String? ?? RentalModel.statusActive,
      conditionPhotoBefore: fields[14] as String?,
      conditionPhotoAfter: fields[15] as String?,
      paymentTimestamp: fields[16] as DateTime?,
      quantity: fields[17] as int? ?? 1,
    );
  }

  @override
  void write(BinaryWriter writer, RentalModel obj) {
    writer
      ..writeByte(18)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.renterName)
      ..writeByte(2)
      ..write(obj.renterPhone)
      ..writeByte(3)
      ..write(obj.gearId)
      ..writeByte(4)
      ..write(obj.gearTitle)
      ..writeByte(5)
      ..write(obj.startDate)
      ..writeByte(6)
      ..write(obj.endDate)
      ..writeByte(7)
      ..write(obj.durationDays)
      ..writeByte(8)
      ..write(obj.pricePerDay)
      ..writeByte(9)
      ..write(obj.totalPrice)
      ..writeByte(10)
      ..write(obj.depositFee)
      ..writeByte(11)
      ..write(obj.discountAmount)
      ..writeByte(12)
      ..write(obj.lateFee)
      ..writeByte(13)
      ..write(obj.status)
      ..writeByte(14)
      ..write(obj.conditionPhotoBefore)
      ..writeByte(15)
      ..write(obj.conditionPhotoAfter)
      ..writeByte(16)
      ..write(obj.paymentTimestamp)
      ..writeByte(17)
      ..write(obj.quantity);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RentalModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
