import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../utils/app_theme.dart';
import '../services/video_data_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'تنظیمات',
          style: GoogleFonts.vazirmatn(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _buildProfileCard(provider, isDark)
              .animate()
              .fadeIn(duration: 400.ms),
          const SizedBox(height: 16),
          _buildSection(
            title: 'ظاهر',
            isDark: isDark,
            children: [
              _SettingsTile(
                icon: provider.isDarkMode
                    ? Icons.dark_mode
                    : Icons.light_mode_outlined,
                iconColor:
                    provider.isDarkMode ? AppTheme.accentSecondary : AppTheme.warning,
                title: provider.isDarkMode ? 'حالت تاریک' : 'حالت روشن',
                subtitle: 'تغییر تم اپلیکیشن',
                isDark: isDark,
                onTap: () => provider.toggleTheme(),
                trailing: Switch.adaptive(
                  value: provider.isDarkMode,
                  onChanged: (_) => provider.toggleTheme(),
                  activeColor: AppTheme.accent,
                ),
              ),
            ],
          ).animate().fadeIn(delay: 100.ms, duration: 400.ms),
          const SizedBox(height: 16),
          _buildSection(
            title: 'اطلاعات دوره',
            isDark: isDark,
            children: [
              _SettingsTile(
                icon: Icons.play_lesson_outlined,
                iconColor: AppTheme.accent,
                title: 'تعداد جلسات',
                subtitle: '${VideoDataService.lessons.length} جلسه آموزشی',
                isDark: isDark,
              ),
              _SettingsTile(
                icon: Icons.check_circle_outline,
                iconColor: AppTheme.success,
                title: 'جلسات تکمیل‌شده',
                subtitle:
                    '${provider.completedCount} از ${provider.totalLessons} جلسه',
                isDark: isDark,
              ),
              _SettingsTile(
                icon: Icons.timer_outlined,
                iconColor: AppTheme.warning,
                title: 'زمان کل تماشا',
                subtitle: _formatWatchTime(provider.totalWatchedSeconds),
                isDark: isDark,
              ),
            ],
          ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
          const SizedBox(height: 16),
          _buildSection(
            title: 'داده‌ها',
            isDark: isDark,
            children: [
              _SettingsTile(
                icon: Icons.delete_sweep_outlined,
                iconColor: Colors.redAccent,
                title: 'پاک‌کردن پیشرفت',
                subtitle: 'تمام داده‌های پیشرفت حذف می‌شود',
                isDark: isDark,
                onTap: () => _showClearConfirmDialog(context, provider),
              ),
            ],
          ).animate().fadeIn(delay: 300.ms, duration: 400.ms),
          const SizedBox(height: 16),
          _buildAboutCard(isDark)
              .animate()
              .fadeIn(delay: 400.ms, duration: 400.ms),
        ],
      ),
    );
  }

  Widget _buildProfileCard(AppProvider provider, bool isDark) {
    return Container(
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
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'دانشجوی شبکه‌های کامپیوتری',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppTheme.textPrimary
                        : AppTheme.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${(provider.completionRate * 100).toInt()}٪ از دوره تکمیل شده',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                    fontSize: 13,
                    color: AppTheme.accent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppTheme.accent, AppTheme.accentSecondary],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.accent.withOpacity(0.3),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ],
            ),
            child:
                const Icon(Icons.person_outline, color: Colors.white, size: 28),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required bool isDark,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 4, bottom: 8),
          child: Text(
            title,
            textDirection: TextDirection.rtl,
            style: GoogleFonts.vazirmatn(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.accent,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.black.withOpacity(0.06),
              width: 1,
            ),
          ),
          child: Column(
            children: children
                .asMap()
                .entries
                .map((entry) => Column(
                      children: [
                        entry.value,
                        if (entry.key < children.length - 1)
                          Divider(
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                            color: isDark
                                ? Colors.white.withOpacity(0.05)
                                : Colors.black.withOpacity(0.05),
                          ),
                      ],
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildAboutCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.05)
              : Colors.black.withOpacity(0.06),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.accent, AppTheme.accentSecondary],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child:
                const Icon(Icons.hub_rounded, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 14),
          Text(
            'NetLearn',
            style: GoogleFonts.orbitron(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              foreground: Paint()
                ..shader = const LinearGradient(
                  colors: [AppTheme.accent, AppTheme.accentSecondary],
                ).createShader(const Rect.fromLTWH(0, 0, 140, 32)),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'نسخه ۱.۰.۰',
            style: GoogleFonts.vazirmatn(
              fontSize: 13,
              color:
                  isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
            ),
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 8),
          Text(
            'اپلیکیشن آموزش شبکه‌های کامپیوتری\nطراحی‌شده برای یادگیری اصولی و ساختارمند',
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: GoogleFonts.vazirmatn(
              fontSize: 12,
              height: 1.7,
              color: isDark
                  ? AppTheme.textSecondary
                  : AppTheme.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }

  void _showClearConfirmDialog(BuildContext context, AppProvider provider) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'پاک‌کردن پیشرفت',
          textDirection: TextDirection.rtl,
          style: GoogleFonts.vazirmatn(
            fontWeight: FontWeight.w700,
            color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
          ),
        ),
        content: Text(
          'تمام پیشرفت‌ها، موقعیت‌های ذخیره‌شده و جلسات تکمیل‌شده حذف خواهند شد. این عمل قابل بازگشت نیست.',
          textDirection: TextDirection.rtl,
          style: GoogleFonts.vazirmatn(
            fontSize: 14,
            height: 1.6,
            color: isDark
                ? AppTheme.textSecondary
                : AppTheme.textSecondaryLight,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'انصراف',
              style: GoogleFonts.vazirmatn(
                  color: isDark
                      ? AppTheme.textSecondary
                      : AppTheme.textSecondaryLight),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              await provider.clearAllProgress();
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'تمام داده‌های پیشرفت پاک شد',
                      style: GoogleFonts.vazirmatn(),
                      textDirection: TextDirection.rtl,
                    ),
                    backgroundColor: Colors.redAccent,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                );
              }
            },
            child: Text('پاک‌کردن', style: GoogleFonts.vazirmatn()),
          ),
        ],
      ),
    );
  }

  String _formatWatchTime(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    if (h > 0) return '$h ساعت و $m دقیقه';
    return '$m دقیقه';
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool isDark;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.isDark,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: onTap != null ? null : Colors.transparent,
        highlightColor: onTap != null ? null : Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              if (trailing != null) trailing!,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      title,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.vazirmatn(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? AppTheme.textPrimary
                            : AppTheme.textPrimaryLight,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.vazirmatn(
                        fontSize: 12,
                        color: isDark
                            ? AppTheme.textSecondary
                            : AppTheme.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
