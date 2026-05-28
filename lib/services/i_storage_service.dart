import '../models/video_lesson.dart';

abstract class IStorageService {
  Future<void> init();
  Future<void> saveProgress(VideoProgress progress);
  VideoProgress? getProgress(String videoId);
  Map<String, VideoProgress> getAllProgress();
  Future<void> markCompleted(String videoId);
  Future<void> updatePosition(String videoId, int positionSeconds, int totalWatchedSeconds);
  Future<void> clearAllProgress();
  bool isDarkMode();
  Future<void> setDarkMode(bool value);
}