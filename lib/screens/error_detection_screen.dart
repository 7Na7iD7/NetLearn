import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_theme.dart';
import '../widgets/tools/tools_shared_widgets.dart';

class ErrorDetectionScreen extends StatefulWidget {
  const ErrorDetectionScreen({super.key});

  @override
  State<ErrorDetectionScreen> createState() => _ErrorDetectionScreenState();
}

class _ErrorDetectionScreenState extends State<ErrorDetectionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _methodTabController;

  final _dataController = TextEditingController(text: '101101');
  final _generatorController = TextEditingController(text: '1101');

  bool _hasResult = false;

  String _crcRemainder = '';
  String _crcCodeword = '';
  List<_CrcStep> _crcSteps = [];

  String _hammingCodeword = '';
  List<_HammingRow> _hammingRows = [];
  int _hammingTotalBits = 0;
  int _hammingRedundantCount = 0;
  List<_ParityGroup> _parityGroups = [];

  @override
  void initState() {
    super.initState();
    _methodTabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _methodTabController.dispose();
    _dataController.dispose();
    _generatorController.dispose();
    super.dispose();
  }

  void _calculateSteps() {
    final data = _dataController.text.trim();
    final generator = _generatorController.text.trim();

    if (data.isEmpty || !RegExp(r'^[01]+$').hasMatch(data)) {
      showErrorSnackbar(context, 'داده باید فقط شامل 0 و 1 باشد');
      return;
    }
    if (generator.isEmpty || !RegExp(r'^[01]+$').hasMatch(generator)) {
      showErrorSnackbar(context, 'مولد باید فقط شامل 0 و 1 باشد');
      return;
    }
    if (generator.length >= data.length + generator.length) {
      showErrorSnackbar(context, 'مولد نباید از داده بزرگتر باشد');
      return;
    }

    _computeCRC(data, generator);
    _computeHamming(data);

    setState(() => _hasResult = true);
    FocusScope.of(context).unfocus();
  }

  void _computeCRC(String data, String gen) {
    final padded = data + List.filled(gen.length - 1, '0').join();
    List<String> cur = padded.split('');
    _crcSteps = [];

    for (int i = 0; i <= cur.length - gen.length; i++) {
      if (cur[i] != '1') continue;

      final before = cur.join();
      List<String> next = List.from(cur);
      for (int j = 0; j < gen.length; j++) {
        next[i + j] = next[i + j] == gen[j] ? '0' : '1';
      }
      _crcSteps.add(_CrcStep(
        dividend: before,
        divisor: gen,
        offset: i,
        result: next.join(),
      ));
      cur = next;
    }

    _crcRemainder = cur.sublist(cur.length - (gen.length - 1)).join();
    _crcCodeword = data + _crcRemainder;
  }

  void _computeHamming(String data) {
    int r = 0;
    while ((1 << r) < data.length + r + 1) r++;

    final int total = data.length + r;
    _hammingTotalBits = total;
    _hammingRedundantCount = r;

    List<String> bits = List.filled(total + 1, '');
    int dataIdx = 0;
    for (int i = 1; i <= total; i++) {
      bool isPow2 = (i & (i - 1)) == 0;
      bits[i] = isPow2 ? 'r' : data[dataIdx++];
    }

    _parityGroups = [];
    for (int p = 0; p < r; p++) {
      int pos = 1 << p;
      List<int> covered = [];
      for (int j = 1; j <= total; j++) {
        if ((j & pos) != 0) covered.add(j);
      }
      int ones = 0;
      for (int j in covered) {
        if (bits[j] != 'r' && bits[j] == '1') ones++;
      }
      String parity = (ones % 2 == 0) ? '0' : '1';
      bits[pos] = parity;
      _parityGroups.add(_ParityGroup(
        parityPos: pos,
        covered: covered,
        parityValue: int.parse(parity),
      ));
    }

    _hammingRows = [];
    for (int i = 1; i <= total; i++) {
      bool isPow2 = (i & (i - 1)) == 0;
      _hammingRows.add(_HammingRow(
        position: i,
        bit: bits[i],
        isRedundant: isPow2,
      ));
    }

    _hammingCodeword = bits.sublist(1).reversed.join();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('کشف و تصحیح خطا',
            style: GoogleFonts.vazirmatn(fontWeight: FontWeight.w700, fontSize: 16)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: _buildInputCard(isDark),
          ),
          if (_hasResult) ...[
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              height: 46,
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withOpacity(0.05)
                    : Colors.black.withOpacity(0.04),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _methodTabController,
                indicator: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppTheme.accent, AppTheme.accentSecondary]),
                  borderRadius: BorderRadius.circular(12),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: isDark
                    ? AppTheme.textSecondary
                    : AppTheme.textSecondaryLight,
                labelStyle:
                GoogleFonts.vazirmatn(fontSize: 12, fontWeight: FontWeight.w700),
                unselectedLabelStyle:
                GoogleFonts.vazirmatn(fontSize: 12, fontWeight: FontWeight.w500),
                tabs: const [Tab(text: 'روش CRC'), Tab(text: 'کد هامینگ')],
              ),
            ).animate().fadeIn(duration: 400.ms),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _methodTabController,
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildCRCTab(isDark),
                  _buildHammingTab(isDark),
                ],
              ),
            ),
          ] else
            Expanded(
              child: Center(
                child: Text(
                  'برای مشاهده مراحل، داده را وارد و محاسبه کنید.',
                  style: GoogleFonts.vazirmatn(color: AppTheme.textSecondary),
                  textDirection: TextDirection.rtl,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInputCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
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
              const Icon(Icons.shield_outlined, color: AppTheme.accent, size: 18),
              const SizedBox(width: 6),
              Text('تولیدگر Codeword',
                  style: GoogleFonts.orbitron(
                      fontSize: 12,
                      color: AppTheme.accent,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 16),
          ToolTextField(
            controller: _dataController,
            label: 'داده (Data Bits)',
            hint: 'مثال: 101101',
            prefixIcon: Icons.data_array,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          ToolTextField(
            controller: _generatorController,
            label: 'مولد CRC (Generator)',
            hint: 'مثال: 1101',
            prefixIcon: Icons.functions,
            isDark: isDark,
          ),
          const SizedBox(height: 16),
          GradientButton(onTap: _calculateSteps, label: 'تحلیل کدگذاری'),
        ],
      ),
    );
  }

  Widget _buildCRCTab(bool isDark) {
    final data = _dataController.text.trim();
    final gen = _generatorController.text.trim();
    final padded = data + List.filled(gen.length - 1, '0').join();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _SectionCard(
          title: 'مرحله ۱ — افزودن صفر به داده',
          icon: Icons.add_circle_outline_rounded,
          color: AppTheme.accent,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'چون طول مولد ${gen.length} بیت است، تعداد ${gen.length - 1} صفر به انتهای داده اضافه می‌شود:',
                textDirection: TextDirection.rtl,
                style: GoogleFonts.vazirmatn(
                    fontSize: 12,
                    height: 1.7,
                    color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
              ),
              const SizedBox(height: 12),
              _BitRow(
                label: 'داده اصلی',
                bits: data,
                highlightColor: AppTheme.accent,
                isDark: isDark,
              ),
              const SizedBox(height: 8),
              _BitRow(
                label: 'صفرهای اضافه',
                bits: List.filled(gen.length - 1, '0').join(),
                highlightColor: AppTheme.warning,
                isDark: isDark,
                dimmed: false,
                highlightAll: true,
              ),
              const SizedBox(height: 8),
              Divider(color: AppTheme.accent.withOpacity(0.2)),
              const SizedBox(height: 8),
              _BitRow(
                label: 'داده شیفت‌یافته',
                bits: padded,
                highlightColor: AppTheme.accent,
                isDark: isDark,
                bold: true,
              ),
            ],
          ),
        ).animate().fadeIn(delay: 50.ms),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'مرحله ۲ — تقسیم Modulo-2 (XOR)',
          icon: Icons.calculate_outlined,
          color: AppTheme.accentSecondary,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'تقسیم XOR مرحله‌به‌مرحله (مثل کتاب):',
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 12,
                      height: 1.7,
                      color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
                ),
              ),
              const SizedBox(height: 14),
              _CrcDivisionTable(
                steps: _crcSteps,
                padded: padded,
                generator: gen,
                remainder: _crcRemainder,
                isDark: isDark,
              ),
            ],
          ),
        ).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'نتیجه نهایی',
          icon: Icons.check_circle_outline_rounded,
          color: AppTheme.success,
          isDark: isDark,
          child: Column(
            children: [
              _ResultRow(label: 'باقیمانده (CRC)', value: _crcRemainder,
                  color: AppTheme.accent, isDark: isDark),
              const SizedBox(height: 10),
              _ResultRow(label: 'Codeword ارسالی', value: _crcCodeword,
                  color: AppTheme.success, isDark: isDark, large: true),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.success.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.success.withOpacity(0.2)),
                ),
                child: Text(
                  'داده اصلی ($data) + باقیمانده ($_crcRemainder) = کدواژه ارسالی ($_crcCodeword)',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 12,
                      height: 1.7,
                      color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 150.ms),
      ],
    );
  }

  Widget _buildHammingTab(bool isDark) {
    final data = _dataController.text.trim();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _SectionCard(
          title: 'مرحله ۱ — تعداد بیت‌های افزونگی',
          icon: Icons.calculate_outlined,
          color: AppTheme.accentSecondary,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'برای m=${data.length} بیت داده، باید r بیت افزونگی پیدا کنیم که در آن:\n2^r ≥ m + r + 1',
                textDirection: TextDirection.rtl,
                style: GoogleFonts.vazirmatn(
                    fontSize: 12,
                    height: 1.7,
                    color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.accentSecondary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border:
                  Border.all(color: AppTheme.accentSecondary.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'r = $_hammingRedundantCount  →  total = $_hammingTotalBits بیت',
                      style: GoogleFonts.orbitron(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.accentSecondary),
                    ),
                    Text('نتیجه:',
                        style: GoogleFonts.vazirmatn(
                            fontSize: 12, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 50.ms),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'مرحله ۲ — موقعیت بیت‌ها',
          icon: Icons.grid_on_rounded,
          color: AppTheme.accent,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'بیت‌های r در موقعیت‌های توان ۲ (1, 2, 4, 8,...) قرار می‌گیرند. بقیه با داده پر می‌شوند:',
                textDirection: TextDirection.rtl,
                style: GoogleFonts.vazirmatn(
                    fontSize: 12,
                    height: 1.7,
                    color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
              ),
              const SizedBox(height: 14),
              _HammingPositionTable(rows: _hammingRows, isDark: isDark),
            ],
          ),
        ).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'مرحله ۳ — محاسبه بیت‌های Parity',
          icon: Icons.rule_rounded,
          color: AppTheme.warning,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'هر بیت r، مجموعه‌ای از موقعیت‌ها را پوشش می‌دهد. توازن زوج (Even Parity) اعمال می‌شود:',
                textDirection: TextDirection.rtl,
                style: GoogleFonts.vazirmatn(
                    fontSize: 12,
                    height: 1.7,
                    color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
              ),
              const SizedBox(height: 12),
              ..._parityGroups.map((g) => _ParityGroupCard(
                group: g,
                allRows: _hammingRows,
                isDark: isDark,
              )),
            ],
          ),
        ).animate().fadeIn(delay: 150.ms),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'نتیجه — Codeword هامینگ',
          icon: Icons.check_circle_outline_rounded,
          color: AppTheme.success,
          isDark: isDark,
          child: Column(
            children: [
              _HammingPositionTable(
                rows: _hammingRows,
                isDark: isDark,
                showFinal: true,
              ),
              const SizedBox(height: 14),
              _ResultRow(
                label: 'Codeword',
                value: _hammingCodeword,
                color: AppTheme.success,
                isDark: isDark,
                large: true,
              ),
            ],
          ),
        ).animate().fadeIn(delay: 200.ms),
      ],
    );
  }
}

