import 'package:hive/hive.dart';
part 'video_lesson.g.dart';

class VideoLesson {
  final String id;
  final String title;
  final String description;
  final String aparatUrl;
  final String embedUrl;
  final int sessionNumber;
  final String duration;
  final String topic;

  const VideoLesson({
    required this.id,
    required this.title,
    required this.description,
    required this.aparatUrl,
    required this.embedUrl,
    required this.sessionNumber,
    required this.duration,
    required this.topic,
  });
}

@HiveType(typeId: 0)
class VideoProgress extends HiveObject {
  @HiveField(0)
  final String videoId;

  @HiveField(1)
  final bool isCompleted;

  @HiveField(2)
  final int lastPositionSeconds;

  @HiveField(3)
  final DateTime lastWatchedAt;

  @HiveField(4)
  final int totalWatchedSeconds;

  VideoProgress({
    required this.videoId,
    required this.isCompleted,
    required this.lastPositionSeconds,
    required this.lastWatchedAt,
    required this.totalWatchedSeconds,
  });

  VideoProgress copyWith({
    bool? isCompleted,
    int? lastPositionSeconds,
    DateTime? lastWatchedAt,
    int? totalWatchedSeconds,
  }) {
    return VideoProgress(
      videoId: videoId,
      isCompleted: isCompleted ?? this.isCompleted,
      lastPositionSeconds: lastPositionSeconds ?? this.lastPositionSeconds,
      lastWatchedAt: lastWatchedAt ?? this.lastWatchedAt,
      totalWatchedSeconds: totalWatchedSeconds ?? this.totalWatchedSeconds,
    );
  }

  Map<String, dynamic> toJson() => {
    'videoId': videoId,
    'isCompleted': isCompleted,
    'lastPositionSeconds': lastPositionSeconds,
    'lastWatchedAt': lastWatchedAt.toIso8601String(),
    'totalWatchedSeconds': totalWatchedSeconds,
  };

  factory VideoProgress.fromJson(Map<String, dynamic> json) => VideoProgress(
    videoId: json['videoId'],
    isCompleted: json['isCompleted'],
    lastPositionSeconds: json['lastPositionSeconds'],
    lastWatchedAt: DateTime.parse(json['lastWatchedAt']),
    totalWatchedSeconds: json['totalWatchedSeconds'],
  );
}