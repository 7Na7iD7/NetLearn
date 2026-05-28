import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_theme.dart';
import '../widgets/tools/tools_shared_widgets.dart';

class ErrorCorrectionScreen extends StatefulWidget {
  const ErrorCorrectionScreen({super.key});

  @override
  State<ErrorCorrectionScreen> createState() => _ErrorCorrectionScreenState();
}

class _ErrorCorrectionScreenState extends State<ErrorCorrectionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // CRC
  final _crcCodewordController = TextEditingController(text: '101101010');
  final _crcGeneratorController = TextEditingController(text: '1101');

  bool _crcHasResult = false;
  List<_CrcStep> _crcSteps = [];
  String _crcFinalRemainder = '';
  bool _crcHasError = false;

  // Hamming
  final _hammingCodewordController = TextEditingController(text: '10011100101');

  bool _hammingHasResult = false;
  List<_HammingRow> _hammingRows = [];
  List<_ParityCheck> _parityChecks = [];
  int _hammingSyndrome = 0;
  bool _hammingHasError = false;
  List<_HammingRow> _hammingCorrectedRows = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _crcCodewordController.dispose();
    _crcGeneratorController.dispose();
    _hammingCodewordController.dispose();
    super.dispose();
  }


  void _checkCRC() {
    final codeword = _crcCodewordController.text.trim();
    final generator = _crcGeneratorController.text.trim();

    if (codeword.isEmpty || !RegExp(r'^[01]+$').hasMatch(codeword)) {
      showErrorSnackbar(context, 'Codeword باید فقط شامل 0 و 1 باشد');
      return;
    }
    if (generator.isEmpty || !RegExp(r'^[01]+$').hasMatch(generator)) {
      showErrorSnackbar(context, 'مولد باید فقط شامل 0 و 1 باشد');
      return;
    }
    if (generator.length > codeword.length) {
      showErrorSnackbar(context, 'مولد نباید از codeword بزرگتر باشد');
      return;
    }

    _computeCRCCheck(codeword, generator);
    setState(() => _crcHasResult = true);
    FocusScope.of(context).unfocus();
  }

  void _computeCRCCheck(String codeword, String gen) {
    List<String> cur = codeword.split('');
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

    _crcFinalRemainder = cur.sublist(cur.length - (gen.length - 1)).join();
    _crcHasError = _crcFinalRemainder.contains('1');
  }


  void _checkHamming() {
    final codeword = _hammingCodewordController.text.trim();

    if (codeword.isEmpty || !RegExp(r'^[01]+$').hasMatch(codeword)) {
      showErrorSnackbar(context, 'Codeword باید فقط شامل 0 و 1 باشد');
      return;
    }

    int r = 0;
    while ((1 << r) < codeword.length + 1) r++;
    if (codeword.length != (1 << r) - 1 && !_isValidHammingLength(codeword.length)) {
      showErrorSnackbar(context, 'طول codeword برای کد هامینگ معتبر نیست');
      return;
    }

    _computeHammingCheck(codeword);
    setState(() => _hammingHasResult = true);
    FocusScope.of(context).unfocus();
  }

  bool _isValidHammingLength(int len) {
    for (int r = 1; r <= 16; r++) {
      int total = 0;
      int rBits = r;
      int mBits = 0;
      while ((1 << rBits) < mBits + rBits + 1) mBits++;
      for (int m = 1; m <= 100; m++) {
        int rNeeded = 0;
        while ((1 << rNeeded) < m + rNeeded + 1) rNeeded++;
        total = m + rNeeded;
        if (total == len) return true;
        if (total > len) break;
      }
    }
    return true;
  }

  void _computeHammingCheck(String codeword) {
    final int total = codeword.length;
    List<String> bits = [''];
    for (int i = total; i >= 1; i--) {
      bits.add(codeword[total - i]);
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

    _parityChecks = [];
    _hammingSyndrome = 0;

    int p = 1;
    while (p <= total) {
      List<int> covered = [];
      for (int j = 1; j <= total; j++) {
        if ((j & p) != 0) covered.add(j);
      }
      int ones = 0;
      for (int pos in covered) {
        if (bits[pos] == '1') ones++;
      }
      int checkBit = ones % 2;
      _parityChecks.add(_ParityCheck(
        parityPos: p,
        covered: covered,
        checkBit: checkBit,
        expected: 0,
      ));
      if (checkBit != 0) _hammingSyndrome += p;
      p <<= 1;
    }

    _hammingHasError = _hammingSyndrome != 0;

    _hammingCorrectedRows = List.from(_hammingRows);
    if (_hammingHasError && _hammingSyndrome <= total) {
      _hammingCorrectedRows = _hammingRows.map((r) {
        if (r.position == _hammingSyndrome) {
          return _HammingRow(
            position: r.position,
            bit: r.bit == '0' ? '1' : '0',
            isRedundant: r.isRedundant,
          );
        }
        return r;
      }).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'تشخیص و تصحیح خطا — گیرنده',
          style: GoogleFonts.vazirmatn(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withOpacity(0.05)
                    : Colors.black.withOpacity(0.04),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppTheme.accent, AppTheme.accentSecondary]),
                  borderRadius: BorderRadius.circular(12),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor:
                    isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                labelStyle: GoogleFonts.vazirmatn(
                    fontSize: 12, fontWeight: FontWeight.w700),
                unselectedLabelStyle: GoogleFonts.vazirmatn(
                    fontSize: 12, fontWeight: FontWeight.w500),
                tabs: const [Tab(text: 'بررسی CRC'), Tab(text: 'بررسی هامینگ')],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              physics: const BouncingScrollPhysics(),
              children: [
                _buildCRCTab(isDark),
                _buildHammingTab(isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildCRCTab(bool isDark) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _buildCRCInputCard(isDark),
        if (_crcHasResult) ...[
          const SizedBox(height: 16),
          _buildCRCVerdict(isDark),
          const SizedBox(height: 14),
          _buildCRCStepsCard(isDark),
          const SizedBox(height: 14),
          _buildCRCRemainderCard(isDark),
        ],
      ],
    );
  }

  Widget _buildCRCInputCard(bool isDark) {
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
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'بررسی Codeword دریافتی — CRC',
                style: GoogleFonts.vazirmatn(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.move_to_inbox_outlined,
                    color: AppTheme.accent, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ToolTextField(
            controller: _crcCodewordController,
            label: 'Codeword دریافتی',
            hint: 'مثال: 101101010',
            prefixIcon: Icons.input_rounded,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          ToolTextField(
            controller: _crcGeneratorController,
            label: 'مولد CRC (Generator)',
            hint: 'مثال: 1101',
            prefixIcon: Icons.functions,
            isDark: isDark,
          ),
          const SizedBox(height: 16),
          GradientButton(onTap: _checkCRC, label: 'بررسی خطا'),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildCRCVerdict(bool isDark) {
    final color = _crcHasError ? AppTheme.error : AppTheme.success;
    final icon = _crcHasError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded;
    final title = _crcHasError ? 'خطا شناسایی شد!' : 'داده سالم است';
    final desc = _crcHasError
        ? 'باقیمانده تقسیم صفر نیست → codeword دریافتی دچار خطا شده است.'
        : 'باقیمانده تقسیم صفر است → codeword بدون خطا دریافت شده است.';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  title,
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: color),
                ),
                const SizedBox(height: 6),
                Text(
                  desc,
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 12,
                      height: 1.6,
                      color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 30),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 50.ms).scale(begin: const Offset(0.95, 0.95));
  }

  Widget _buildCRCStepsCard(bool isDark) {
    return _SectionCard(
      title: 'تقسیم Codeword بر مولد (XOR)',
      icon: Icons.calculate_outlined,
      color: AppTheme.accentSecondary,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'codeword دریافتی مستقیماً بر چندجمله‌ای مولد تقسیم می‌شود. اگر باقیمانده صفر باشد → بدون خطا:',
            textDirection: TextDirection.rtl,
            style: GoogleFonts.vazirmatn(
                fontSize: 12,
                height: 1.7,
                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
          ),
          const SizedBox(height: 14),
          _CrcDivisionWidget(
            steps: _crcSteps,
            padded: _crcCodewordController.text.trim(),
            generator: _crcGeneratorController.text.trim(),
            remainder: _crcFinalRemainder,
            isDark: isDark,
          ),
        ],
      ),
    ).animate().fadeIn(delay: 100.ms);
  }

  Widget _buildCRCRemainderCard(bool isDark) {
    final color = _crcHasError ? AppTheme.error : AppTheme.success;
    return _SectionCard(
      title: 'نتیجه باقیمانده',
      icon: Icons.summarize_outlined,
      color: color,
      isDark: isDark,
      child: Column(
        children: [
          _ResultRow(
            label: 'باقیمانده',
            value: _crcFinalRemainder,
            color: color,
            isDark: isDark,
            large: true,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withOpacity(0.2)),
            ),
            child: Text(
              _crcHasError
                  ? 'باقیمانده ≠ 0  →  خطا در انتقال رخ داده. درخواست ارسال مجدد لازم است.'
                  : 'باقیمانده = 0  →  داده سالم دریافت شده و قابل استفاده است.',
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: GoogleFonts.vazirmatn(
                  fontSize: 12, height: 1.7,
                  color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 150.ms);
  }


  Widget _buildHammingTab(bool isDark) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _buildHammingInputCard(isDark),
        if (_hammingHasResult) ...[
          const SizedBox(height: 16),
          _buildHammingVerdict(isDark),
          const SizedBox(height: 14),
          _buildHammingReceivedCard(isDark),
          const SizedBox(height: 14),
          _buildParityChecksCard(isDark),
          const SizedBox(height: 14),
          _buildSyndromeCard(isDark),
          if (_hammingHasError) ...[
            const SizedBox(height: 14),
            _buildCorrectedCard(isDark),
          ],
        ],
      ],
    );
  }

  Widget _buildHammingInputCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accentSecondary.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.accentSecondary.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'بررسی Codeword دریافتی — هامینگ',
                style: GoogleFonts.vazirmatn(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppTheme.accentSecondary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.move_to_inbox_outlined,
                    color: AppTheme.accentSecondary, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ToolTextField(
            controller: _hammingCodewordController,
            label: 'Codeword دریافتی (از چپ به راست = موقعیت بالا به پایین)',
            hint: 'مثال: 10011100101',
            prefixIcon: Icons.input_rounded,
            isDark: isDark,
          ),
          const SizedBox(height: 16),
          GradientButton(onTap: _checkHamming, label: 'بررسی و تصحیح خطا'),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildHammingVerdict(bool isDark) {
    final color = _hammingHasError ? AppTheme.error : AppTheme.success;
    final icon = _hammingHasError
        ? Icons.build_circle_outlined
        : Icons.check_circle_outline_rounded;
    final title = _hammingHasError
        ? 'خطا در موقعیت $_hammingSyndrome شناسایی شد!'
        : 'داده سالم است';
    final desc = _hammingHasError
        ? 'syndrome = $_hammingSyndrome → بیت موقعیت $_hammingSyndrome معکوس و تصحیح می‌شود.'
        : 'syndrome = 0 → تمام بیت‌های parity درست‌اند. codeword بدون خطا است.';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(title,
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.vazirmatn(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: color)),
                const SizedBox(height: 6),
                Text(desc,
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.vazirmatn(
                        fontSize: 12,
                        height: 1.6,
                        color: isDark
                            ? AppTheme.textSecondary
                            : AppTheme.textSecondaryLight)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 30),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 50.ms).scale(begin: const Offset(0.95, 0.95));
  }

  Widget _buildHammingReceivedCard(bool isDark) {
    return _SectionCard(
      title: 'مرحله ۱ — Codeword دریافتی',
      icon: Icons.grid_on_rounded,
      color: AppTheme.accent,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'موقعیت بیت‌ها در codeword دریافتی (بیت‌های r = افزونگی، d = داده):',
            textDirection: TextDirection.rtl,
            style: GoogleFonts.vazirmatn(
                fontSize: 12,
                height: 1.7,
                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
          ),
          const SizedBox(height: 14),
          _HammingBitTable(rows: _hammingRows, isDark: isDark),
        ],
      ),
    ).animate().fadeIn(delay: 100.ms);
  }

  Widget _buildParityChecksCard(bool isDark) {
    return _SectionCard(
      title: 'مرحله ۲ — محاسبه مجدد بیت‌های Parity',
      icon: Icons.rule_rounded,
      color: AppTheme.warning,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'هر بیت r دوباره محاسبه می‌شود. اگر نتیجه با bitmask آن صفر نشود، خطا در syndrome ثبت می‌شود:',
            textDirection: TextDirection.rtl,
            style: GoogleFonts.vazirmatn(
                fontSize: 12,
                height: 1.7,
                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
          ),
          const SizedBox(height: 12),
          ..._parityChecks.map((pc) => _ParityCheckCard(
                check: pc,
                allRows: _hammingRows,
                isDark: isDark,
              )),
        ],
      ),
    ).animate().fadeIn(delay: 150.ms);
  }

  Widget _buildSyndromeCard(bool isDark) {
    final color = _hammingHasError ? AppTheme.error : AppTheme.success;
    final syndromeStr = _parityChecks
        .map((pc) => pc.checkBit.toString())
        .toList()
        .reversed
        .join();

    return _SectionCard(
      title: 'مرحله ۳ — محاسبه Syndrome',
      icon: Icons.biotech_outlined,
      color: color,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'syndrome از کنار هم قرار دادن نتیجه هر بیت r (از بالاترین به پایین‌ترین) بدست می‌آید:',
            textDirection: TextDirection.rtl,
            style: GoogleFonts.vazirmatn(
                fontSize: 12,
                height: 1.7,
                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Row(
              children: _parityChecks.reversed.map((pc) {
                final isError = pc.checkBit != 0;
                return Column(
                  children: [
                    Text(
                      'r${pc.parityPos}',
                      style: GoogleFonts.orbitron(
                          fontSize: 9,
                          color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 40,
                      height: 40,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: isError
                            ? AppTheme.error.withOpacity(0.15)
                            : AppTheme.success.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isError
                              ? AppTheme.error.withOpacity(0.5)
                              : AppTheme.success.withOpacity(0.4),
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '${pc.checkBit}',
                          style: GoogleFonts.orbitron(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: isError ? AppTheme.error : AppTheme.success,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          _ResultRow(
            label: 'Syndrome (باینری)',
            value: syndromeStr,
            color: color,
            isDark: isDark,
          ),
          const SizedBox(height: 10),
          _ResultRow(
            label: 'موقعیت خطا (دسیمال)',
            value: _hammingHasError ? '$_hammingSyndrome' : '0 (بدون خطا)',
            color: color,
            isDark: isDark,
            large: true,
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms);
  }

  Widget _buildCorrectedCard(bool isDark) {
    final correctedCodeword =
        _hammingCorrectedRows.reversed.map((r) => r.bit).join();

    return _SectionCard(
      title: 'مرحله ۴ — تصحیح خطا',
      icon: Icons.auto_fix_high_rounded,
      color: AppTheme.success,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'بیت موقعیت $_hammingSyndrome معکوس می‌شود (0→1 یا 1→0) تا خطا تصحیح گردد:',
            textDirection: TextDirection.rtl,
            style: GoogleFonts.vazirmatn(
                fontSize: 12,
                height: 1.7,
                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
          ),
          const SizedBox(height: 14),
          _HammingBitTable(
            rows: _hammingCorrectedRows,
            isDark: isDark,
            highlightPos: _hammingSyndrome,
          ),
          const SizedBox(height: 14),
          _ResultRow(
            label: 'Codeword تصحیح‌شده',
            value: correctedCodeword,
            color: AppTheme.success,
            isDark: isDark,
            large: true,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.success.withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.success.withOpacity(0.2)),
            ),
            child: Text(
              'بیت موقعیت $_hammingSyndrome از "${_hammingRows.firstWhere((r) => r.position == _hammingSyndrome).bit}" به "${_hammingCorrectedRows.firstWhere((r) => r.position == _hammingSyndrome).bit}" تغییر یافت.',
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
    ).animate().fadeIn(delay: 250.ms);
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

class _ParityCheck {
  final int parityPos;
  final List<int> covered;
  final int checkBit;
  final int expected;
  const _ParityCheck({
    required this.parityPos,
    required this.covered,
    required this.checkBit,
    required this.expected,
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
              color:
                  (isDark ? Colors.white : Colors.black).withOpacity(0.06)),
          const SizedBox(height: 14),
          child,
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

class _CrcDivisionWidget extends StatelessWidget {
  final List<_CrcStep> steps;
  final String padded;
  final String generator;
  final String remainder;
  final bool isDark;

  const _CrcDivisionWidget({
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
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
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
                      color: remainder.contains('1')
                          ? AppTheme.error
                          : AppTheme.success,
                      filled: b == '1',
                    )),
              ],
            ),
          ],
        ),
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
          return _buildBitCell(b,
              color: highlight ? AppTheme.accent : color,
              filled: highlight && b == '1');
        }).toList(),
      ),
    );
  }

  Widget _buildBitCell(String bit,
      {required Color color, bool filled = false}) {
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

class _HammingBitTable extends StatelessWidget {
  final List<_HammingRow> rows;
  final bool isDark;
  final int? highlightPos;

  const _HammingBitTable({
    required this.rows,
    required this.isDark,
    this.highlightPos,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      child: Row(
        children: rows.reversed.map((row) {
          final isR = row.isRedundant;
          final isError = highlightPos != null && row.position == highlightPos;
          final color = isError
              ? AppTheme.error
              : (isR ? AppTheme.warning : AppTheme.accent);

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
                        color: isError
                            ? AppTheme.error
                            : (isDark
                                ? AppTheme.textSecondary
                                : AppTheme.textSecondaryLight)),
                  ),
                ),
              ),
              Container(
                width: 36,
                height: 36,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: isError
                      ? AppTheme.error.withOpacity(0.2)
                      : (isR
                          ? AppTheme.warning.withOpacity(0.12)
                          : (isDark
                              ? Colors.white.withOpacity(0.04)
                              : Colors.black.withOpacity(0.04))),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isError
                        ? AppTheme.error.withOpacity(0.7)
                        : (isR
                            ? AppTheme.warning.withOpacity(0.5)
                            : (isDark
                                ? Colors.white.withOpacity(0.1)
                                : Colors.black.withOpacity(0.1))),
                    width: isError ? 2 : 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    row.bit,
                    style: GoogleFonts.orbitron(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isR ? 'r' : 'd',
                style: GoogleFonts.orbitron(
                    fontSize: 8,
                    color: isR ? AppTheme.warning : AppTheme.textSecondary),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _ParityCheckCard extends StatelessWidget {
  final _ParityCheck check;
  final List<_HammingRow> allRows;
  final bool isDark;

  const _ParityCheckCard({
    required this.check,
    required this.allRows,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final isError = check.checkBit != 0;
    final color = isError ? AppTheme.error : AppTheme.success;
    final ones = check.covered
        .where((pos) {
          final r = allRows.firstWhere((row) => row.position == pos);
          return r.bit == '1';
        })
        .length;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.03)
            : Colors.black.withOpacity(0.02),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25)),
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
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withOpacity(0.4)),
                ),
                child: Text(
                  isError ? 'خطا ✗' : 'سالم ✓',
                  style: GoogleFonts.vazirmatn(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
              Text(
                'r${check.parityPos} — موقعیت‌های پوشش‌داده‌شده:',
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
              children: check.covered.reversed.map((pos) {
                final row = allRows.firstWhere((r) => r.position == pos);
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
                            row.bit,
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
              'تعداد ۱‌ها: $ones  →  نتیجه = ${check.checkBit}  (${ones % 2 == 0 ? "زوج → سالم ✓" : "فرد → خطا ✗"})',
              style: GoogleFonts.orbitron(
                  fontSize: 10,
                  color: color,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
