import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_theme.dart';
import '../widgets/tools/tools_shared_widgets.dart';

class NetworkMethodsScreen extends StatefulWidget {
  const NetworkMethodsScreen({super.key});

  @override
  State<NetworkMethodsScreen> createState() => _NetworkMethodsScreenState();
}

class _NetworkMethodsScreenState extends State<NetworkMethodsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _methodTabController;

  final _ipController = TextEditingController(text: '140.25.32.18');
  final _maskController = TextEditingController(text: '255.255.240.0');

  bool _hasResult = false;
  List<int> _ipOctets = [];
  List<int> _maskOctets = [];
  List<int> _netOctets = [];
  List<int> _broadcastOctets = [];
  List<int> _firstHost = [];
  List<int> _lastHost = [];

  int _interestingOctetIndex = -1;
  int _blockSize = 0;
  int _multiple = 0;
  int _prefix = 0;
  int _totalSubnets = 0;
  int _usableHosts = 0;

  @override
  void initState() {
    super.initState();
    _methodTabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _methodTabController.dispose();
    _ipController.dispose();
    _maskController.dispose();
    super.dispose();
  }

  void _calculateSteps() {
    try {
      final ipParts = _ipController.text.trim().split('.');
      final maskParts = _maskController.text.trim().split('.');
      if (ipParts.length != 4 || maskParts.length != 4) throw Exception();

      _ipOctets = ipParts.map(int.parse).toList();
      _maskOctets = maskParts.map(int.parse).toList();

      for (var o in _ipOctets) {
        if (o < 0 || o > 255) throw Exception();
      }
      for (var o in _maskOctets) {
        if (o < 0 || o > 255) throw Exception();
      }

      _netOctets = List.generate(4, (i) => _ipOctets[i] & _maskOctets[i]);
      _broadcastOctets =
          List.generate(4, (i) => _netOctets[i] | (~_maskOctets[i] & 0xFF));
      _firstHost = List.from(_netOctets)..[3] += 1;
      _lastHost = List.from(_broadcastOctets)..[3] -= 1;

      _prefix = _maskOctets.fold(0, (sum, o) => sum + _countBits(o));

      int hostBits = 32 - _prefix;
      _usableHosts = hostBits >= 2 ? (1 << hostBits) - 2 : 0;

      _interestingOctetIndex = -1;
      for (int i = 0; i < 4; i++) {
        if (_maskOctets[i] != 255 && _maskOctets[i] != 0) {
          _interestingOctetIndex = i;
          break;
        }
        if (_maskOctets[i] == 0 && _interestingOctetIndex == -1) {
          _interestingOctetIndex = i;
          break;
        }
      }

      if (_interestingOctetIndex != -1) {
        int maskVal = _maskOctets[_interestingOctetIndex];
        _blockSize = maskVal == 0 ? 256 : 256 - maskVal;
        int ipVal = _ipOctets[_interestingOctetIndex];
        _multiple = (ipVal ~/ _blockSize) * _blockSize;

        int subnetBits = 0;
        for (int i = 0; i < 4; i++) {
          if (_maskOctets[i] == 255) subnetBits += 8;
          else if (_maskOctets[i] != 0) subnetBits += _countBits(_maskOctets[i]);
        }
        int classDefault = _ipOctets[0] < 128
            ? 8
            : (_ipOctets[0] < 192 ? 16 : 24);
        int borrowedBits = _prefix - classDefault;
        _totalSubnets = borrowedBits > 0 ? (1 << borrowedBits) : 1;
      }

      setState(() => _hasResult = true);
      FocusScope.of(context).unfocus();
    } catch (_) {
      showErrorSnackbar(context, 'فرمت IP یا Mask نامعتبر است');
    }
  }

  int _countBits(int n) {
    int count = 0;
    while (n > 0) {
      count += n & 1;
      n >>= 1;
    }
    return count;
  }

  String _toBin(int val) => val.toRadixString(2).padLeft(8, '0');
  String _toDecString(List<int> octets) => octets.join('.');

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('تحلیل گام‌به‌گام آدرس شبکه',
            style:
            GoogleFonts.vazirmatn(fontWeight: FontWeight.w700, fontSize: 16)),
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
                labelStyle: GoogleFonts.vazirmatn(
                    fontSize: 12, fontWeight: FontWeight.w700),
                unselectedLabelStyle: GoogleFonts.vazirmatn(
                    fontSize: 12, fontWeight: FontWeight.w500),
                tabs: const [
                  Tab(text: 'روش ۱: AND منطقی'),
                  Tab(text: 'روش ۲: بلاک سایز'),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _methodTabController,
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildMethod1Tab(isDark),
                  _buildMethod2Tab(isDark),
                ],
              ),
            ),
          ] else
            Expanded(
              child: Center(
                child: Text(
                  'برای مشاهده مراحل حل، روی دکمه محاسبه کلیک کنید.',
                  style:
                  GoogleFonts.vazirmatn(color: AppTheme.textSecondary),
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
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            children: [
              const Icon(Icons.school_outlined, color: AppTheme.accent, size: 18),
              const SizedBox(width: 6),
              Text('تولیدگر مراحل حل',
                  style: GoogleFonts.orbitron(
                      fontSize: 12,
                      color: AppTheme.accent,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 16),
          ToolTextField(
            controller: _ipController,
            label: 'IP Address',
            hint: '140.25.32.18',
            prefixIcon: Icons.lan_outlined,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          ToolTextField(
            controller: _maskController,
            label: 'Subnet Mask',
            hint: '255.255.240.0',
            prefixIcon: Icons.security_outlined,
            isDark: isDark,
          ),
          const SizedBox(height: 16),
          GradientButton(onTap: _calculateSteps, label: 'حل مرحله‌به‌مرحله'),
        ],
      ),
    );
  }

  Widget _buildMethod1Tab(bool isDark) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _SectionCard(
          title: 'مرحله ۱ — تبدیل به باینری',
          icon: Icons.memory_rounded,
          color: AppTheme.accent,
          isDark: isDark,
          child: _BinaryAndTable(
            ipOctets: _ipOctets,
            maskOctets: _maskOctets,
            netOctets: _netOctets,
            toBin: _toBin,
            isDark: isDark,
          ),
        ).animate().fadeIn(delay: 50.ms),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'مرحله ۲ — عملگر AND روی هر اکتت',
          icon: Icons.calculate_rounded,
          color: AppTheme.accentSecondary,
          isDark: isDark,
          child: Column(
            children: List.generate(4, (i) {
              return _OctetAndRow(
                octetIndex: i,
                ipOctet: _ipOctets[i],
                maskOctet: _maskOctets[i],
                netOctet: _netOctets[i],
                toBin: _toBin,
                isDark: isDark,
              );
            }),
          ),
        ).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'نتیجه و اطلاعات شبکه',
          icon: Icons.check_circle_outline_rounded,
          color: AppTheme.success,
          isDark: isDark,
          child: _NetworkSummary(
            netOctets: _netOctets,
            broadcastOctets: _broadcastOctets,
            firstHost: _firstHost,
            lastHost: _lastHost,
            prefix: _prefix,
            usableHosts: _usableHosts,
            toDecString: _toDecString,
            isDark: isDark,
          ),
        ).animate().fadeIn(delay: 150.ms),
      ],
    );
  }

  Widget _buildMethod2Tab(bool isDark) {
    if (_interestingOctetIndex == -1) {
      return Center(
        child: Text(
          'این Subnet Mask معادل /32 است.',
          style: GoogleFonts.vazirmatn(color: AppTheme.textSecondary),
          textDirection: TextDirection.rtl,
        ),
      );
    }

    final intOctetNum = _interestingOctetIndex + 1;
    final maskVal = _maskOctets[_interestingOctetIndex];
    final ipVal = _ipOctets[_interestingOctetIndex];

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _SectionCard(
          title: 'مرحله ۱ — پیدا کردن اکتت جالب',
          icon: Icons.search_rounded,
          color: AppTheme.accent,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'اکتت جالب (Interesting Octet) اولین اکتتی است که نه 255 است و نه 0:',
                textDirection: TextDirection.rtl,
                style: GoogleFonts.vazirmatn(
                    fontSize: 12,
                    height: 1.7,
                    color: isDark
                        ? AppTheme.textSecondary
                        : AppTheme.textSecondaryLight),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: List.generate(4, (i) {
                  final isInteresting = i == _interestingOctetIndex;
                  return Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isInteresting
                          ? AppTheme.accent.withOpacity(0.15)
                          : (isDark
                          ? Colors.white.withOpacity(0.04)
                          : Colors.black.withOpacity(0.04)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isInteresting
                            ? AppTheme.accent.withOpacity(0.5)
                            : (isDark
                            ? Colors.white.withOpacity(0.08)
                            : Colors.black.withOpacity(0.08)),
                        width: isInteresting ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text('اکتت ${i + 1}',
                            style: GoogleFonts.vazirmatn(
                                fontSize: 9,
                                color: AppTheme.textSecondary)),
                        const SizedBox(height: 4),
                        Text('${_maskOctets[i]}',
                            style: GoogleFonts.orbitron(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: isInteresting
                                  ? AppTheme.accent
                                  : (isDark
                                  ? AppTheme.textSecondary
                                  : AppTheme.textSecondaryLight),
                            )),
                        if (isInteresting)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.accent.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text('جالب',
                                style: GoogleFonts.vazirmatn(
                                    fontSize: 8,
                                    color: AppTheme.accent,
                                    fontWeight: FontWeight.w700)),
                          ),
                      ],
                    ),
                  );
                }),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 50.ms),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'مرحله ۲ — محاسبه Block Size',
          icon: Icons.bolt_rounded,
          color: AppTheme.accentSecondary,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Block Size = 256 - مقدار اکتت جالب ماسک',
                textDirection: TextDirection.rtl,
                style: GoogleFonts.vazirmatn(
                    fontSize: 12,
                    height: 1.7,
                    color: isDark
                        ? AppTheme.textSecondary
                        : AppTheme.textSecondaryLight),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.accentSecondary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppTheme.accentSecondary.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '256 - $maskVal = $_blockSize',
                      style: GoogleFonts.orbitron(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.accentSecondary),
                    ),
                    Text('Block Size',
                        style: GoogleFonts.orbitron(
                            fontSize: 10, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'این یعنی هر سابنت $_blockSize آدرس دارد.',
                textDirection: TextDirection.rtl,
                style: GoogleFonts.vazirmatn(
                    fontSize: 12,
                    height: 1.6,
                    color: isDark
                        ? AppTheme.textSecondary
                        : AppTheme.textSecondaryLight),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'مرحله ۳ — یافتن مضرب مناسب',
          icon: Icons.functions_rounded,
          color: AppTheme.warning,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'مقدار اکتت $intOctetNum در IP برابر $ipVal است.\nبزرگ‌ترین مضرب از $_blockSize که ≤ $ipVal باشد پیدا می‌کنیم:',
                textDirection: TextDirection.rtl,
                style: GoogleFonts.vazirmatn(
                    fontSize: 12,
                    height: 1.7,
                    color: isDark
                        ? AppTheme.textSecondary
                        : AppTheme.textSecondaryLight),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(
                    (_multiple ~/ _blockSize) + 2 > 6
                        ? 6
                        : (_multiple ~/ _blockSize) + 2,
                        (i) {
                      final val = i * _blockSize;
                      final isTarget = val == _multiple;
                      final isOver = val > ipVal;
                      return Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isTarget
                              ? AppTheme.warning.withOpacity(0.15)
                              : (isOver
                              ? Colors.redAccent.withOpacity(0.08)
                              : (isDark
                              ? Colors.white.withOpacity(0.04)
                              : Colors.black.withOpacity(0.04))),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isTarget
                                ? AppTheme.warning.withOpacity(0.5)
                                : (isOver
                                ? Colors.redAccent.withOpacity(0.3)
                                : (isDark
                                ? Colors.white.withOpacity(0.08)
                                : Colors.black.withOpacity(0.08))),
                          ),
                        ),
                        child: Text(
                          '$val',
                          style: GoogleFonts.orbitron(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isTarget
                                ? AppTheme.warning
                                : (isOver
                                ? Colors.redAccent
                                : (isDark
                                ? AppTheme.textSecondary
                                : AppTheme.textSecondaryLight)),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border:
                  Border.all(color: AppTheme.warning.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('$_multiple',
                        style: GoogleFonts.orbitron(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.warning)),
                    Text('مضرب انتخاب‌شده',
                        style: GoogleFonts.vazirmatn(
                            fontSize: 12, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 150.ms),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'مرحله ۴ — ترکیب نهایی',
          icon: Icons.merge_type_rounded,
          color: AppTheme.success,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'اکتت‌های قبل از اکتت جالب ثابت می‌مانند، اکتت جالب = $_multiple، اکتت‌های بعد = 0:',
                textDirection: TextDirection.rtl,
                style: GoogleFonts.vazirmatn(
                    fontSize: 12,
                    height: 1.7,
                    color: isDark
                        ? AppTheme.textSecondary
                        : AppTheme.textSecondaryLight),
              ),
              const SizedBox(height: 14),
              _NetworkSummary(
                netOctets: _netOctets,
                broadcastOctets: _broadcastOctets,
                firstHost: _firstHost,
                lastHost: _lastHost,
                prefix: _prefix,
                usableHosts: _usableHosts,
                toDecString: _toDecString,
                isDark: isDark,
              ),
            ],
          ),
        ).animate().fadeIn(delay: 200.ms),
      ],
    );
  }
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

