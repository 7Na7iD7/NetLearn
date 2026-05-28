import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/video_lesson.dart';
import '../services/video_data_service.dart';
import '../utils/app_theme.dart';

class _LearningVelocity {
  final double lessonsPerDay;
  final double minutesPerDay;
  final DateTime? estimatedCompletion;
  final int daysLeft;
  final double trend;

  const _LearningVelocity({
    required this.lessonsPerDay,
    required this.minutesPerDay,
    required this.estimatedCompletion,
    required this.daysLeft,
    required this.trend,
  });
}

class _LearningStreak {
  final int currentStreak;
  final int longestStreak;
  final bool studiedToday;
  final List<bool> last30Days;

  const _LearningStreak({
    required this.currentStreak,
    required this.longestStreak,
    required this.studiedToday,
    required this.last30Days,
  });
}

class _TopicMastery {
  final String topic;
  final int completed;
  final int total;
  final double masteryScore;
  final double avgWatchRatio;

  const _TopicMastery({
    required this.topic,
    required this.completed,
    required this.total,
    required this.masteryScore,
    required this.avgWatchRatio,
  });
}

class _SmartRecommendation {
  final VideoLesson lesson;
  final String reason;
  final double priorityScore;

  const _SmartRecommendation({
    required this.lesson,
    required this.reason,
    required this.priorityScore,
  });
}

class _WatchPattern {
  final int peakHour;
  final String peakHourLabel;
  final double consistencyScore;
  final Map<int, int> hourlyActivity;

  const _WatchPattern({
    required this.peakHour,
    required this.peakHourLabel,
    required this.consistencyScore,
    required this.hourlyActivity,
  });
}

class _LearningVelocityAnalyzer {
  static _LearningVelocity analyze(AppProvider provider) {
    final progress = provider.progressMap.values.toList();
    if (progress.isEmpty) {
      return const _LearningVelocity(
        lessonsPerDay: 0,
        minutesPerDay: 0,
        estimatedCompletion: null,
        daysLeft: 0,
        trend: 0,
      );
    }

    final now = DateTime.now();
    final sortedDates = progress
        .where((p) => p.totalWatchedSeconds > 0)
        .map((p) => p.lastWatchedAt)
        .toList()
      ..sort();

    if (sortedDates.isEmpty) {
      return const _LearningVelocity(
        lessonsPerDay: 0,
        minutesPerDay: 0,
        estimatedCompletion: null,
        daysLeft: 0,
        trend: 0,
      );
    }

    final firstActivity = sortedDates.first;
    final activeDays = now.difference(firstActivity).inDays.clamp(1, 999);

    final completedCount = provider.completedCount;
    final lessonsPerDay = completedCount / activeDays;

    final totalMinutes = provider.totalWatchedSeconds / 60.0;
    final minutesPerDay = totalMinutes / activeDays;

    final remaining = provider.totalLessons - completedCount;
    final daysLeft = lessonsPerDay > 0
        ? (remaining / lessonsPerDay).ceil()
        : 0;

    final estimatedCompletion = lessonsPerDay > 0
        ? now.add(Duration(days: daysLeft))
        : null;

    final recentProgress = progress
        .where((p) => now.difference(p.lastWatchedAt).inDays <= 7)
        .length;
    final olderProgress = progress
        .where((p) {
      final diff = now.difference(p.lastWatchedAt).inDays;
      return diff > 7 && diff <= 14;
    })
        .length;

    final trend = olderProgress == 0
        ? (recentProgress > 0 ? 1.0 : 0.0)
        : (recentProgress - olderProgress) / olderProgress.toDouble();

    return _LearningVelocity(
      lessonsPerDay: lessonsPerDay,
      minutesPerDay: minutesPerDay,
      estimatedCompletion: estimatedCompletion,
      daysLeft: daysLeft,
      trend: trend.clamp(-1.0, 2.0),
    );
  }
}

class _LearningStreakAnalyzer {
  static _LearningStreak analyze(AppProvider provider) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final activeDays = <DateTime>{};
    for (final p in provider.progressMap.values) {
      if (p.totalWatchedSeconds > 0) {
        final d = p.lastWatchedAt;
        activeDays.add(DateTime(d.year, d.month, d.day));
      }
    }

    final studiedToday = activeDays.contains(today);

    int currentStreak = 0;
    var checkDay = studiedToday ? today : today.subtract(const Duration(days: 1));
    while (activeDays.contains(checkDay)) {
      currentStreak++;
      checkDay = checkDay.subtract(const Duration(days: 1));
    }

    int longestStreak = 0;
    int tempStreak = 0;
    for (int i = 0; i <= 90; i++) {
      final day = today.subtract(Duration(days: i));
      if (activeDays.contains(day)) {
        tempStreak++;
        if (tempStreak > longestStreak) longestStreak = tempStreak;
      } else {
        tempStreak = 0;
      }
    }

    final last30Days = List.generate(30, (i) {
      final day = today.subtract(Duration(days: 29 - i));
      return activeDays.contains(day);
    });

    return _LearningStreak(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      studiedToday: studiedToday,
      last30Days: last30Days,
    );
  }
}

