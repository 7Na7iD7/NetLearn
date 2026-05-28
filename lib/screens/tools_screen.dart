import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_theme.dart';
import 'network_methods_screen.dart';
import 'error_detection_screen.dart';
import 'error_correction_screen.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'دانشکده محاسبات شبکه',
          style: GoogleFonts.vazirmatn(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        centerTitle: true,
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'ابزارهای تحلیلی و گام‌به‌گام را انتخاب کنید',
            textAlign: TextAlign.right,
            style: GoogleFonts.vazirmatn(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
            ),
          ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.1),
          const SizedBox(height: 20),

          _buildHubCard(
            context: context,
            title: 'تحلیل فرمولی و گام‌به‌گام IP',
            subtitle: 'محاسبه آکتت جادویی، ماسک، تعداد سابنت‌ها و محدوده IPها همراه با فرمول تشریحی',
            icon: Icons.lan_outlined,
            gradientColors: [AppTheme.accent, AppTheme.accent.withOpacity(0.7)],
            isDark: isDark,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const NetworkMethodsScreen()),
            ),
          ).animate().fadeIn(delay: 100.ms).slideX(begin: 0.1),

          const SizedBox(height: 16),

          _buildHubCard(
            context: context,
            title: 'کدگذاری خطا — فرستنده',
            subtitle: 'محاسبه گام‌به‌گام باقیمانده CRC و موقعیت‌دهی بیت‌های توازن هامینگ برای تولید Codeword',
            icon: Icons.shield_outlined,
            gradientColors: [AppTheme.accentSecondary, AppTheme.accentSecondary.withOpacity(0.7)],
            isDark: isDark,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ErrorDetectionScreen()),
            ),
          ).animate().fadeIn(delay: 200.ms).slideX(begin: 0.1),

          const SizedBox(height: 16),

          _buildHubCard(
            context: context,
            title: 'تشخیص و تصحیح خطا — گیرنده',
            subtitle: 'بررسی Codeword دریافتی با CRC و هامینگ، محاسبه syndrome و تصحیح خودکار بیت خطادار',
            icon: Icons.find_replace_rounded,
            gradientColors: [AppTheme.error, AppTheme.error.withOpacity(0.7)],
            isDark: isDark,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ErrorCorrectionScreen()),
            ),
          ).animate().fadeIn(delay: 300.ms).slideX(begin: 0.1),
        ],
      ),
    );
  }

  Widget _buildHubCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradientColors,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
          ),
          boxShadow: [
            BoxShadow(
              color: gradientColors[0].withOpacity(0.06),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 16,
              color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
            ),
            const Spacer(),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.right,
                    style: GoogleFonts.vazirmatn(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.vazirmatn(
                      fontSize: 12,
                      height: 1.6,
                      color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
          ],
        ),
      ),
    );
  }
}