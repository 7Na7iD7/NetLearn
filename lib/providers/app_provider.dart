import 'package:flutter/material.dart';
import '../models/video_lesson.dart';
import '../services/i_storage_service.dart';
import '../services/video_data_service.dart';

class AppProvider extends ChangeNotifier {
  final IStorageService _storage;

  AppProvider(this._storage);

  bool _isDarkMode = true;
  Map<String, VideoProgress> _progressMap = {};
  int _selectedTab = 0;

  bool get isDarkMode => _isDarkMode;
  Map<String, VideoProgress> get progressMap => _progressMap;
  int get selectedTab => _selectedTab;

  void init() {
    _isDarkMode = _storage.isDarkMode();
    _progressMap = _storage.getAllProgress();
    notifyListeners();
  }

  void setTab(int index) {
    _selectedTab = index;
    notifyListeners();
  }

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    _storage.setDarkMode(_isDarkMode);
    notifyListeners();
  }

  VideoProgress? getProgress(String videoId) => _progressMap[videoId];

  bool isCompleted(String videoId) =>
      _progressMap[videoId]?.isCompleted ?? false;

  int getLastPosition(String videoId) =>
      _progressMap[videoId]?.lastPositionSeconds ?? 0;

  Future<void> updateProgress(String videoId, int positionSeconds, int totalWatched) async {
    await _storage.updatePosition(videoId, positionSeconds, totalWatched);
    _progressMap = _storage.getAllProgress();
    notifyListeners();
  }

  Future<void> markCompleted(String videoId) async {
    await _storage.markCompleted(videoId);
    _progressMap = _storage.getAllProgress();
    notifyListeners();
  }

  Future<void> clearAllProgress() async {
    await _storage.clearAllProgress();
    _progressMap = {};
    notifyListeners();
  }

  int get completedCount =>
      _progressMap.values.where((p) => p.isCompleted).length;

  int get totalLessons => VideoDataService.lessons.length;

  double get completionRate =>
      totalLessons == 0 ? 0 : completedCount / totalLessons;

  int get totalWatchedSeconds =>
      _progressMap.values.fold(0, (sum, p) => sum + p.totalWatchedSeconds);

  List<VideoProgress> get recentlyWatched {
    final list = _progressMap.values.toList();
    list.sort((a, b) => b.lastWatchedAt.compareTo(a.lastWatchedAt));
    return list.take(5).toList();
  }

  Map<String, int> get topicCompletionMap {
    final map = <String, int>{};
    for (final lesson in VideoDataService.lessons) {
      final status = _progressMap[lesson.id]?.isCompleted ?? false;
      if (status) {
        map[lesson.topic] = (map[lesson.topic] ?? 0) + 1;
      }
    }
    return map;
  }
}