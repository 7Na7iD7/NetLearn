import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/app_theme.dart';
import '../../utils/network_calculator.dart';
import 'tools_shared_widgets.dart';
import '/../../models/tools_models.dart';

class ConverterTab extends StatefulWidget {
  final bool isDark;

  const ConverterTab({super.key, required this.isDark});

  @override
  State<ConverterTab> createState() => _ConverterTabState();
}

class _ConverterTabState extends State<ConverterTab> {
  final _inputController = TextEditingController(text: '192');
  final _ipBinController = TextEditingController(text: '192.168.1.1');
  String _fromBase = 'decimal';
  BinaryConversionResult? _result;
  String _ipBinaryResult = '';

  static const _bases = [
    {'key': 'decimal', 'label': 'Decimal', 'icon': Icons.onetwothree},
    {'key': 'binary',  'label': 'Binary',  'icon': Icons.looks_two_outlined},
    {'key': 'hex',     'label': 'Hex',     'icon': Icons.hexagon_outlined},
    {'key': 'octal',   'label': 'Octal',   'icon': Icons.filter_8_outlined},
  ];

  @override
  void dispose() {
    _inputController.dispose();
    _ipBinController.dispose();
    super.dispose();
  }

  void _convert() {
    try {
      final input = _inputController.text.trim();
      if (input.isEmpty) return;
      setState(() {
        _result = NetworkCalculator.convertNumber(input, _fromBase);
      });
    } catch (_) {
      showErrorSnackbar(context, 'ورودی نامعتبر');
    }
  }

  void _convertIpToBinary() {
    final r = NetworkCalculator.ipToBinary(_ipBinController.text);
    setState(() => _ipBinaryResult = r);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        _buildConverterCard(),
        const SizedBox(height: 16),
        if (_result != null) _buildResultsCard(),
        const SizedBox(height: 16),
        _buildIpBinaryCard(),
      ],
    );
  }


  Widget _buildConverterCard() {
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
            'مبدل پایه عددی',
            style: GoogleFonts.vazirmatn(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: widget.isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
            ),
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 14),
          Text('تبدیل از:',
              style: GoogleFonts.vazirmatn(fontSize: 12, color: AppTheme.textSecondary),
              textDirection: TextDirection.rtl),
          const SizedBox(height: 10),
          _BaseSelector(
            bases: _bases,
            selected: _fromBase,
            isDark: widget.isDark,
            onSelect: (key) => setState(() => _fromBase = key),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: widget.isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.black.withOpacity(0.04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.accent.withOpacity(0.2)),
            ),
            child: TextField(
              controller: _inputController,
              textAlign: TextAlign.center,
              style: GoogleFonts.orbitron(
                  fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.accent),
              decoration: InputDecoration(
                hintText: 'عدد مورد نظر...',
                hintStyle: GoogleFonts.orbitron(
                    fontSize: 14, color: AppTheme.textSecondary.withOpacity(0.4)),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(height: 14),
          GradientButton(
            onTap: _convert,
            label: 'تبدیل به همه مبناها',
            height: 48,
          ),
        ],
      ),
    );
  }

  Widget _buildResultsCard() {
    final items = [
      ConvResult('Decimal',     _result!.decimal, Icons.onetwothree,       AppTheme.accent),
      ConvResult('Binary',      _result!.binary,  Icons.looks_two_outlined, AppTheme.accentSecondary),
      ConvResult('Hexadecimal', _result!.hex,     Icons.hexagon_outlined,   AppTheme.success),
      ConvResult('Octal',       _result!.octal,   Icons.filter_8_outlined,  AppTheme.warning),
    ];

    return Column(
      children: items.asMap().entries.map((entry) {
        final i = entry.key;
        final item = entry.value;
        return GestureDetector(
          onTap: () {
            Clipboard.setData(ClipboardData(text: item.value));
            showCopySnackbar(context, item.base);
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: widget.isDark ? AppTheme.cardDark : AppTheme.cardLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: item.color.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Icon(Icons.copy_outlined, size: 14, color: item.color.withOpacity(0.5)),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(item.base,
                        style: GoogleFonts.orbitron(fontSize: 10, color: AppTheme.textSecondary)),
                    const SizedBox(height: 4),
                    Text(item.value,
                        style: GoogleFonts.orbitron(
                            fontSize: 16, fontWeight: FontWeight.w800, color: item.color)),
                  ],
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: item.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(item.icon, color: item.color, size: 18),
                ),
              ],
            ),
          ).animate().fadeIn(delay: Duration(milliseconds: 80 * i)),
        );
      }).toList(),
    );
  }


  Widget _buildIpBinaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: widget.isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accentSecondary.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'تبدیل IP به باینری',
            style: GoogleFonts.vazirmatn(
                fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.accentSecondary),
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              GestureDetector(
                onTap: _convertIpToBinary,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.accentSecondary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.accentSecondary.withOpacity(0.3)),
                  ),
                  child: Text('تبدیل',
                      style: GoogleFonts.vazirmatn(
                          color: AppTheme.accentSecondary, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _ipBinController,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.orbitron(
                      fontSize: 13,
                      color: widget.isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight),
                  decoration: InputDecoration(
                    hintText: '192.168.1.1',
                    hintStyle: GoogleFonts.orbitron(
                        fontSize: 12, color: AppTheme.textSecondary.withOpacity(0.4)),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          BorderSide(color: AppTheme.accentSecondary.withOpacity(0.2)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          BorderSide(color: AppTheme.accentSecondary.withOpacity(0.2)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ),
              ),
            ],
          ),
          if (_ipBinaryResult.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.accentSecondary.withOpacity(0.07),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _ipBinaryResult,
                style: GoogleFonts.orbitron(
                    fontSize: 12,
                    color: AppTheme.accentSecondary,
                    letterSpacing: 2,
                    height: 1.5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}


class _BaseSelector extends StatelessWidget {
  final List<Map<String, Object>> bases;
  final String selected;
  final bool isDark;
  final ValueChanged<String> onSelect;

  const _BaseSelector({
    required this.bases,
    required this.selected,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: bases.map((base) {
        final isSelected = selected == base['key'];
        return Expanded(
          child: GestureDetector(
            onTap: () => onSelect(base['key'] as String),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(
                        colors: [AppTheme.accent, AppTheme.accentSecondary])
                    : null,
                color: isSelected
                    ? null
                    : (isDark
                        ? Colors.white.withOpacity(0.05)
                        : Colors.black.withOpacity(0.05)),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? Colors.transparent
                      : AppTheme.accent.withOpacity(0.15),
                ),
              ),
              child: Column(
                children: [
                  Icon(base['icon'] as IconData,
                      size: 16,
                      color: isSelected ? Colors.white : AppTheme.textSecondary),
                  const SizedBox(height: 3),
                  Text(
                    base['label'] as String,
                    style: GoogleFonts.orbitron(
                      fontSize: 9,
                      color: isSelected ? Colors.white : AppTheme.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
