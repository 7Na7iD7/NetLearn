import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdfx/pdfx.dart';
import '../utils/app_theme.dart';

class BookScreen extends StatefulWidget {
  const BookScreen({super.key});

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen> with TickerProviderStateMixin {
  PdfController? _pdfController;
  int _currentPage = 1;
  int _totalPages = 0;
  bool _isLoading = true;
  bool _isUIVisible = true;
  bool _showPageJumper = false;
  Timer? _hideUITimer;
  final TextEditingController _jumpController = TextEditingController();
  final FocusNode _jumpFocusNode = FocusNode();

  late AnimationController _pageAnimController;
  late AnimationController _uiAnimController;
  late Animation<double> _uiFadeAnim;

  static const String _assetPath = 'assets/book/network_book.pdf';

  @override
  void initState() {
    super.initState();

    _pageAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _uiAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: 1.0,
    );

    _uiFadeAnim = CurvedAnimation(
      parent: _uiAnimController,
      curve: Curves.easeInOut,
    );

    _loadPdf();
    _startHideUITimer();
  }

  Future<void> _loadPdf() async {
    try {
      final document = PdfDocument.openAsset(_assetPath);
      _pdfController = PdfController(document: document);
      final doc = await document;
      if (mounted) {
        setState(() {
          _totalPages = doc.pagesCount;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _startHideUITimer() {
    _hideUITimer?.cancel();
    _hideUITimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isUIVisible && !_showPageJumper) {
        _uiAnimController.reverse();
        setState(() => _isUIVisible = false);
      }
    });
  }

  void _toggleUI() {
    setState(() => _isUIVisible = !_isUIVisible);
    if (_isUIVisible) {
      _uiAnimController.forward();
      _startHideUITimer();
    } else {
      _uiAnimController.reverse();
      _hideUITimer?.cancel();
    }
  }

  void _revealUI() {
    if (!_isUIVisible) {
      setState(() => _isUIVisible = true);
      _uiAnimController.forward();
    }
    _startHideUITimer();
  }

  void _goToPage(int page) {
    if (_pdfController == null) return;
    final target = page.clamp(1, _totalPages);
    _pdfController!.animateToPage(
      target,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOutCubic,
    );
    _playPageTurnSound();
  }

  void _playPageTurnSound() {
    HapticFeedback.lightImpact();
  }

  void _openPageJumper() {
    setState(() => _showPageJumper = true);
    _hideUITimer?.cancel();
    _jumpController.text = '$_currentPage';
    _jumpController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _jumpController.text.length,
    );
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _jumpFocusNode.requestFocus();
    });
  }

  void _closePageJumper() {
    setState(() => _showPageJumper = false);
    _jumpFocusNode.unfocus();
    _startHideUITimer();
  }

  void _jumpToPage() {
    final page = int.tryParse(_jumpController.text);
    if (page != null) _goToPage(page);
    _closePageJumper();
  }

  @override
  void dispose() {
    _hideUITimer?.cancel();
    _pageAnimController.dispose();
    _uiAnimController.dispose();
    _jumpController.dispose();
    _jumpFocusNode.dispose();
    _pdfController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
      isDark ? const Color(0xFF0D0F14) : const Color(0xFFF0EDE8),
      body: Stack(
        children: [
          _buildBackground(isDark),
          _buildPdfViewer(isDark),
          if (_isUIVisible || _showPageJumper) ...[
            _buildTopBar(isDark),
            _buildBottomBar(isDark),
          ],
          if (_showPageJumper) _buildPageJumper(isDark),
        ],
      ),
    );
  }

  Widget _buildBackground(bool isDark) {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.3),
            radius: 1.2,
            colors: isDark
                ? [AppTheme.accent.withOpacity(0.04), const Color(0xFF0D0F14)]
                : [
              AppTheme.accentSecondary.withOpacity(0.06),
              const Color(0xFFF0EDE8)
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPdfViewer(bool isDark) {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 48,
              height: 48,
              child: CircularProgressIndicator(
                color: AppTheme.accent,
                strokeWidth: 2,
                backgroundColor: AppTheme.accent.withOpacity(0.1),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'در حال بارگذاری کتاب...',
              style: GoogleFonts.vazirmatn(
                color: isDark
                    ? AppTheme.textSecondary
                    : AppTheme.textSecondaryLight,
                fontSize: 14,
              ),
              textDirection: TextDirection.rtl,
            ),
          ],
        ),
      );
    }

    if (_pdfController == null) {
      return Center(child: _buildNoPdfState(isDark));
    }

    return GestureDetector(
      onTap: _toggleUI,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: _buildPageWithShadow(isDark),
      ),
    );
  }

  Widget _buildPageWithShadow(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.6 : 0.18),
            blurRadius: 32,
            offset: const Offset(0, 12),
            spreadRadius: -4,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: PdfView(
          controller: _pdfController!,
          onPageChanged: (page) {
            if (page != _currentPage) {
              _playPageTurnSound();
              setState(() => _currentPage = page);
              _revealUI();
            }
          },
          physics: const BouncingScrollPhysics(),
          pageSnapping: true,
          scrollDirection: Axis.horizontal,
          builders: PdfViewBuilders<DefaultBuilderOptions>(
            options: const DefaultBuilderOptions(),
            documentLoaderBuilder: (_) => const SizedBox(),
            pageLoaderBuilder: (_) => Container(
              color: Colors.white,
              child: Center(
                child: CircularProgressIndicator(
                  color: AppTheme.accent,
                  strokeWidth: 1.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoPdfState(bool isDark) {
    return Container(
      margin: const EdgeInsets.all(32),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.accent.withOpacity(0.15)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.accent, AppTheme.accentSecondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.menu_book_rounded,
                color: Colors.white, size: 36),
          ),
          const SizedBox(height: 24),
          Text(
            'فایل کتاب یافت نشد',
            style: GoogleFonts.vazirmatn(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color:
              isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
            ),
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 10),
          Text(
            'فایل PDF کتاب را در مسیر زیر قرار دهید:\nassets/book/network_book.pdf',
            textAlign: TextAlign.center,
            style: GoogleFonts.orbitron(
              fontSize: 11,
              color: isDark
                  ? AppTheme.textSecondary
                  : AppTheme.textSecondaryLight,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.accent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border:
              Border.all(color: AppTheme.accent.withOpacity(0.2)),
            ),
            child: Text(
              'pubspec.yaml را هم به‌روز کنید',
              style: GoogleFonts.vazirmatn(
                  fontSize: 12, color: AppTheme.accent),
              textDirection: TextDirection.rtl,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(bool isDark) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: FadeTransition(
        opacity: _uiFadeAnim,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                (isDark ? Colors.black : Colors.white).withOpacity(0.9),
                (isDark ? Colors.black : Colors.white).withOpacity(0),
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _buildTopBarButton(
                    icon: Icons.keyboard_arrow_down_rounded,
                    onTap: () {},
                    isDark: isDark,
                  ),
                  const Spacer(),
                  Column(
                    children: [
                      Text(
                        'کتاب شبکه‌های کامپیوتری',
                        style: GoogleFonts.vazirmatn(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppTheme.textPrimary
                              : AppTheme.textPrimaryLight,
                        ),
                        textDirection: TextDirection.rtl,
                      ),
                      if (_totalPages > 0)
                        Text(
                          'صفحه $_currentPage از $_totalPages',
                          style: GoogleFonts.orbitron(
                            fontSize: 10,
                            color: isDark
                                ? AppTheme.textSecondary
                                : AppTheme.textSecondaryLight,
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  _buildTopBarButton(
                    icon: Icons.more_horiz_rounded,
                    onTap: () {},
                    isDark: isDark,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBarButton({
    required IconData icon,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withOpacity(0.08)
              : Colors.black.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          size: 20,
          color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
        ),
      ),
    );
  }

  Widget _buildBottomBar(bool isDark) {
    final progress =
    _totalPages > 1 ? (_currentPage - 1) / (_totalPages - 1) : 0.0;

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: FadeTransition(
        opacity: _uiFadeAnim,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                (isDark ? Colors.black : Colors.white).withOpacity(0.95),
                (isDark ? Colors.black : Colors.white).withOpacity(0),
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildProgressBar(progress, isDark),
                  const SizedBox(height: 16),
                  _buildNavigationButtons(isDark),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBar(double progress, bool isDark) {
    return Row(
      children: [
        GestureDetector(
          onTap: _openPageJumper,
          child: Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
              border:
              Border.all(color: AppTheme.accent.withOpacity(0.2)),
            ),
            child: Text(
              'ص $_currentPage',
              style: GoogleFonts.orbitron(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.accent,
              ),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final dotLeft =
                (progress * constraints.maxWidth).clamp(0.0, constraints.maxWidth);
                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withOpacity(0.08)
                            : Colors.black.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: progress.clamp(0.0, 1.0),
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppTheme.accent,
                              AppTheme.accentSecondary
                            ],
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Positioned(
                      left: dotLeft - 6,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppTheme.accent,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.accent.withOpacity(0.5),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        Text(
          '$_totalPages',
          style: GoogleFonts.orbitron(
            fontSize: 11,
            color: isDark
                ? AppTheme.textSecondary
                : AppTheme.textSecondaryLight,
          ),
        ),
      ],
    );
  }

  Widget _buildNavigationButtons(bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _NavButton(
          icon: Icons.keyboard_double_arrow_right_rounded,
          onTap: () => _goToPage(1),
          isDark: isDark,
          tooltip: 'صفحه اول',
        ),
        const SizedBox(width: 10),
        _NavButton(
          icon: Icons.chevron_right_rounded,
          onTap: () => _goToPage(_currentPage - 1),
          isDark: isDark,
          tooltip: 'قبلی',
          isPrimary: false,
        ),
        const SizedBox(width: 16),
        GestureDetector(
          onTap: _openPageJumper,
          child: Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.accent, AppTheme.accentSecondary],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.accent.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              'برو به صفحه',
              style: GoogleFonts.vazirmatn(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              textDirection: TextDirection.rtl,
            ),
          ),
        ),
        const SizedBox(width: 16),
        _NavButton(
          icon: Icons.chevron_left_rounded,
          onTap: () => _goToPage(_currentPage + 1),
          isDark: isDark,
          tooltip: 'بعدی',
          isPrimary: false,
        ),
        const SizedBox(width: 10),
        _NavButton(
          icon: Icons.keyboard_double_arrow_left_rounded,
          onTap: () => _goToPage(_totalPages),
          isDark: isDark,
          tooltip: 'صفحه آخر',
        ),
      ],
    );
  }

  Widget _buildPageJumper(bool isDark) {
    return GestureDetector(
      onTap: _closePageJumper,
      child: Container(
        color: Colors.black.withOpacity(0.5),
        child: Center(
          child: GestureDetector(
            onTap: () {},
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 40),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.surfaceDark : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border:
                Border.all(color: AppTheme.accent.withOpacity(0.2)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 40,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'رفتن به صفحه',
                    style: GoogleFonts.vazirmatn(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppTheme.textPrimary
                          : AppTheme.textPrimaryLight,
                    ),
                    textDirection: TextDirection.rtl,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '۱ تا $_totalPages',
                    style: GoogleFonts.orbitron(
                      fontSize: 11,
                      color: isDark
                          ? AppTheme.textSecondary
                          : AppTheme.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withOpacity(0.05)
                          : Colors.black.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppTheme.accent.withOpacity(0.25)),
                    ),
                    child: TextField(
                      controller: _jumpController,
                      focusNode: _jumpFocusNode,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.orbitron(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.accent,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        contentPadding:
                        const EdgeInsets.symmetric(vertical: 14),
                        hintText: '$_currentPage',
                        hintStyle: GoogleFonts.orbitron(
                          fontSize: 24,
                          color: AppTheme.textSecondary.withOpacity(0.3),
                        ),
                      ),
                      onSubmitted: (_) => _jumpToPage(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: _closePageJumper,
                          child: Container(
                            padding:
                            const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withOpacity(0.05)
                                  : Colors.black.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                'انصراف',
                                style: GoogleFonts.vazirmatn(
                                  color: isDark
                                      ? AppTheme.textSecondary
                                      : AppTheme.textSecondaryLight,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: _jumpToPage,
                          child: Container(
                            padding:
                            const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppTheme.accent,
                                  AppTheme.accentSecondary
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.accent.withOpacity(0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                'برو',
                                style: GoogleFonts.vazirmatn(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isDark;
  final String tooltip;
  final bool isPrimary;

  const _NavButton({
    required this.icon,
    required this.onTap,
    required this.isDark,
    required this.tooltip,
    this.isPrimary = true,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: isPrimary ? 38 : 44,
          height: isPrimary ? 38 : 44,
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withOpacity(isPrimary ? 0.06 : 0.09)
                : Colors.black.withOpacity(isPrimary ? 0.05 : 0.07),
            borderRadius: BorderRadius.circular(isPrimary ? 10 : 12),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.06)
                  : Colors.black.withOpacity(0.06),
            ),
          ),
          child: Icon(
            icon,
            size: isPrimary ? 18 : 22,
            color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
          ),
        ),
      ),
    );
  }
}