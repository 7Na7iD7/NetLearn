import 'package:hive_flutter/hive_flutter.dart';
import '../models/video_lesson.dart';
import 'i_storage_service.dart';

class HiveStorageService implements IStorageService {
  static const String _boxName = 'netlearn_storage';
  static const String _themeKey = 'theme_mode';
  late Box _box;

  @override
  Future<void> init() async {
    _box = await Hive.openBox(_boxName);
  }

  @override
  Future<void> saveProgress(VideoProgress progress) async {
    await _box.put(progress.videoId, progress);
  }

  @override
  VideoProgress? getProgress(String videoId) {
    return _box.get(videoId) as VideoProgress?;
  }

  @override
  Map<String, VideoProgress> getAllProgress() {
    final result = <String, VideoProgress>{};
    for (final key in _box.keys) {
      if (key != _themeKey) {
        final progress = _box.get(key) as VideoProgress?;
        if (progress != null) {
          result[key.toString()] = progress;
        }
      }
    }
    return result;
  }

  @override
  Future<void> markCompleted(String videoId) async {
    final existing = getProgress(videoId);
    final progress = VideoProgress(
      videoId: videoId,
      isCompleted: true,
      lastPositionSeconds: existing?.lastPositionSeconds ?? 0,
      lastWatchedAt: DateTime.now(),
      totalWatchedSeconds: existing?.totalWatchedSeconds ?? 0,
    );
    await saveProgress(progress);
  }

  @override
  Future<void> updatePosition(String videoId, int positionSeconds, int totalWatchedSeconds) async {
    final existing = getProgress(videoId);
    final progress = VideoProgress(
      videoId: videoId,
      isCompleted: existing?.isCompleted ?? false,
      lastPositionSeconds: positionSeconds,
      lastWatchedAt: DateTime.now(),
      totalWatchedSeconds: totalWatchedSeconds,
    );
    await saveProgress(progress);
  }

  @override
  Future<void> clearAllProgress() async {
    final keys = _box.keys.where((key) => key != _themeKey).toList();
    await _box.deleteAll(keys);
  }

  @override
  bool isDarkMode() {
    return _box.get(_themeKey, defaultValue: true) as bool;
  }

  @override
  Future<void> setDarkMode(bool value) async {
    await _box.put(_themeKey, value);
  }
}