class _BinaryAndTable extends StatelessWidget {
  final List<int> ipOctets;
  final List<int> maskOctets;
  final List<int> netOctets;
  final String Function(int) toBin;
  final bool isDark;

  const _BinaryAndTable({
    required this.ipOctets,
    required this.maskOctets,
    required this.netOctets,
    required this.toBin,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('IP', ipOctets, AppTheme.accent),
      ('Mask', maskOctets, AppTheme.accentSecondary),
      ('Network', netOctets, AppTheme.success),
    ];

    return Container(
      padding: const EdgeInsets.all(12),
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
        children: [
          ...rows.asMap().entries.map((entry) {
            final label = entry.value.$1;
            final octets = entry.value.$2;
            final color = entry.value.$3;
            final isLast = entry.key == rows.length - 1;

            return Column(
              children: [
                if (isLast) ...[
                  Divider(
                      color: AppTheme.success.withOpacity(0.4),
                      thickness: 1.5,
                      height: 16),
                ],
                Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(label,
                          style: GoogleFonts.orbitron(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: color)),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: List.generate(4, (i) {
                            return Padding(
                              padding: EdgeInsets.only(right: i < 3 ? 8 : 0),
                              child: Row(
                                children: toBin(octets[i])
                                    .split('')
                                    .map((b) => Container(
                                  width: 16,
                                  height: 22,
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 1),
                                  decoration: BoxDecoration(
                                    color: (isLast && b == '1')
                                        ? color.withOpacity(0.15)
                                        : Colors.transparent,
                                    borderRadius:
                                    BorderRadius.circular(3),
                                  ),
                                  child: Center(
                                    child: Text(b,
                                        style: GoogleFonts.orbitron(
                                          fontSize: 11,
                                          fontWeight: isLast
                                              ? FontWeight.w800
                                              : FontWeight.w500,
                                          color: isLast
                                              ? color
                                              : (isDark
                                              ? AppTheme
                                              .textSecondary
                                              : AppTheme
                                              .textSecondaryLight),
                                        )),
                                  ),
                                ))
                                    .toList(),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
                if (!isLast) const SizedBox(height: 6),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _OctetAndRow extends StatelessWidget {
  final int octetIndex;
  final int ipOctet;
  final int maskOctet;
  final int netOctet;
  final String Function(int) toBin;
  final bool isDark;

  const _OctetAndRow({
    required this.octetIndex,
    required this.ipOctet,
    required this.maskOctet,
    required this.netOctet,
    required this.toBin,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.03)
            : Colors.black.withOpacity(0.02),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.07)
              : Colors.black.withOpacity(0.07),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('اکتت ${octetIndex + 1}',
                  style: GoogleFonts.orbitron(
                      fontSize: 9, color: AppTheme.textSecondary)),
              Row(
                children: [
                  _octetBits(ipOctet, AppTheme.accent),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text('AND',
                        style: GoogleFonts.orbitron(
                            fontSize: 8,
                            color: AppTheme.accentSecondary,
                            fontWeight: FontWeight.w700)),
                  ),
                  _octetBits(maskOctet, AppTheme.accentSecondary),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text('=',
                        style: GoogleFonts.orbitron(
                            fontSize: 10,
                            color: AppTheme.success,
                            fontWeight: FontWeight.w800)),
                  ),
                  _octetBits(netOctet, AppTheme.success, bold: true),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                '$ipOctet AND $maskOctet = $netOctet',
                style: GoogleFonts.orbitron(
                    fontSize: 11,
                    color: AppTheme.success,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _octetBits(int val, Color color, {bool bold = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: toBin(val).split('').map((b) {
        return Container(
          width: 14,
          height: 20,
          margin: const EdgeInsets.symmetric(horizontal: 0.5),
          decoration: BoxDecoration(
            color: (b == '1') ? color.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(3),
          ),
          child: Center(
            child: Text(b,
                style: GoogleFonts.orbitron(
                  fontSize: 10,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                  color: b == '1'
                      ? color
                      : (isDark
                      ? AppTheme.textSecondary.withOpacity(0.5)
                      : AppTheme.textSecondaryLight.withOpacity(0.5)),
                )),
          ),
        );
      }).toList(),
    );
  }
}

class _NetworkSummary extends StatelessWidget {
  final List<int> netOctets;
  final List<int> broadcastOctets;
  final List<int> firstHost;
  final List<int> lastHost;
  final int prefix;
  final int usableHosts;
  final String Function(List<int>) toDecString;
  final bool isDark;

  const _NetworkSummary({
    required this.netOctets,
    required this.broadcastOctets,
    required this.firstHost,
    required this.lastHost,
    required this.prefix,
    required this.usableHosts,
    required this.toDecString,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      ('آدرس شبکه', '${toDecString(netOctets)}/$prefix', AppTheme.accent),
      ('آدرس Broadcast', toDecString(broadcastOctets), AppTheme.warning),
      ('اولین هاست', toDecString(firstHost), AppTheme.success),
      ('آخرین هاست', toDecString(lastHost), AppTheme.success),
      ('هاست‌های قابل استفاده', '$usableHosts', AppTheme.accentSecondary),
    ];

    return Column(
      children: items.map((item) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: item.$3.withOpacity(0.06),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: item.$3.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(item.$2,
                  style: GoogleFonts.orbitron(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: item.$3)),
              Text(item.$1,
                  style: GoogleFonts.vazirmatn(
                      fontSize: 12,
                      color: isDark
                          ? AppTheme.textSecondary
                          : AppTheme.textSecondaryLight,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        );
      }).toList(),
    );
  }
}