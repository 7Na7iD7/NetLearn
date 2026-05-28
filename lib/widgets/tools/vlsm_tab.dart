import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/app_theme.dart';
import '../../utils/network_calculator.dart';
import 'tools_shared_widgets.dart';

class VlsmTab extends StatefulWidget {
  final bool isDark;

  const VlsmTab({super.key, required this.isDark});

  @override
  State<VlsmTab> createState() => _VlsmTabState();
}

class _VlsmTabState extends State<VlsmTab> {
  final _networkController = TextEditingController(text: '192.168.1.0');
  final _prefixController = TextEditingController(text: '24');
  final _hostsController = TextEditingController(text: '50, 30, 10');
  List<String> _results = [];

  @override
  void dispose() {
    _networkController.dispose();
    _prefixController.dispose();
    _hostsController.dispose();
    super.dispose();
  }

  void _calculate() {
    try {
      final hostCounts = _hostsController.text
          .split(RegExp(r'[,،\s]+'))
          .where((s) => s.isNotEmpty)
          .map((s) => int.parse(s.trim()))
          .toList();

      if (hostCounts.isEmpty) throw Exception();

      setState(() {
        _results = NetworkCalculator.vlsmSubnets(
          _networkController.text.trim(),
          int.parse(_prefixController.text.trim()),
          hostCounts,
        );
      });
    } catch (_) {
      showErrorSnackbar(context, 'ورودی نامعتبر است');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        _InfoBanner(isDark: widget.isDark),
        const SizedBox(height: 16),
        _buildInputCard(),
        const SizedBox(height: 16),
        if (_results.isNotEmpty) _buildResultsList(),
      ],
    );
  }

  Widget _buildInputCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: widget.isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accent.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'VLSM Calculator',
            style: GoogleFonts.orbitron(
              fontSize: 13,
              color: AppTheme.accentSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: ToolTextField(
                  controller: _networkController,
                  label: 'Network Address',
                  hint: '192.168.1.0',
                  isDark: widget.isDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ToolTextField(
                  controller: _prefixController,
                  label: 'Prefix',
                  hint: '24',
                  isNumber: true,
                  isDark: widget.isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ToolTextField(
            controller: _hostsController,
            label: 'تعداد هاست هر ساب‌نت (با کاما جدا کنید)',
            hint: '50, 30, 10',
            isDark: widget.isDark,
          ),
          const SizedBox(height: 16),
          GradientButton(
            onTap: _calculate,
            label: 'تخصیص VLSM',
            colors: const [AppTheme.accentSecondary, AppTheme.accent],
            height: 48,
          ),
        ],
      ),
    );
  }

  Widget _buildResultsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            'نتایج VLSM',
            style: GoogleFonts.orbitron(
              fontSize: 13,
              color: AppTheme.accentSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ...List.generate(_results.length, (i) {
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: widget.isDark ? AppTheme.cardDark : AppTheme.cardLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.accent.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [AppTheme.accent, AppTheme.accentSecondary]),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Subnet ${i + 1}',
                    style: GoogleFonts.orbitron(
                        fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _results[i],
                    style: GoogleFonts.orbitron(
                        fontSize: 11, color: AppTheme.accent, height: 1.5),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: Duration(milliseconds: 80 * i)).slideX(begin: 0.1);
        }),
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final bool isDark;
  const _InfoBanner({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.accentSecondary.withOpacity(0.1),
            AppTheme.accent.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.accentSecondary.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'VLSM تخصیص هوشمند ساب‌نت بر اساس تعداد هاست مورد نیاز هر شبکه است. بزرگ‌ترین شبکه اول تخصیص می‌یابد.',
              textDirection: TextDirection.rtl,
              style: GoogleFonts.vazirmatn(
                fontSize: 12,
                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Icon(Icons.info_outline_rounded, color: AppTheme.accentSecondary, size: 22),
        ],
      ),
    );
  }
}
