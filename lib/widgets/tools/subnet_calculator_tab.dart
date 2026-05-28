import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/app_theme.dart';
import '../../utils/network_calculator.dart';
import 'tools_shared_widgets.dart';
import '../../models/tools_models.dart';

class SubnetCalculatorTab extends StatefulWidget {
  final bool isDark;

  const SubnetCalculatorTab({super.key, required this.isDark});

  @override
  State<SubnetCalculatorTab> createState() => _SubnetCalculatorTabState();
}

class _SubnetCalculatorTabState extends State<SubnetCalculatorTab> {
  final _ipController = TextEditingController(text: '192.168.1.100');
  final _prefixController = TextEditingController(text: '24');
  SubnetResult? _result;
  bool _showBinary = false;

  @override
  void dispose() {
    _ipController.dispose();
    _prefixController.dispose();
    super.dispose();
  }

  void _calculate() {
    final ip = _ipController.text.trim();
    final prefixText = _prefixController.text.trim();
    if (ip.isEmpty || prefixText.isEmpty) return;
    try {
      setState(() {
        _result = NetworkCalculator.calculate(ip, int.parse(prefixText));
      });
    } catch (_) {
      showErrorSnackbar(context, 'آدرس IP یا Prefix نامعتبر است');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        _buildInputSection(),
        const SizedBox(height: 16),
        if (_result != null) ...[
          _buildResultHeader(),
          const SizedBox(height: 12),
          _buildResultGrid(),
          const SizedBox(height: 12),
          _buildRangeCard(),
          const SizedBox(height: 12),
          _buildClassAnalysisCard(),
          const SizedBox(height: 12),
          _buildValidityCard(),
          const SizedBox(height: 12),
          _buildBinaryToggle(),
          if (_showBinary) ...[
            const SizedBox(height: 12),
            _buildBinaryCard(),
          ],
        ],
      ],
    );
  }


  Widget _buildInputSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: widget.isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accent.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.accent.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            children: [
              const Icon(Icons.router_outlined, color: AppTheme.accent, size: 16),
              const SizedBox(width: 6),
              Text(
                'محاسبه‌گر ساب‌نت',
                style: GoogleFonts.orbitron(
                  fontSize: 12,
                  color: AppTheme.accent,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: ToolTextField(
                  controller: _ipController,
                  label: 'IP Address',
                  hint: '192.168.1.100',
                  prefixIcon: Icons.lan_outlined,
                  isDark: widget.isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ToolTextField(
                  controller: _prefixController,
                  label: 'Prefix',
                  hint: '24',
                  prefixIcon: Icons.tag,
                  isNumber: true,
                  isDark: widget.isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GradientButton(
            onTap: _calculate,
            label: 'محاسبه پارامترهای شبکه',
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildResultHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.accent.withOpacity(0.12),
            AppTheme.accentSecondary.withOpacity(0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.accent.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _result!.cidr,
                  style: GoogleFonts.orbitron(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'کلاس ${_result!.ipClass}  •  ${_result!.isPrivate ? 'Private' : 'Public'}',
                  style: GoogleFonts.orbitron(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                  textDirection: TextDirection.rtl,
                ),
              ],
            ),
          ),
          _PrivacyBadge(isPrivate: _result!.isPrivate),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.2);
  }


  Widget _buildResultGrid() {
    final items = [
      ResultItem('Network ID', _result!.networkAddress, Icons.hub_outlined, AppTheme.accent),
      ResultItem('Broadcast', _result!.broadcastAddress, Icons.broadcast_on_personal_outlined, Colors.redAccent),
      ResultItem('Subnet Mask', _result!.subnetMask, Icons.security_outlined, AppTheme.accentSecondary),
      ResultItem('Wildcard', _result!.wildcardMask, Icons.shuffle_outlined, AppTheme.warning),
      ResultItem('Total Hosts', _result!.totalHosts.toString(), Icons.devices_outlined, Colors.teal),
      ResultItem('Usable Hosts', _result!.usableHosts.toString(), Icons.computer_outlined, AppTheme.success),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.2,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) => _GridResultItem(
        item: items[i],
        isDark: widget.isDark,
        onTap: () => showCopySnackbar(context, items[i].label),
      )
          .animate()
          .fadeIn(delay: Duration(milliseconds: 60 * i), duration: 300.ms)
          .slideY(begin: 0.3),
    );
  }


  Widget _buildRangeCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.success.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.success.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            children: [
              const Icon(Icons.swap_horiz_rounded, color: AppTheme.success, size: 16),
              const SizedBox(width: 6),
              Text(
                'Usable IP Range',
                style: GoogleFonts.orbitron(
                  fontSize: 11,
                  color: AppTheme.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _result!.range,
            textAlign: TextAlign.center,
            style: GoogleFonts.orbitron(
              fontSize: 13,
              color: AppTheme.success,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms);
  }


  Widget _buildClassAnalysisCard() {
    final info = _result!.classInfo;
    final color = _classColor(info.className);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: widget.isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.06), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _BitPatternBadge(pattern: info.bitsPattern, color: color),
              Row(
                children: [
                  Text(
                    'تشخیص کلاس IP',
                    style: GoogleFonts.vazirmatn(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: widget.isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                    ),
                    textDirection: TextDirection.rtl,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.category_outlined, color: color, size: 16),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          _ClassNameBanner(name: info.className, color: color),
          const SizedBox(height: 14),
          _classInfoRow(Icons.swap_horiz_rounded, 'بازه آدرس', info.range, color),
          const SizedBox(height: 8),
          _classInfoRow(Icons.security_outlined, 'Mask پیش‌فرض', info.defaultMask, color),
          const SizedBox(height: 8),
          _classInfoRow(Icons.business_outlined, 'کاربرد', info.usage, color),
          const SizedBox(height: 12),
          _ScientificReasonBox(text: info.scientificReason, color: color, isDark: widget.isDark),
        ],
      ),
    ).animate().fadeIn(delay: 350.ms).slideY(begin: 0.15);
  }

  Widget _classInfoRow(IconData icon, String label, String value, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.left,
            style: GoogleFonts.orbitron(
              fontSize: 11,
              color: widget.isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Row(
          children: [
            Text(
              label,
              style: GoogleFonts.vazirmatn(
                fontSize: 11,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(width: 6),
            Icon(icon, color: color, size: 14),
          ],
        ),
      ],
    );
  }


  Widget _buildValidityCard() {
    final info = _result!.validityInfo;
    final (mainColor, mainIcon) = _categoryStyle(info.category);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: widget.isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: mainColor.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(color: mainColor.withOpacity(0.06), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ValidityBadge(isValid: info.isValid, color: mainColor),
              Row(
                children: [
                  Text(
                    'اعتبارسنجی آدرس',
                    style: GoogleFonts.vazirmatn(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: widget.isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                    ),
                    textDirection: TextDirection.rtl,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: mainColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(mainIcon, color: mainColor, size: 16),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          _ValidityDetailBox(
            status: info.status,
            reason: info.reason,
            rfc: info.rfc,
            color: mainColor,
            isDark: widget.isDark,
          ),
        ],
      ),
    ).animate().fadeIn(delay: 420.ms).slideY(begin: 0.15);
  }


  Widget _buildBinaryToggle() {
    return GestureDetector(
      onTap: () => setState(() => _showBinary = !_showBinary),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: widget.isDark ? AppTheme.cardDark : AppTheme.cardLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.accentSecondary.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Icon(
              _showBinary
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              color: AppTheme.accentSecondary,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'نمایش باینری',
              style: GoogleFonts.vazirmatn(
                fontSize: 13,
                color: AppTheme.accentSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.memory_outlined, color: AppTheme.accentSecondary, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildBinaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.accentSecondary.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.accentSecondary.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'باینری Subnet Mask',
            style: GoogleFonts.vazirmatn(fontSize: 11, color: AppTheme.textSecondary),
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 8),
          Text(
            _result!.binaryMask,
            style: GoogleFonts.orbitron(
              fontSize: 13,
              color: AppTheme.accentSecondary,
              letterSpacing: 2,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'IP باینری: ${NetworkCalculator.ipToBinary(_ipController.text)}',
            style: GoogleFonts.orbitron(
              fontSize: 11,
              color: AppTheme.accent.withOpacity(0.8),
              letterSpacing: 1,
              height: 1.6,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.1);
  }


  Color _classColor(String className) {
    const map = {
      'Class A': AppTheme.accent,
      'Class B': Color(0xFF3B82F6),
      'Class C': AppTheme.accentSecondary,
      'Class D  (Multicast)': AppTheme.warning,
      'Class E  (Reserved)': Colors.redAccent,
      'Loopback': Colors.teal,
    };
    return map[className] ?? AppTheme.accent;
  }

  (Color, IconData) _categoryStyle(String category) {
    return switch (category) {
      'private'       => (AppTheme.success, Icons.lock_outline_rounded),
      'public'        => (AppTheme.accent, Icons.public_rounded),
      'loopback'      => (Colors.teal, Icons.loop_rounded),
      'link-local'    => (AppTheme.warning, Icons.link_outlined),
      'multicast'     => (const Color(0xFF8B5CF6), Icons.cast_outlined),
      'documentation' => (const Color(0xFF06B6D4), Icons.menu_book_outlined),
      _               => (Colors.redAccent, Icons.block_rounded),
    };
  }
}


class _GridResultItem extends StatelessWidget {
  final ResultItem item;
  final bool isDark;
  final VoidCallback onTap;

  const _GridResultItem({required this.item, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: item.value));
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: item.color.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: item.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(item.icon, color: item.color, size: 14),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(item.label,
                      style: GoogleFonts.vazirmatn(fontSize: 9, color: AppTheme.textSecondary)),
                  const SizedBox(height: 2),
                  Text(
                    item.value,
                    style: GoogleFonts.orbitron(
                        fontSize: 11, fontWeight: FontWeight.w700, color: item.color),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.copy_outlined, size: 12, color: AppTheme.textSecondary.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }
}

class _PrivacyBadge extends StatelessWidget {
  final bool isPrivate;
  const _PrivacyBadge({required this.isPrivate});

  @override
  Widget build(BuildContext context) {
    final color = isPrivate ? AppTheme.success : AppTheme.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(isPrivate ? Icons.lock_outline : Icons.public, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            isPrivate ? 'Private' : 'Public',
            style: GoogleFonts.orbitron(fontSize: 11, color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _BitPatternBadge extends StatelessWidget {
  final String pattern;
  final Color color;
  const _BitPatternBadge({required this.pattern, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        pattern,
        style: GoogleFonts.orbitron(
            fontSize: 12, color: color, fontWeight: FontWeight.w800, letterSpacing: 2),
      ),
    );
  }
}

class _ClassNameBanner extends StatelessWidget {
  final String name;
  final Color color;
  const _ClassNameBanner({required this.name, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [color.withOpacity(0.15), color.withOpacity(0.05)]),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: Text(
          name,
          style: GoogleFonts.orbitron(
              fontSize: 20, fontWeight: FontWeight.w900, color: color, letterSpacing: 1),
        ),
      ),
    );
  }
}

class _ScientificReasonBox extends StatelessWidget {
  final String text;
  final Color color;
  final bool isDark;
  const _ScientificReasonBox({required this.text, required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('دلیل علمی',
                  style: GoogleFonts.vazirmatn(
                      fontSize: 11, fontWeight: FontWeight.w700, color: color),
                  textDirection: TextDirection.rtl),
              const SizedBox(width: 6),
              Icon(Icons.science_outlined, color: color, size: 14),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: GoogleFonts.vazirmatn(
              fontSize: 12,
              height: 1.8,
              color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _ValidityBadge extends StatelessWidget {
  final bool isValid;
  final Color color;
  const _ValidityBadge({required this.isValid, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isValid ? Icons.verified_rounded : Icons.cancel_rounded,
              color: color, size: 14),
          const SizedBox(width: 5),
          Text(isValid ? 'مجاز' : 'غیرمجاز',
              style: GoogleFonts.vazirmatn(
                  fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

class _ValidityDetailBox extends StatelessWidget {
  final String status;
  final String reason;
  final String rfc;
  final Color color;
  final bool isDark;

  const _ValidityDetailBox({
    required this.status,
    required this.reason,
    required this.rfc,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.12), color.withOpacity(0.04)],
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(status,
              textDirection: TextDirection.rtl,
              style: GoogleFonts.vazirmatn(
                  fontSize: 14, fontWeight: FontWeight.w700, color: color, height: 1.5)),
          const SizedBox(height: 10),
          Divider(color: color.withOpacity(0.15), height: 1),
          const SizedBox(height: 10),
          Text(reason,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: GoogleFonts.vazirmatn(
                fontSize: 12,
                height: 1.9,
                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
              )),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6)),
                child: Text(rfc,
                    style: GoogleFonts.orbitron(
                        fontSize: 10, color: color, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 6),
              Text('مرجع:',
                  style: GoogleFonts.vazirmatn(
                      fontSize: 11, color: AppTheme.textSecondary),
                  textDirection: TextDirection.rtl),
              const SizedBox(width: 4),
              Icon(Icons.description_outlined, size: 14, color: AppTheme.textSecondary),
            ],
          ),
        ],
      ),
    );
  }
}