class _TopicMasteryEngine {
  static List<_TopicMastery> analyze(AppProvider provider) {
    final topicGroups = <String, List<VideoLesson>>{};
    for (final lesson in VideoDataService.lessons) {
      topicGroups.putIfAbsent(lesson.topic, () => []).add(lesson);
    }

    return topicGroups.entries.map((entry) {
      final topic = entry.key;
      final lessons = entry.value;
      final total = lessons.length;

      int completed = 0;
      double totalWatchRatio = 0.0;

      for (final lesson in lessons) {
        final progress = provider.getProgress(lesson.id);
        if (progress == null) continue;

        if (progress.isCompleted) {
          completed++;
          totalWatchRatio += 1.0;
        } else if (progress.totalWatchedSeconds > 0) {
          final durationParts = lesson.duration.split(':');
          final lessonDurationSec = durationParts.length == 2
              ? int.parse(durationParts[0]) * 60 + int.parse(durationParts[1])
              : 2700;
          final ratio = (progress.totalWatchedSeconds / lessonDurationSec).clamp(0.0, 1.0);
          totalWatchRatio += ratio;
        }
      }

      final avgWatchRatio = total > 0 ? totalWatchRatio / total : 0.0;
      final completionWeight = completed / total;
      final masteryScore = (completionWeight * 0.7 + avgWatchRatio * 0.3).clamp(0.0, 1.0);

      return _TopicMastery(
        topic: topic,
        completed: completed,
        total: total,
        masteryScore: masteryScore,
        avgWatchRatio: avgWatchRatio,
      );
    }).toList()
      ..sort((a, b) => b.masteryScore.compareTo(a.masteryScore));
  }
}

class _SmartRecommendationEngine {
  static List<_SmartRecommendation> recommend(AppProvider provider, {int limit = 3}) {
    final recommendations = <_SmartRecommendation>[];
    final now = DateTime.now();

    final inProgressLessons = VideoDataService.lessons.where((lesson) {
      final p = provider.getProgress(lesson.id);
      return p != null && !p.isCompleted && p.lastPositionSeconds > 0;
    }).toList();

    for (final lesson in inProgressLessons) {
      final p = provider.getProgress(lesson.id)!;
      final daysSinceWatch = now.difference(p.lastWatchedAt).inDays;
      final urgencyScore = math.max(0, 10 - daysSinceWatch) / 10.0;
      final positionScore = p.lastPositionSeconds / 3600.0;
      final score = (urgencyScore * 0.6 + positionScore * 0.4).clamp(0.0, 1.0);

      recommendations.add(_SmartRecommendation(
        lesson: lesson,
        reason: daysSinceWatch == 0
            ? 'ادامه از جایی که موندی'
            : '$daysSinceWatch روز پیش شروع کردی',
        priorityScore: score + 0.3,
      ));
    }

    final notStartedLessons = VideoDataService.lessons.where((lesson) {
      final p = provider.getProgress(lesson.id);
      return p == null || (p.totalWatchedSeconds == 0 && !p.isCompleted);
    }).toList();

    final completedIds = VideoDataService.lessons
        .where((l) => provider.isCompleted(l.id))
        .map((l) => l.sessionNumber)
        .toSet();

    for (final lesson in notStartedLessons) {
      if (recommendations.length >= limit * 2) break;

      final prevCompleted = lesson.sessionNumber == 1 ||
          completedIds.contains(lesson.sessionNumber - 1);
      if (!prevCompleted) continue;

      recommendations.add(_SmartRecommendation(
        lesson: lesson,
        reason: 'جلسه قبلی رو تموم کردی',
        priorityScore: 0.5 + (1.0 / lesson.sessionNumber),
      ));
    }

    if (recommendations.isEmpty) {
      for (final lesson in notStartedLessons.take(limit)) {
        recommendations.add(_SmartRecommendation(
          lesson: lesson,
          reason: 'شروع از اول',
          priorityScore: 0.3,
        ));
      }
    }

    recommendations.sort((a, b) => b.priorityScore.compareTo(a.priorityScore));
    return recommendations.take(limit).toList();
  }
}

