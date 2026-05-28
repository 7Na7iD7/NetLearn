// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video_lesson.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class VideoProgressAdapter extends TypeAdapter<VideoProgress> {
  @override
  final int typeId = 0;

  @override
  VideoProgress read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return VideoProgress(
      videoId: fields[0] as String,
      isCompleted: fields[1] as bool,
      lastPositionSeconds: fields[2] as int,
      lastWatchedAt: fields[3] as DateTime,
      totalWatchedSeconds: fields[4] as int,
    );
  }

  @override
  void write(BinaryWriter writer, VideoProgress obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.videoId)
      ..writeByte(1)
      ..write(obj.isCompleted)
      ..writeByte(2)
      ..write(obj.lastPositionSeconds)
      ..writeByte(3)
      ..write(obj.lastWatchedAt)
      ..writeByte(4)
      ..write(obj.totalWatchedSeconds);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VideoProgressAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
