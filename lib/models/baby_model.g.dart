// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'baby_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class BabyAdapter extends TypeAdapter<Baby> {
  @override
  final int typeId = 0;

  @override
  Baby read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Baby(
      id: fields[0] as int,
      name: fields[1] as String,
      memo: fields[2] as String,
      suckingForce1: (fields[3] as List).cast<double>(),
      suckingForce2: (fields[4] as List).cast<double>(),
    );
  }

  @override
  void write(BinaryWriter writer, Baby obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.memo)
      ..writeByte(3)
      ..write(obj.suckingForce1)
      ..writeByte(4)
      ..write(obj.suckingForce2);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BabyAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
