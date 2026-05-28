import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_theme.dart';
import 'main_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Future<void> _goToMain(BuildContext context) async {
    // ذخیره اینکه welcome screen دیده شده
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_welcome', true);

    if (!context.mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const MainScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    const Color(0xFF0A0E1A),
                    const Color(0xFF0D1B2A),
                    const Color(0xFF0A0E1A),
                  ]
                : [
                    const Color(0xFFEFF6FF),
                    const Color(0xFFE0E7FF),
                    const Color(0xFFEFF6FF),
                  ],
          ),
        ),
        child: Stack(
          children: [
            _buildNetworkGrid(isDark),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    const Spacer(flex: 2),
                    _buildLogo(isDark),
                    const SizedBox(height: 32),
                    _buildTitle(isDark),
                    const SizedBox(height: 16),
                    _buildSubtitle(isDark),
                    const Spacer(flex: 3),
                    _buildStats(isDark),
                    const SizedBox(height: 40),
                    _buildStartButton(context, isDark),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNetworkGrid(bool isDark) {
    return CustomPaint(
      size: const Size(double.infinity, double.infinity),
      painter: _NetworkGridPainter(isDark: isDark),
    );
  }

  Widget _buildLogo(bool isDark) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppTheme.accent, AppTheme.accentSecondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.accent.withOpacity(0.4),
            blurRadius: 32,
            spreadRadius: 4,
          ),
        ],
      ),
      child: const Icon(Icons.hub_rounded, color: Colors.white, size: 48),
    )
        .animate()
        .fadeIn(duration: 600.ms)
        .scale(begin: const Offset(0.6, 0.6), duration: 600.ms, curve: Curves.elasticOut);
  }

  Widget _buildTitle(bool isDark) {
    return Column(
      children: [
        Text(
          'NetLearn',
          style: GoogleFonts.orbitron(
            fontSize: 40,
            fontWeight: FontWeight.w900,
            foreground: Paint()
              ..shader = const LinearGradient(
                colors: [AppTheme.accent, AppTheme.accentSecondary],
              ).createShader(const Rect.fromLTWH(0, 0, 200, 60)),
          ),
        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.3, duration: 500.ms),
        const SizedBox(height: 8),
        Text(
          'شبکه‌های کامپیوتری',
          style: GoogleFonts.vazirmatn(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
          ),
          textDirection: TextDirection.rtl,
        ).animate().fadeIn(delay: 300.ms),
      ],
    );
  }

  Widget _buildSubtitle(bool isDark) {
    return Text(
      'یادگیری اصولی و ساختارمند\nمفاهیم پایه تا پیشرفته شبکه',
      textAlign: TextAlign.center,
      textDirection: TextDirection.rtl,
      style: GoogleFonts.vazirmatn(
        fontSize: 15,
        height: 1.8,
        color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
      ),
    ).animate().fadeIn(delay: 400.ms);
  }

  Widget _buildStats(bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _statItem('20', 'جلسه', Icons.play_circle_outline, isDark),
        const SizedBox(width: 32),
        _statItem('16+', 'ساعت', Icons.timer_outlined, isDark),
        const SizedBox(width: 32),
        _statItem('HD', 'کیفیت', Icons.hd_outlined, isDark),
      ],
    ).animate().fadeIn(delay: 500.ms);
  }

  Widget _statItem(String value, String label, IconData icon, bool isDark) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.accent, size: 24),
        const SizedBox(height: 6),
        Text(value,
            style: GoogleFonts.orbitron(
                fontSize: 20, fontWeight: FontWeight.w700,
                color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
        Text(label,
            style: GoogleFonts.vazirmatn(
                fontSize: 12,
                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight)),
      ],
    );
  }

  Widget _buildStartButton(BuildContext context, bool isDark) {
    return GestureDetector(
      onTap: () => _goToMain(context),
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.accent, AppTheme.accentSecondary],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.accent.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Center(
          child: Text(
            'شروع یادگیری',
            style: GoogleFonts.vazirmatn(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(delay: 600.ms)
        .slideY(begin: 0.3, duration: 500.ms);
  }
}

class _NetworkGridPainter extends CustomPainter {
  final bool isDark;
  _NetworkGridPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? AppTheme.accent : AppTheme.accentSecondary).withOpacity(0.04)
      ..strokeWidth = 1;

    const step = 60.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final dotPaint = Paint()
      ..color = (isDark ? AppTheme.accent : AppTheme.accentSecondary).withOpacity(0.12)
      ..style = PaintingStyle.fill;

    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 2, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
