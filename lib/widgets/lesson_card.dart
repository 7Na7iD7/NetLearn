import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/video_lesson.dart';
import '../utils/app_theme.dart';
import '../screens/video_player_screen.dart';

class LessonCard extends StatelessWidget {
  final VideoLesson lesson;
  final bool isCompleted;
  final int lastPosition;

  const LessonCard({
    super.key,
    required this.lesson,
    required this.isCompleted,
    required this.lastPosition,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoPlayerScreen(lesson: lesson),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCompleted
                ? AppTheme.success.withOpacity(0.3)
                : (isDark
                    ? Colors.white.withOpacity(0.05)
                    : Colors.black.withOpacity(0.06)),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _buildThumbnail(isDark),
              const SizedBox(width: 14),
              Expanded(child: _buildInfo(isDark)),
              if (isCompleted) _buildCompletedBadge(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail(bool isDark) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isCompleted
              ? [
                  AppTheme.success.withOpacity(0.2),
                  AppTheme.success.withOpacity(0.1),
                ]
              : [
                  AppTheme.accent.withOpacity(0.15),
                  AppTheme.accentSecondary.withOpacity(0.15),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: isCompleted
            ? const Icon(Icons.check_circle, color: AppTheme.success, size: 28)
            : lastPosition > 0
                ? Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(Icons.play_circle_outline,
                          color: AppTheme.accent, size: 28),
                      Positioned(
                        bottom: 6,
                        right: 6,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppTheme.warning,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: AppTheme.warning.withOpacity(0.5),
                                  blurRadius: 4)
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : Text(
                    '${lesson.sessionNumber}',
                    style: GoogleFonts.orbitron(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppTheme.textPrimary
                          : AppTheme.textPrimaryLight,
                    ),
                  ),
      ),
    );
  }

  Widget _buildInfo(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          lesson.title,
          textAlign: TextAlign.right,
          textDirection: TextDirection.rtl,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.vazirmatn(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              lesson.duration,
              style: GoogleFonts.orbitron(
                fontSize: 11,
                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.accentSecondary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                lesson.topic,
                style: GoogleFonts.vazirmatn(
                  fontSize: 10,
                  color: AppTheme.accentSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        if (lastPosition > 0 && !isCompleted) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'ادامه از ${_formatTime(lastPosition)}',
                style: GoogleFonts.vazirmatn(
                  fontSize: 10,
                  color: AppTheme.warning,
                ),
                textDirection: TextDirection.rtl,
              ),
              const SizedBox(width: 4),
              const Icon(Icons.restore, color: AppTheme.warning, size: 12),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildCompletedBadge() {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppTheme.success.withOpacity(0.12),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.done_all, color: AppTheme.success, size: 16),
    );
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
