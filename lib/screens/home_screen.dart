import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/video_data_service.dart';
import '../utils/app_theme.dart';
import '../widgets/lesson_card.dart';
import 'analytics_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lessons = VideoDataService.lessons;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppTheme.accent, AppTheme.accentSecondary]),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.hub_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Text(
              'NetLearn',
              style: GoogleFonts.orbitron(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                foreground: Paint()
                  ..shader = const LinearGradient(
                    colors: [AppTheme.accent, AppTheme.accentSecondary],
                  ).createShader(const Rect.fromLTWH(0, 0, 120, 24)),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics_outlined),
            tooltip: 'تحلیل پیشرفت',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
            ),
          ),
        ],
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _buildProgressHeader(context, provider, isDark),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  return LessonCard(
                    lesson: lessons[index],
                    isCompleted: provider.isCompleted(lessons[index].id),
                    lastPosition: provider.getLastPosition(lessons[index].id),
                  ).animate().fadeIn(
                        delay: Duration(milliseconds: 50 * index),
                        duration: 400.ms,
                      );
                },
                childCount: lessons.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressHeader(
      BuildContext context, AppProvider provider, bool isDark) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  AppTheme.accent.withOpacity(0.15),
                  AppTheme.accentSecondary.withOpacity(0.15),
                ]
              : [
                  AppTheme.accentSecondary.withOpacity(0.08),
                  AppTheme.accent.withOpacity(0.08),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.accent.withOpacity(isDark ? 0.2 : 0.15),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'پیشرفت دوره',
                  style: GoogleFonts.vazirmatn(
                    fontSize: 13,
                    color: isDark
                        ? AppTheme.textSecondary
                        : AppTheme.textSecondaryLight,
                  ),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 4),
                Text(
                  '${provider.completedCount} از ${provider.totalLessons} جلسه',
                  style: GoogleFonts.vazirmatn(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppTheme.textPrimary
                        : AppTheme.textPrimaryLight,
                  ),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 12),
                LinearPercentIndicator(
                  percent: provider.completionRate.clamp(0.0, 1.0),
                  lineHeight: 8,
                  backgroundColor: isDark
                      ? Colors.white.withOpacity(0.08)
                      : Colors.black.withOpacity(0.08),
                  linearGradient: const LinearGradient(
                    colors: [AppTheme.accent, AppTheme.accentSecondary],
                  ),
                  barRadius: const Radius.circular(4),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          CircularPercentIndicator(
            radius: 40,
            lineWidth: 6,
            percent: provider.completionRate.clamp(0.0, 1.0),
            center: Text(
              '${(provider.completionRate * 100).toInt()}%',
              style: GoogleFonts.orbitron(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.accent,
              ),
            ),
            progressColor: AppTheme.accent,
            backgroundColor: AppTheme.accent.withOpacity(0.12),
          ),
        ],
      ),
    );
  }
}
