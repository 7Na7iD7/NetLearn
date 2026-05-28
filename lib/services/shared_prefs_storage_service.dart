import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/video_lesson.dart';
import 'i_storage_service.dart';

class SharedPrefsStorageService implements IStorageService {
  static const String _progressPrefix = 'progress_';
  static const String _themeKey = 'theme_mode';
  late SharedPreferences _prefs;

  @override
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  @override
  Future<void> saveProgress(VideoProgress progress) async {
    final key = _progressPrefix + progress.videoId;
    await _prefs.setString(key, jsonEncode(progress.toJson()));
  }

  @override
  VideoProgress? getProgress(String videoId) {
    final key = _progressPrefix + videoId;
    final data = _prefs.getString(key);
    if (data == null) return null;
    try {
      return VideoProgress.fromJson(jsonDecode(data));
    } catch (_) {
      return null;
    }
  }

  @override
  Map<String, VideoProgress> getAllProgress() {
    final result = <String, VideoProgress>{};
    for (final key in _prefs.getKeys()) {
      if (key.startsWith(_progressPrefix)) {
        final data = _prefs.getString(key);
        if (data != null) {
          try {
            final progress = VideoProgress.fromJson(jsonDecode(data));
            result[progress.videoId] = progress;
          } catch (_) {}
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
    final keys = _prefs.getKeys().where((key) => key.startsWith(_progressPrefix)).toList();
    for (final key in keys) {
      await _prefs.remove(key);
    }
  }

  @override
  bool isDarkMode() => _prefs.getBool(_themeKey) ?? true;

  @override
  Future<void> setDarkMode(bool value) async {
    await _prefs.setBool(_themeKey, value);
  }
}