class _CrcStep {
  final String dividend;
  final String divisor;
  final int offset;
  final String result;

  const _CrcStep({
    required this.dividend,
    required this.divisor,
    required this.offset,
    required this.result,
  });
}

class _HammingRow {
  final int position;
  final String bit;
  final bool isRedundant;

  const _HammingRow({
    required this.position,
    required this.bit,
    required this.isRedundant,
  });
}

class _ParityGroup {
  final int parityPos;
  final List<int> covered;
  final int parityValue;

  const _ParityGroup({
    required this.parityPos,
    required this.covered,
    required this.parityValue,
  });
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final bool isDark;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.isDark,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.05)
              : Colors.black.withOpacity(0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(title,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppTheme.textPrimary
                          : AppTheme.textPrimaryLight)),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
              color: (isDark ? Colors.white : Colors.black).withOpacity(0.06)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _BitRow extends StatelessWidget {
  final String label;
  final String bits;
  final Color highlightColor;
  final bool isDark;
  final bool dimmed;
  final bool highlightAll;
  final bool bold;

  const _BitRow({
    required this.label,
    required this.bits,
    required this.highlightColor,
    required this.isDark,
    this.dimmed = false,
    this.highlightAll = false,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Row(
              children: bits.split('').map((b) {
                final isOne = b == '1';
                return Container(
                  width: 28,
                  height: 28,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                    color: highlightAll
                        ? highlightColor.withOpacity(0.15)
                        : (isOne
                        ? highlightColor.withOpacity(0.18)
                        : Colors.transparent),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: highlightAll
                          ? highlightColor.withOpacity(0.4)
                          : (isDark
                          ? Colors.white.withOpacity(0.1)
                          : Colors.black.withOpacity(0.1)),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      b,
                      style: GoogleFonts.orbitron(
                        fontSize: 13,
                        fontWeight:
                        bold ? FontWeight.w800 : FontWeight.w600,
                        color: highlightAll
                            ? highlightColor
                            : (isOne
                            ? highlightColor
                            : (isDark
                            ? AppTheme.textSecondary
                            : AppTheme.textSecondaryLight)),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 80,
          child: Text(
            label,
            textAlign: TextAlign.right,
            style: GoogleFonts.vazirmatn(
              fontSize: 10,
              color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
            ),
          ),
        ),
      ],
    );
  }
}

class _CrcDivisionTable extends StatelessWidget {
  final List<_CrcStep> steps;
  final String padded;
  final String generator;
  final String remainder;
  final bool isDark;

  const _CrcDivisionTable({
    required this.steps,
    required this.padded,
    required this.generator,
    required this.remainder,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.03)
            : Colors.black.withOpacity(0.02),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.07)
              : Colors.black.withOpacity(0.07),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDivRow(padded, null, 0, isFirst: true),
          ...steps.asMap().entries.map((e) {
            final step = e.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(left: step.offset * 31.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('XOR',
                          style: GoogleFonts.orbitron(
                              fontSize: 9,
                              color: AppTheme.accentSecondary,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(width: 6),
                      ...generator.split('').map((b) => _buildBitCell(
                        b,
                        color: AppTheme.accentSecondary,
                        filled: true,
                      )),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Padding(
                  padding: EdgeInsets.only(left: step.offset * 31.0),
                  child: SizedBox(
                    width: generator.length * 31.0,
                    child: Divider(
                        color: AppTheme.accentSecondary.withOpacity(0.4),
                        height: 6,
                        thickness: 1.2),
                  ),
                ),
                const SizedBox(height: 2),
                _buildDivRow(step.result, step, step.offset),
              ],
            );
          }),
          const SizedBox(height: 6),
          Divider(color: AppTheme.accent.withOpacity(0.4), thickness: 1.5),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('باقیمانده:',
                  style: GoogleFonts.vazirmatn(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              ...remainder.split('').map((b) => _buildBitCell(
                b,
                color: AppTheme.accent,
                filled: b == '1',
              )),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDivRow(String bits, _CrcStep? step, int offset,
      {bool isFirst = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: bits.split('').asMap().entries.map((e) {
          final idx = e.key;
          final b = e.value;
          Color color = AppTheme.accent;
          bool highlight = false;
          if (step != null && idx >= offset && idx < offset + 4) {
            highlight = true;
          }
          if (b == '0' && !highlight) {
            color = isDark
                ? AppTheme.textSecondary.withOpacity(0.4)
                : AppTheme.textSecondaryLight.withOpacity(0.4);
          }
          return _buildBitCell(b, color: highlight ? AppTheme.accent : color,
              filled: highlight && b == '1');
        }).toList(),
      ),
    );
  }

  Widget _buildBitCell(String bit, {required Color color, bool filled = false}) {
    return Container(
      width: 28,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 1.5),
      decoration: BoxDecoration(
        color: filled ? color.withOpacity(0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: filled ? color.withOpacity(0.5) : color.withOpacity(0.15),
        ),
      ),
      child: Center(
        child: Text(
          bit,
          style: GoogleFonts.orbitron(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _HammingPositionTable extends StatelessWidget {
  final List<_HammingRow> rows;
  final bool isDark;
  final bool showFinal;

  const _HammingPositionTable({
    required this.rows,
    required this.isDark,
    this.showFinal = false,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      child: Row(
        children: rows.reversed.map((row) {
          final isR = row.isRedundant;
          final color = isR ? AppTheme.warning : AppTheme.accent;
          return Column(
            children: [
              Container(
                width: 36,
                height: 22,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                child: Center(
                  child: Text(
                    '${row.position}',
                    style: GoogleFonts.orbitron(
                        fontSize: 9,
                        color: isDark
                            ? AppTheme.textSecondary
                            : AppTheme.textSecondaryLight),
                  ),
                ),
              ),
              Container(
                width: 36,
                height: 36,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: isR
                      ? color.withOpacity(0.15)
                      : (isDark
                      ? Colors.white.withOpacity(0.04)
                      : Colors.black.withOpacity(0.04)),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isR
                        ? color.withOpacity(0.5)
                        : (isDark
                        ? Colors.white.withOpacity(0.1)
                        : Colors.black.withOpacity(0.1)),
                    width: isR ? 1.5 : 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    showFinal
                        ? (row.bit == 'r' ? '?' : row.bit)
                        : (isR
                        ? 'r${row.position}'
                        : row.bit),
                    style: GoogleFonts.orbitron(
                      fontSize: isR && !showFinal ? 8 : 13,
                      fontWeight: FontWeight.w700,
                      color: isR ? color : (isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight),
                    ),
                  ),
                ),
              ),
              if (isR)
                Container(
                  width: 36,
                  height: 16,
                  child: Center(
                    child: Text(
                      isR ? 'r' : '',
                      style: GoogleFonts.orbitron(
                          fontSize: 8, color: color.withOpacity(0.7)),
                    ),
                  ),
                )
              else
                const SizedBox(height: 16),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _ParityGroupCard extends StatelessWidget {
  final _ParityGroup group;
  final List<_HammingRow> allRows;
  final bool isDark;

  const _ParityGroupCard({
    required this.group,
    required this.allRows,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final coveredBits = allRows
        .where((r) => group.covered.contains(r.position) && r.bit != 'r')
        .map((r) => r.bit)
        .toList();
    final onesCount = coveredBits.where((b) => b == '1').length;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.03)
            : Colors.black.withOpacity(0.02),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.warning.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: group.parityValue == 1
                      ? AppTheme.accent.withOpacity(0.15)
                      : AppTheme.textSecondary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: group.parityValue == 1
                        ? AppTheme.accent.withOpacity(0.4)
                        : AppTheme.textSecondary.withOpacity(0.2),
                  ),
                ),
                child: Text(
                  'r${group.parityPos} = ${group.parityValue}',
                  style: GoogleFonts.orbitron(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: group.parityValue == 1
                        ? AppTheme.accent
                        : (isDark
                        ? AppTheme.textSecondary
                        : AppTheme.textSecondaryLight),
                  ),
                ),
              ),
              Text(
                'موقعیت ${group.parityPos} پوشش می‌دهد:',
                style: GoogleFonts.vazirmatn(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppTheme.textPrimary
                        : AppTheme.textPrimaryLight),
                textDirection: TextDirection.rtl,
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Row(
              children: group.covered.reversed.map((pos) {
                final row =
                allRows.firstWhere((r) => r.position == pos);
                final isR = row.isRedundant;
                return Container(
                  width: 34,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    children: [
                      Text('$pos',
                          style: GoogleFonts.orbitron(
                              fontSize: 8,
                              color: AppTheme.textSecondary)),
                      const SizedBox(height: 3),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isR
                              ? AppTheme.warning.withOpacity(0.1)
                              : (row.bit == '1'
                              ? AppTheme.accent.withOpacity(0.15)
                              : Colors.transparent),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: isR
                                ? AppTheme.warning.withOpacity(0.4)
                                : (row.bit == '1'
                                ? AppTheme.accent.withOpacity(0.4)
                                : (isDark
                                ? Colors.white.withOpacity(0.1)
                                : Colors.black.withOpacity(0.1))),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            isR ? 'r' : row.bit,
                            style: GoogleFonts.orbitron(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isR
                                  ? AppTheme.warning
                                  : (row.bit == '1'
                                  ? AppTheme.accent
                                  : (isDark
                                  ? AppTheme.textSecondary
                                  : AppTheme.textSecondaryLight)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'تعداد ۱‌ها: $onesCount  →  parity = ${group.parityValue}  (${onesCount % 2 == 0 ? "زوج ✓" : "فرد → ۱"})',
              style: GoogleFonts.orbitron(
                  fontSize: 10,
                  color: AppTheme.accentSecondary,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool isDark;
  final bool large;

  const _ResultRow({
    required this.label,
    required this.value,
    required this.color,
    required this.isDark,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Text(
                value,
                style: GoogleFonts.orbitron(
                  fontSize: large ? 18 : 15,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(label,
              style: GoogleFonts.vazirmatn(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppTheme.textSecondary
                      : AppTheme.textSecondaryLight)),
        ],
      ),
    );
  }
}