class _WatchPatternAnalyzer {
  static _WatchPattern analyze(AppProvider provider) {
    final hourlyActivity = <int, int>{};

    for (final p in provider.progressMap.values) {
      if (p.totalWatchedSeconds > 0) {
        final hour = p.lastWatchedAt.hour;
        hourlyActivity[hour] = (hourlyActivity[hour] ?? 0) + p.totalWatchedSeconds ~/ 60;
      }
    }

    if (hourlyActivity.isEmpty) {
      return const _WatchPattern(
        peakHour: 20,
        peakHourLabel: 'نامشخص',
        consistencyScore: 0,
        hourlyActivity: {},
      );
    }

    final peakEntry = hourlyActivity.entries.reduce((a, b) => a.value > b.value ? a : b);
    final peakHour = peakEntry.key;

    String peakLabel;
    if (peakHour >= 5 && peakHour < 12) {
      peakLabel = 'صبح';
    } else if (peakHour >= 12 && peakHour < 17) {
      peakLabel = 'بعدازظهر';
    } else if (peakHour >= 17 && peakHour < 21) {
      peakLabel = 'عصر';
    } else {
      peakLabel = 'شب';
    }

    final totalSessions = hourlyActivity.values.fold(0, (a, b) => a + b);
    final activeSessions = hourlyActivity.values.where((v) => v > 0).length;
    final consistencyScore = totalSessions > 0
        ? (activeSessions / 24.0).clamp(0.0, 1.0)
        : 0.0;

    return _WatchPattern(
      peakHour: peakHour,
      peakHourLabel: peakLabel,
      consistencyScore: consistencyScore,
      hourlyActivity: hourlyActivity,
    );
  }
}

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasActivity = provider.progressMap.values.any(
          (p) => p.totalWatchedSeconds > 0 || p.lastPositionSeconds > 0 || p.isCompleted,
    );

    final velocity = _LearningVelocityAnalyzer.analyze(provider);
    final streak = _LearningStreakAnalyzer.analyze(provider);
    final topicMastery = _TopicMasteryEngine.analyze(provider);
    final recommendations = _SmartRecommendationEngine.recommend(provider);
    final pattern = _WatchPatternAnalyzer.analyze(provider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.accent, AppTheme.accentSecondary],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.insights_rounded, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 10),
            Text('تحلیل هوشمند',
                style: GoogleFonts.vazirmatn(fontWeight: FontWeight.w700)),
          ],
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.accent,
          indicatorWeight: 2,
          labelStyle: GoogleFonts.vazirmatn(fontSize: 12, fontWeight: FontWeight.w600),
          unselectedLabelStyle: GoogleFonts.vazirmatn(fontSize: 12),
          tabs: const [
            Tab(text: 'خلاصه'),
            Tab(text: 'تسلط'),
            Tab(text: 'فعالیت'),
          ],
        ),
      ),
      body: !hasActivity
          ? _buildEmptyState(isDark)
          : TabBarView(
        controller: _tabController,
        children: [
          _buildSummaryTab(provider, isDark, velocity, streak, recommendations),
          _buildMasteryTab(provider, isDark, topicMastery),
          _buildActivityTab(provider, isDark, streak, pattern),
        ],
      ),
    );
  }

  // ───────────── Empty State ─────────────

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.accent.withOpacity(0.1),
                  AppTheme.accentSecondary.withOpacity(0.1),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.insights_outlined,
                size: 52,
                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
          ),
          const SizedBox(height: 20),
          Text('هنوز ویدیویی تماشا نکرده‌اید',
              style: GoogleFonts.vazirmatn(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight),
              textDirection: TextDirection.rtl),
          const SizedBox(height: 10),
          Text('پس از تماشای اولین جلسه، تحلیل هوشمند شما اینجا نمایش داده می‌شود',
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: GoogleFonts.vazirmatn(
                  fontSize: 13,
                  height: 1.7,
                  color: isDark
                      ? AppTheme.textSecondary.withOpacity(0.7)
                      : AppTheme.textSecondaryLight.withOpacity(0.7))),
        ],
      ),
    );
  }

  Widget _buildSummaryTab(
      AppProvider provider,
      bool isDark,
      _LearningVelocity velocity,
      _LearningStreak streak,
      List<_SmartRecommendation> recommendations,
      ) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _buildOverallProgressCard(provider, isDark)
            .animate()
            .fadeIn(duration: 400.ms)
            .slideY(begin: 0.15),
        const SizedBox(height: 14),
        _buildQuickStats(provider, isDark)
            .animate()
            .fadeIn(delay: 80.ms, duration: 400.ms),
        const SizedBox(height: 14),
        _buildVelocityCard(velocity, isDark)
            .animate()
            .fadeIn(delay: 140.ms, duration: 400.ms),
        const SizedBox(height: 14),
        _buildStreakCard(streak, isDark)
            .animate()
            .fadeIn(delay: 180.ms, duration: 400.ms),
        const SizedBox(height: 14),
        _buildSmartRecommendations(recommendations, isDark)
            .animate()
            .fadeIn(delay: 220.ms, duration: 400.ms),
        const SizedBox(height: 14),
        _buildWatchTimeCard(provider, isDark)
            .animate()
            .fadeIn(delay: 260.ms, duration: 400.ms),
      ],
    );
  }

  Widget _buildMasteryTab(
      AppProvider provider,
      bool isDark,
      List<_TopicMastery> mastery,
      ) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _buildTopicMasteryCard(mastery, isDark)
            .animate()
            .fadeIn(duration: 400.ms)
            .slideY(begin: 0.15),
        const SizedBox(height: 14),
        _buildRadarChart(mastery, isDark)
            .animate()
            .fadeIn(delay: 120.ms, duration: 400.ms),
        const SizedBox(height: 14),
        _buildAllLessonsStatus(provider, isDark)
            .animate()
            .fadeIn(delay: 200.ms, duration: 400.ms),
      ],
    );
  }


  Widget _buildActivityTab(
      AppProvider provider,
      bool isDark,
      _LearningStreak streak,
      _WatchPattern pattern,
      ) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _buildCalendarHeatmap(streak, isDark)
            .animate()
            .fadeIn(duration: 400.ms)
            .slideY(begin: 0.15),
        const SizedBox(height: 14),
        _buildWeeklyChart(provider, isDark)
            .animate()
            .fadeIn(delay: 100.ms, duration: 400.ms),
        const SizedBox(height: 14),
        _buildWatchPatternCard(pattern, isDark)
            .animate()
            .fadeIn(delay: 180.ms, duration: 400.ms),
        const SizedBox(height: 14),
        _buildRecentlyWatched(provider, isDark)
            .animate()
            .fadeIn(delay: 240.ms, duration: 400.ms),
      ],
    );
  }

  Widget _buildOverallProgressCard(AppProvider provider, bool isDark) {
    return _Card(
      isDark: isDark,
      gradient: LinearGradient(
        colors: [
          AppTheme.accent.withOpacity(0.08),
          AppTheme.accentSecondary.withOpacity(0.08),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderColor: AppTheme.accent.withOpacity(0.2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('پیشرفت کلی دوره',
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.vazirmatn(
                        fontSize: 13,
                        color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight)),
                const SizedBox(height: 6),
                Text(
                  '${provider.completedCount} از ${provider.totalLessons} جلسه تکمیل شده',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 16),
                LinearPercentIndicator(
                  percent: provider.completionRate.clamp(0.0, 1.0),
                  lineHeight: 10,
                  backgroundColor: isDark
                      ? Colors.white.withOpacity(0.08)
                      : Colors.black.withOpacity(0.08),
                  linearGradient: const LinearGradient(
                      colors: [AppTheme.accent, AppTheme.accentSecondary]),
                  barRadius: const Radius.circular(5),
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${(provider.completionRate * 100).toInt()}% تکمیل شده',
                      style: GoogleFonts.orbitron(
                          fontSize: 11, color: AppTheme.accent, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          CircularPercentIndicator(
            radius: 50,
            lineWidth: 8,
            percent: provider.completionRate.clamp(0.0, 1.0),
            center: Text(
              '${(provider.completionRate * 100).toInt()}%',
              style: GoogleFonts.orbitron(
                  fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.accent),
            ),
            progressColor: AppTheme.accent,
            backgroundColor: AppTheme.accent.withOpacity(0.1),
          ),
        ],
      ),
    );
  }


  Widget _buildQuickStats(AppProvider provider, bool isDark) {
    final watched = provider.progressMap.values
        .where((p) => p.totalWatchedSeconds > 0)
        .length;
    final inProgress = provider.progressMap.values
        .where((p) => !p.isCompleted && p.lastPositionSeconds > 0)
        .length;
    final remaining = provider.totalLessons - provider.completedCount;

    final items = [
      _QuickStatData('تکمیل‌شده', '${provider.completedCount}',
          Icons.check_circle_rounded, AppTheme.success),
      _QuickStatData('در حال مشاهده', '$inProgress',
          Icons.play_circle_outline_rounded, AppTheme.warning),
      _QuickStatData('مشاهده شده', '$watched',
          Icons.remove_red_eye_outlined, AppTheme.accent),
      _QuickStatData('باقی‌مانده', '$remaining',
          Icons.hourglass_empty_rounded, AppTheme.accentSecondary),
    ];

    return Row(
      children: items.asMap().entries.map((entry) {
        final i = entry.key;
        final item = entry.value;
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: i == 0 ? 0 : 8),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: item.color.withOpacity(0.2)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: item.color.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(item.icon, color: item.color, size: 16),
                ),
                const SizedBox(height: 8),
                Text(item.value,
                    style: GoogleFonts.orbitron(
                        fontSize: 18, fontWeight: FontWeight.w800, color: item.color)),
                const SizedBox(height: 4),
                Text(item.label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.vazirmatn(
                        fontSize: 9,
                        color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
                    textDirection: TextDirection.rtl),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildVelocityCard(_LearningVelocity velocity, bool isDark) {
    final trendIcon = velocity.trend > 0.1
        ? Icons.trending_up_rounded
        : velocity.trend < -0.1
        ? Icons.trending_down_rounded
        : Icons.trending_flat_rounded;

    final trendColor = velocity.trend > 0.1
        ? AppTheme.success
        : velocity.trend < -0.1
        ? const Color(0xFFEF4444)
        : AppTheme.warning;

    final trendLabel = velocity.trend > 0.1
        ? 'رو به افزایش'
        : velocity.trend < -0.1
        ? 'رو به کاهش'
        : 'ثابت';

    String completionText;
    if (velocity.estimatedCompletion == null) {
      completionText = 'هنوز مشخص نیست';
    } else if (velocity.daysLeft == 0) {
      completionText = 'تقریباً تموم شده!';
    } else if (velocity.daysLeft <= 7) {
      completionText = '${velocity.daysLeft} روز دیگه';
    } else if (velocity.daysLeft <= 30) {
      completionText = '${(velocity.daysLeft / 7).ceil()} هفته دیگه';
    } else {
      completionText = '${(velocity.daysLeft / 30).ceil()} ماه دیگه';
    }

    return _Card(
      isDark: isDark,
      gradient: LinearGradient(
        colors: [
          AppTheme.accentSecondary.withOpacity(0.07),
          AppTheme.accent.withOpacity(0.04),
        ],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      ),
      borderColor: AppTheme.accentSecondary.withOpacity(0.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('سرعت یادگیری',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.accentSecondary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.speed_rounded,
                    color: AppTheme.accentSecondary, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _VelocityMetric(
                  label: 'جلسه در روز',
                  value: velocity.lessonsPerDay.toStringAsFixed(1),
                  icon: Icons.school_rounded,
                  color: AppTheme.accentSecondary,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _VelocityMetric(
                  label: 'دقیقه در روز',
                  value: velocity.minutesPerDay.toStringAsFixed(0),
                  icon: Icons.timer_rounded,
                  color: AppTheme.accent,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _VelocityMetric(
                  label: 'اتمام دوره',
                  value: completionText,
                  icon: Icons.flag_rounded,
                  color: AppTheme.success,
                  isDark: isDark,
                  isText: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: trendColor.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: trendColor.withOpacity(0.2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(trendLabel,
                    style: GoogleFonts.vazirmatn(
                        fontSize: 11, color: trendColor, fontWeight: FontWeight.w600)),
                const SizedBox(width: 6),
                Text('روند هفته اخیر:',
                    style: GoogleFonts.vazirmatn(
                        fontSize: 11,
                        color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight)),
                const SizedBox(width: 6),
                Icon(trendIcon, color: trendColor, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCard(_LearningStreak streak, bool isDark) {
    final streakColor = streak.currentStreak >= 7
        ? AppTheme.warning
        : streak.currentStreak >= 3
        ? AppTheme.accent
        : AppTheme.textSecondary;

    return _Card(
      isDark: isDark,
      gradient: streak.currentStreak > 0
          ? LinearGradient(colors: [
        streakColor.withOpacity(0.08),
        streakColor.withOpacity(0.03),
      ])
          : null,
      borderColor: streak.currentStreak > 0 ? streakColor.withOpacity(0.25) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.textSecondary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('بهترین: ${streak.longestStreak}',
                            style: GoogleFonts.orbitron(
                                fontSize: 10,
                                color: isDark
                                    ? AppTheme.textSecondary
                                    : AppTheme.textSecondaryLight)),
                        const SizedBox(width: 4),
                        Icon(Icons.emoji_events_rounded,
                            color: AppTheme.warning, size: 14),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text('روزهای متوالی',
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.vazirmatn(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: streakColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(streak.currentStreak > 0 ? '🔥' : '💤',
                        style: const TextStyle(fontSize: 14)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Column(
                children: [
                  Text(
                    '${streak.currentStreak}',
                    style: GoogleFonts.orbitron(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: streakColor),
                  ),
                  Text(
                    streak.studiedToday ? 'روز متوالی 🎯' : 'روز متوالی (امروز مطالعه نکردی)',
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.vazirmatn(
                        fontSize: 12,
                        color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmartRecommendations(
      List<_SmartRecommendation> recs, bool isDark) {
    if (recs.isEmpty) return const SizedBox();

    return _Card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('پیشنهاد هوشمند',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.auto_awesome_rounded,
                    color: AppTheme.accent, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...recs.asMap().entries.map((entry) {
            final i = entry.key;
            final rec = entry.value;
            final priorityColor = i == 0
                ? AppTheme.accent
                : i == 1
                ? AppTheme.accentSecondary
                : AppTheme.warning;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withOpacity(0.03)
                    : Colors.black.withOpacity(0.02),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: priorityColor.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: priorityColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('#${i + 1}',
                            style: GoogleFonts.orbitron(
                                fontSize: 9,
                                color: priorityColor,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'جلسه ${rec.lesson.sessionNumber}: ${rec.lesson.title}',
                          textDirection: TextDirection.rtl,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.vazirmatn(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppTheme.textPrimary
                                  : AppTheme.textPrimaryLight),
                        ),
                        const SizedBox(height: 3),
                        Text(rec.reason,
                            textDirection: TextDirection.rtl,
                            style: GoogleFonts.vazirmatn(
                                fontSize: 10,
                                color: priorityColor)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildWatchTimeCard(AppProvider provider, bool isDark) {
    final total = provider.totalWatchedSeconds;
    final hours = total ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    final seconds = total % 60;

    return _Card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('زمان کل تماشا',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.access_time_rounded,
                    color: AppTheme.accent, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _TimeBox(
                  value: seconds.toString().padLeft(2, '0'),
                  label: 'ثانیه',
                  color: AppTheme.textSecondary,
                  isDark: isDark),
              _TimeSep(isDark: isDark),
              _TimeBox(
                  value: minutes.toString().padLeft(2, '0'),
                  label: 'دقیقه',
                  color: AppTheme.accentSecondary,
                  isDark: isDark),
              _TimeSep(isDark: isDark),
              _TimeBox(
                  value: hours.toString(),
                  label: 'ساعت',
                  color: AppTheme.accent,
                  isDark: isDark),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.success.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.success.withOpacity(0.15)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  _calcAvgPerLesson(provider),
                  style: GoogleFonts.orbitron(
                      fontSize: 12,
                      color: AppTheme.success,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Text('میانگین زمان هر جلسه',
                    style: GoogleFonts.vazirmatn(
                        fontSize: 11,
                        color: isDark
                            ? AppTheme.textSecondary
                            : AppTheme.textSecondaryLight),
                    textDirection: TextDirection.rtl),
                const SizedBox(width: 8),
                const Icon(Icons.trending_up_rounded,
                    color: AppTheme.success, size: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _calcAvgPerLesson(AppProvider provider) {
    final watched =
        provider.progressMap.values.where((p) => p.totalWatchedSeconds > 0).length;
    if (watched == 0) return '0:00';
    final avg = provider.totalWatchedSeconds ~/ watched;
    final m = avg ~/ 60;
    final s = avg % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Widget _buildTopicMasteryCard(List<_TopicMastery> mastery, bool isDark) {
    final colors = [
      AppTheme.accent,
      AppTheme.accentSecondary,
      AppTheme.success,
      AppTheme.warning,
      const Color(0xFFEC4899),
      const Color(0xFF14B8A6),
      const Color(0xFFF97316),
    ];

    return _Card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('تسلط بر موضوعات',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.success.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.workspace_premium_rounded,
                    color: AppTheme.success, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...mastery.asMap().entries.map((entry) {
            final i = entry.key;
            final m = entry.value;
            final color = colors[i % colors.length];
            final masteryPercent = (m.masteryScore * 100).toInt();

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text('$masteryPercent%',
                              style: GoogleFonts.orbitron(
                                  fontSize: 11,
                                  color: color,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(width: 6),
                          Text('${m.completed}/${m.total}',
                              style: GoogleFonts.vazirmatn(
                                  fontSize: 10,
                                  color: isDark
                                      ? AppTheme.textSecondary
                                      : AppTheme.textSecondaryLight)),
                        ],
                      ),
                      Text(m.topic,
                          textDirection: TextDirection.rtl,
                          style: GoogleFonts.vazirmatn(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppTheme.textPrimary
                                  : AppTheme.textPrimaryLight)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearPercentIndicator(
                    percent: m.masteryScore.clamp(0.0, 1.0),
                    lineHeight: 6,
                    backgroundColor: isDark
                        ? Colors.white.withOpacity(0.07)
                        : Colors.black.withOpacity(0.07),
                    linearGradient: LinearGradient(
                        colors: [color.withOpacity(0.7), color]),
                    barRadius: const Radius.circular(3),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRadarChart(List<_TopicMastery> mastery, bool isDark) {
    if (mastery.isEmpty) return const SizedBox();

    final dataEntries = mastery.take(6).map((m) {
      return RadarEntry(value: m.masteryScore * 10);
    }).toList();

    final tickLabels = ['2', '4', '6', '8', '10'];

    return _Card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('نمودار تسلط',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.radar_rounded,
                    color: AppTheme.accent, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: RadarChart(
              RadarChartData(
                dataSets: [
                  RadarDataSet(
                    dataEntries: dataEntries,
                    fillColor: AppTheme.accent.withOpacity(0.15),
                    borderColor: AppTheme.accent,
                    borderWidth: 2,
                    entryRadius: 4,
                  ),
                ],
                radarShape: RadarShape.polygon,
                tickCount: 5,
                ticksTextStyle: GoogleFonts.orbitron(
                    fontSize: 8,
                    color: isDark
                        ? AppTheme.textSecondary
                        : AppTheme.textSecondaryLight),
                radarBorderData: BorderSide(
                    color: isDark
                        ? Colors.white.withOpacity(0.1)
                        : Colors.black.withOpacity(0.1)),
                gridBorderData: BorderSide(
                    color: isDark
                        ? Colors.white.withOpacity(0.07)
                        : Colors.black.withOpacity(0.07)),
                titleTextStyle: GoogleFonts.vazirmatn(
                    fontSize: 9,
                    color: isDark
                        ? AppTheme.textSecondary
                        : AppTheme.textSecondaryLight),
                getTitle: (index, angle) {
                  if (index >= mastery.length) return RadarChartTitle(text: '');
                  final topic = mastery[index].topic;
                  final shortTopic = topic.length > 10
                      ? '${topic.substring(0, 8)}...'
                      : topic;
                  return RadarChartTitle(text: shortTopic);
                },
                tickBorderData: BorderSide(
                    color: isDark
                        ? Colors.white.withOpacity(0.05)
                        : Colors.black.withOpacity(0.05)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllLessonsStatus(AppProvider provider, bool isDark) {
    final lessons = VideoDataService.lessons;

    return _Card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('وضعیت همه جلسات',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.accentSecondary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.format_list_bulleted_rounded,
                    color: AppTheme.accentSecondary, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...lessons.map((lesson) {
            final progress = provider.getProgress(lesson.id);
            final isCompleted = provider.isCompleted(lesson.id);
            final hasProgress =
                (progress?.totalWatchedSeconds ?? 0) > 0 || isCompleted;
            final totalSec = progress?.totalWatchedSeconds ?? 0;
            final watchedMin = totalSec ~/ 60;
            final watchedSec = totalSec % 60;

            Color dotColor;
            IconData dotIcon;
            if (isCompleted) {
              dotColor = AppTheme.success;
              dotIcon = Icons.check_circle_rounded;
            } else if (hasProgress) {
              dotColor = AppTheme.warning;
              dotIcon = Icons.play_circle_rounded;
            } else {
              dotColor = isDark
                  ? Colors.white.withOpacity(0.15)
                  : Colors.black.withOpacity(0.12);
              dotIcon = Icons.radio_button_unchecked_rounded;
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  if (hasProgress)
                    Text(
                      '${watchedMin.toString().padLeft(2, '0')}:${watchedSec.toString().padLeft(2, '0')}',
                      style: GoogleFonts.orbitron(
                          fontSize: 9,
                          color: isCompleted
                              ? AppTheme.success
                              : (isDark
                              ? AppTheme.textSecondary
                              : AppTheme.textSecondaryLight)),
                    )
                  else
                    const SizedBox(width: 20),
                  const Spacer(),
                  Expanded(
                    flex: 10,
                    child: Text(lesson.title,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.vazirmatn(
                            fontSize: 12,
                            color: isCompleted
                                ? AppTheme.success
                                : (isDark
                                ? AppTheme.textPrimary
                                : AppTheme.textPrimaryLight))),
                  ),
                  const SizedBox(width: 8),
                  Icon(dotIcon, color: dotColor, size: 18),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCalendarHeatmap(_LearningStreak streak, bool isDark) {
    return _Card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('فعالیت ۳۰ روز گذشته',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.calendar_month_rounded,
                    color: AppTheme.accent, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: streak.last30Days.asMap().entries.map((entry) {
              final active = entry.value;
              return Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: active
                      ? AppTheme.accent.withOpacity(0.7)
                      : (isDark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.black.withOpacity(0.05)),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: active
                        ? AppTheme.accent.withOpacity(0.3)
                        : Colors.transparent,
                  ),
                ),
                child: active
                    ? const Icon(Icons.check_rounded,
                    size: 14, color: Colors.white)
                    : null,
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('۳۰ روز اخیر',
                  style: GoogleFonts.vazirmatn(
                      fontSize: 10,
                      color: isDark
                          ? AppTheme.textSecondary
                          : AppTheme.textSecondaryLight),
                  textDirection: TextDirection.rtl),
              const SizedBox(width: 8),
              Text(
                '${streak.last30Days.where((d) => d).length} روز فعال',
                style: GoogleFonts.orbitron(
                    fontSize: 10, color: AppTheme.accent, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(AppProvider provider, bool isDark) {
    final now = DateTime.now();
    final weekDays = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));
    final Map<String, int> dayCount = {};

    for (final day in weekDays) {
      dayCount['${day.month}/${day.day}'] = 0;
    }

    for (final p in provider.progressMap.values) {
      if (p.totalWatchedSeconds > 0) {
        final diff = now.difference(p.lastWatchedAt).inDays;
        if (diff <= 6) {
          final key = '${p.lastWatchedAt.month}/${p.lastWatchedAt.day}';
          dayCount[key] = (dayCount[key] ?? 0) + p.totalWatchedSeconds ~/ 60;
        }
      }
    }

    final dayLabels = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    final values = dayCount.values.toList();
    final maxVal = values.fold(0, (a, b) => a > b ? a : b).toDouble();

    return _Card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('فعالیت ۷ روز گذشته',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.accentSecondary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.bar_chart_rounded,
                    color: AppTheme.accentSecondary, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('(دقیقه تماشا شده)',
              style: GoogleFonts.vazirmatn(
                  fontSize: 10,
                  color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
              textDirection: TextDirection.rtl),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: BarChart(
              BarChartData(
                maxY: maxVal == 0 ? 10 : maxVal * 1.3,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: isDark
                        ? Colors.white.withOpacity(0.05)
                        : Colors.black.withOpacity(0.05),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= 7) return const SizedBox();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(dayLabels[idx],
                              style: GoogleFonts.vazirmatn(
                                  fontSize: 10,
                                  color: isDark
                                      ? AppTheme.textSecondary
                                      : AppTheme.textSecondaryLight)),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(7, (i) {
                  final val = values.length > i ? values[i].toDouble() : 0.0;
                  final isToday = i == 6;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: val,
                        width: 18,
                        borderRadius: BorderRadius.circular(6),
                        gradient: LinearGradient(
                          colors: isToday
                              ? [AppTheme.accent, AppTheme.accentSecondary]
                              : [
                            AppTheme.accentSecondary.withOpacity(0.5),
                            AppTheme.accent.withOpacity(0.5),
                          ],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxVal == 0 ? 10 : maxVal * 1.3,
                          color: isDark
                              ? Colors.white.withOpacity(0.04)
                              : Colors.black.withOpacity(0.04),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWatchPatternCard(_WatchPattern pattern, bool isDark) {
    if (pattern.hourlyActivity.isEmpty) return const SizedBox();

    final maxMinutes = pattern.hourlyActivity.values
        .fold(0, (a, b) => a > b ? a : b);

    return _Card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('الگوی مطالعه',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.schedule_rounded,
                    color: AppTheme.warning, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.warning.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.warning.withOpacity(0.2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(pattern.peakHourLabel,
                    style: GoogleFonts.orbitron(
                        fontSize: 14,
                        color: AppTheme.warning,
                        fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                Text('بیشتر در',
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.vazirmatn(
                        fontSize: 12,
                        color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight)),
                const SizedBox(width: 6),
                const Text('⏰', style: TextStyle(fontSize: 16)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 60,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(24, (hour) {
                final minutes = pattern.hourlyActivity[hour] ?? 0;
                final heightRatio = maxMinutes > 0 ? minutes / maxMinutes : 0.0;
                final isPeak = hour == pattern.peakHour;

                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    height: 50 * heightRatio + (heightRatio > 0 ? 4 : 2),
                    decoration: BoxDecoration(
                      color: isPeak
                          ? AppTheme.warning
                          : heightRatio > 0
                          ? AppTheme.accent.withOpacity(0.5)
                          : (isDark
                          ? Colors.white.withOpacity(0.04)
                          : Colors.black.withOpacity(0.04)),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('23',
                  style: GoogleFonts.orbitron(
                      fontSize: 8,
                      color: isDark
                          ? AppTheme.textSecondary
                          : AppTheme.textSecondaryLight)),
              Text('12',
                  style: GoogleFonts.orbitron(
                      fontSize: 8,
                      color: isDark
                          ? AppTheme.textSecondary
                          : AppTheme.textSecondaryLight)),
              Text('0',
                  style: GoogleFonts.orbitron(
                      fontSize: 8,
                      color: isDark
                          ? AppTheme.textSecondary
                          : AppTheme.textSecondaryLight)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentlyWatched(AppProvider provider, bool isDark) {
    final recent = provider.recentlyWatched;
    if (recent.isEmpty) return const SizedBox();

    return _Card(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('اخیراً تماشا شده',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.history_rounded,
                    color: AppTheme.warning, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...recent.map((progress) {
            final lesson = VideoDataService.getById(progress.videoId);
            if (lesson == null) return const SizedBox();

            final watchMin = progress.totalWatchedSeconds ~/ 60;
            final watchSec = progress.totalWatchedSeconds % 60;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withOpacity(0.03)
                    : Colors.black.withOpacity(0.02),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: progress.isCompleted
                      ? AppTheme.success.withOpacity(0.2)
                      : AppTheme.warning.withOpacity(0.15),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: progress.isCompleted
                          ? AppTheme.success.withOpacity(0.12)
                          : AppTheme.warning.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      progress.isCompleted
                          ? Icons.check_circle
                          : Icons.play_circle_outline,
                      color: progress.isCompleted
                          ? AppTheme.success
                          : AppTheme.warning,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(lesson.title,
                            textDirection: TextDirection.rtl,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.vazirmatn(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppTheme.textPrimary
                                    : AppTheme.textPrimaryLight)),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(_formatDate(progress.lastWatchedAt),
                                style: GoogleFonts.vazirmatn(
                                    fontSize: 10,
                                    color: isDark
                                        ? AppTheme.textSecondary
                                        : AppTheme.textSecondaryLight),
                                textDirection: TextDirection.rtl),
                            const SizedBox(width: 10),
                            Text(
                              '${watchMin.toString().padLeft(2, '0')}:${watchSec.toString().padLeft(2, '0')} تماشا',
                              style: GoogleFonts.orbitron(
                                  fontSize: 9,
                                  color: progress.isCompleted
                                      ? AppTheme.success
                                      : AppTheme.warning),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes} دقیقه پیش';
    if (diff.inHours < 24) return '${diff.inHours} ساعت پیش';
    return '${diff.inDays} روز پیش';
  }
}

class _QuickStatData {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _QuickStatData(this.label, this.value, this.icon, this.color);
}

class _VelocityMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDark;
  final bool isText;

  const _VelocityMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.isDark,
    this.isText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center,
            style: isText
                ? GoogleFonts.vazirmatn(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color)
                : GoogleFonts.orbitron(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: color),
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.vazirmatn(
                fontSize: 9,
                color:
                isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
            textDirection: TextDirection.rtl,
          ),
        ],
      ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  final bool isDark;

  const _TimeBox(
      {required this.value,
        required this.label,
        required this.color,
        required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Text(value,
              style: GoogleFonts.orbitron(
                  fontSize: 24, fontWeight: FontWeight.w800, color: color)),
        ),
        const SizedBox(height: 4),
        Text(label,
            style: GoogleFonts.vazirmatn(
                fontSize: 10,
                color:
                isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight)),
      ],
    );
  }
}

class _TimeSep extends StatelessWidget {
  final bool isDark;
  const _TimeSep({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(':',
          style: GoogleFonts.orbitron(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color:
              isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight)),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  final bool isDark;
  final Gradient? gradient;
  final Color? borderColor;

  const _Card(
      {required this.child,
        required this.isDark,
        this.gradient,
        this.borderColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: gradient == null
            ? (isDark ? AppTheme.cardDark : AppTheme.cardLight)
            : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: borderColor ??
              (isDark
                  ? Colors.white.withOpacity(0.06)
                  : Colors.black.withOpacity(0.06)),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.15 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}