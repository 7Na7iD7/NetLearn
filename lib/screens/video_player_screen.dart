import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models/video_lesson.dart';
import '../providers/app_provider.dart';
import '../services/video_data_service.dart';
import '../utils/app_theme.dart';


class VideoPlayerScreen extends StatefulWidget {
  final VideoLesson lesson;

  const VideoPlayerScreen({super.key, required this.lesson});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen>
    with TickerProviderStateMixin {
  late final WebViewController _webViewController;
  bool _isWebViewReady = false;
  bool _hasWebViewError = false;

  late Timer _progressTimer;
  int _watchedSeconds = 0;
  bool _markedComplete = false;

  bool _isDescExpanded = false;
  bool _isLandscape = false;

  late AnimationController _pulseController;
  late AnimationController _checkController;

  late List<VideoLesson> _allLessons;
  late int _currentIndex;

  static const _autoCompleteThreshold = 180;
  static const _progressSaveInterval = 15;

  @override
  void initState() {
    super.initState();
    _allLessons = VideoDataService.lessons;
    _currentIndex =
        _allLessons.indexWhere((l) => l.id == widget.lesson.id);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _initWebView();
    _startProgressTimer();
  }

  void _initWebView() {
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      // ── جلوگیری از دانلود و ذخیره ویدیو در گالری ──
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _isWebViewReady = true);
            // غیرفعال کردن کلیک‌راست و منوی دانلود
            _webViewController.runJavaScript('''
              document.addEventListener('contextmenu', function(e) {
                e.preventDefault();
              });
              document.addEventListener('longpress', function(e) {
                e.preventDefault();
              });
              // غیرفعال کردن دانلود ویدیو
              var videos = document.querySelectorAll('video');
              videos.forEach(function(v) {
                v.removeAttribute('controls');
                v.setAttribute('controlsList', 'nodownload');
                v.setAttribute('disablePictureInPicture', '');
                v.oncontextmenu = function(e) { e.preventDefault(); return false; };
              });
              // observer برای ویدیوهای که بعداً لود می‌شن
              var observer = new MutationObserver(function() {
                var vs = document.querySelectorAll('video');
                vs.forEach(function(v) {
                  v.setAttribute('controlsList', 'nodownload');
                  v.oncontextmenu = function(e) { e.preventDefault(); return false; };
                });
              });
              observer.observe(document.body, {childList: true, subtree: true});
            ''');
          },
          onWebResourceError: (_) {
            if (mounted) setState(() => _hasWebViewError = true);
          },
          // جلوگیری از navigation به لینک‌های دانلود
          onNavigationRequest: (request) {
            final url = request.url.toLowerCase();
            if (url.contains('.mp4') ||
                url.contains('.m3u8') ||
                url.contains('.ts') ||
                url.contains('download') ||
                url.contains('blob:')) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.lesson.embedUrl));
  }

  void _startProgressTimer() {
    _progressTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _watchedSeconds++);

      if (!_markedComplete &&
          _watchedSeconds >= _autoCompleteThreshold) {
        _triggerComplete();
      }

      if (_watchedSeconds % _progressSaveInterval == 0) {
        final provider = context.read<AppProvider>();
        provider.updateProgress(
          widget.lesson.id,
          provider.getLastPosition(widget.lesson.id),
          _watchedSeconds,
        );
      }
    });
  }

  Future<void> _triggerComplete() async {
    if (_markedComplete) return;
    _markedComplete = true;
    final provider = context.read<AppProvider>();
    await provider.markCompleted(widget.lesson.id);
    _checkController.forward();
    if (mounted) {
      _showCompletionToast();
    }
  }

  void _showCompletionToast() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.success,
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'جلسه تکمیل شد! آفرین 🎉',
                style: GoogleFonts.vazirmatn(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                textDirection: TextDirection.rtl,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleOrientation() {
    if (_isLandscape) {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
    setState(() => _isLandscape = !_isLandscape);
  }

  void _navigateToLesson(int index) {
    if (index < 0 || index >= _allLessons.length) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) =>
            VideoPlayerScreen(lesson: _allLessons[index]),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  void dispose() {
    _progressTimer.cancel();
    _pulseController.dispose();
    _checkController.dispose();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompleted =
        provider.isCompleted(widget.lesson.id) || _markedComplete;
    final screenWidth = MediaQuery.of(context).size.width;
    final videoHeight = screenWidth * 9 / 16;

    return Scaffold(
      backgroundColor:
      isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
      body: SafeArea(
        child: Column(
          children: [
            _VideoPlayerPanel(
              lesson: widget.lesson,
              webViewController: _webViewController,
              isReady: _isWebViewReady,
              hasError: _hasWebViewError,
              isCompleted: isCompleted,
              isLandscape: _isLandscape,
              watchedSeconds: _watchedSeconds,
              videoHeight: videoHeight,
              pulseController: _pulseController,
              checkController: _checkController,
              isDark: isDark,
              onBack: () => Navigator.pop(context),
              onToggleOrientation: _toggleOrientation,
              onMarkComplete: _triggerComplete,
            ),

            if (!_isLandscape)
              Expanded(
                child: _VideoContent(
                  lesson: widget.lesson,
                  isCompleted: isCompleted,
                  isDescExpanded: _isDescExpanded,
                  watchedSeconds: _watchedSeconds,
                  currentIndex: _currentIndex,
                  allLessons: _allLessons,
                  isDark: isDark,
                  onToggleDesc: () =>
                      setState(() => _isDescExpanded = !_isDescExpanded),
                  onNavigate: _navigateToLesson,
                  onMarkComplete: _triggerComplete,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Video Player Panel
// ─────────────────────────────────────────────
class _VideoPlayerPanel extends StatelessWidget {
  final VideoLesson lesson;
  final WebViewController webViewController;
  final bool isReady;
  final bool hasError;
  final bool isCompleted;
  final bool isLandscape;
  final int watchedSeconds;
  final double videoHeight;
  final AnimationController pulseController;
  final AnimationController checkController;
  final bool isDark;
  final VoidCallback onBack;
  final VoidCallback onToggleOrientation;
  final VoidCallback onMarkComplete;

  const _VideoPlayerPanel({
    required this.lesson,
    required this.webViewController,
    required this.isReady,
    required this.hasError,
    required this.isCompleted,
    required this.isLandscape,
    required this.watchedSeconds,
    required this.videoHeight,
    required this.pulseController,
    required this.checkController,
    required this.isDark,
    required this.onBack,
    required this.onToggleOrientation,
    required this.onMarkComplete,
  });

  @override
  Widget build(BuildContext context) {
    final height = isLandscape
        ? MediaQuery.of(context).size.height
        : videoHeight;

    return Container(
      width: double.infinity,
      height: height,
      color: Colors.black,
      child: Stack(
        children: [
          WebViewWidget(controller: webViewController),
          if (!isReady && !hasError) _LoadingOverlay(pulse: pulseController),
          if (hasError) const _ErrorOverlay(),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _TopControls(
              lesson: lesson,
              isCompleted: isCompleted,
              watchedSeconds: watchedSeconds,
              isDark: isDark,
              onBack: onBack,
              onToggleOrientation: onToggleOrientation,
              onMarkComplete: onMarkComplete,
              checkController: checkController,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Top Controls Overlay
// ─────────────────────────────────────────────
class _TopControls extends StatelessWidget {
  final VideoLesson lesson;
  final bool isCompleted;
  final int watchedSeconds;
  final bool isDark;
  final VoidCallback onBack;
  final VoidCallback onToggleOrientation;
  final VoidCallback onMarkComplete;
  final AnimationController checkController;

  const _TopControls({
    required this.lesson,
    required this.isCompleted,
    required this.watchedSeconds,
    required this.isDark,
    required this.onBack,
    required this.onToggleOrientation,
    required this.onMarkComplete,
    required this.checkController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xCC000000), Colors.transparent],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppTheme.accent, AppTheme.accentSecondary]),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'جلسه ${lesson.sessionNumber}',
              style: GoogleFonts.orbitron(
                fontSize: 10,
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.timer_outlined, color: Colors.white70, size: 12),
                const SizedBox(width: 4),
                Text(
                  _formatTime(watchedSeconds),
                  style: GoogleFonts.orbitron(
                    fontSize: 10,
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          if (!isCompleted)
            GestureDetector(
              onTap: onMarkComplete,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.success.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppTheme.success.withOpacity(0.5), width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_outline_rounded,
                        color: AppTheme.success, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      'تکمیل',
                      style: GoogleFonts.vazirmatn(
                        color: AppTheme.success,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ScaleTransition(
              scale: CurvedAnimation(
                  parent: checkController, curve: Curves.elasticOut),
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.success.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.done_all_rounded,
                        color: AppTheme.success, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      'تکمیل شد',
                      style: GoogleFonts.vazirmatn(
                          color: AppTheme.success,
                          fontSize: 11,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onToggleOrientation,
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.fullscreen_rounded,
                  color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onBack,
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(int s) {
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }
}

// ─────────────────────────────────────────────
//  Loading Overlay
// ─────────────────────────────────────────────
class _LoadingOverlay extends StatelessWidget {
  final AnimationController pulse;

  const _LoadingOverlay({required this.pulse});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: pulse,
              builder: (_, __) => Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.accent.withOpacity(0.3 + pulse.value * 0.3),
                      AppTheme.accentSecondary
                          .withOpacity(0.3 + pulse.value * 0.3),
                    ],
                  ),
                ),
                child: const Icon(Icons.play_circle_outline_rounded,
                    color: Colors.white70, size: 36),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'در حال بارگذاری ویدیو...',
              style: GoogleFonts.vazirmatn(
                color: Colors.white54,
                fontSize: 13,
              ),
              textDirection: TextDirection.rtl,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Error Overlay
// ─────────────────────────────────────────────
class _ErrorOverlay extends StatelessWidget {
  const _ErrorOverlay();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.wifi_off_rounded,
                  color: Colors.redAccent, size: 36),
            ),
            const SizedBox(height: 14),
            Text(
              'خطا در بارگذاری ویدیو',
              style: GoogleFonts.vazirmatn(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 6),
            Text(
              'اتصال اینترنت خود را بررسی کنید',
              style: GoogleFonts.vazirmatn(
                  color: Colors.white38, fontSize: 12),
              textDirection: TextDirection.rtl,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Scrollable Content Area
// ─────────────────────────────────────────────
class _VideoContent extends StatelessWidget {
  final VideoLesson lesson;
  final bool isCompleted;
  final bool isDescExpanded;
  final int watchedSeconds;
  final int currentIndex;
  final List<VideoLesson> allLessons;
  final bool isDark;
  final VoidCallback onToggleDesc;
  final ValueChanged<int> onNavigate;
  final VoidCallback onMarkComplete;

  const _VideoContent({
    required this.lesson,
    required this.isCompleted,
    required this.isDescExpanded,
    required this.watchedSeconds,
    required this.currentIndex,
    required this.allLessons,
    required this.isDark,
    required this.onToggleDesc,
    required this.onNavigate,
    required this.onMarkComplete,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _LessonHeader(
                lesson: lesson,
                isCompleted: isCompleted,
                isDark: isDark,
              ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.2),
              const SizedBox(height: 14),
              _WatchStatsRow(
                watchedSeconds: watchedSeconds,
                isDark: isDark,
                currentIndex: currentIndex,
                totalLessons: allLessons.length,
              ).animate().fadeIn(delay: 80.ms),
              const SizedBox(height: 14),
              _DescriptionCard(
                description: lesson.description,
                isExpanded: isDescExpanded,
                isDark: isDark,
                onToggle: onToggleDesc,
              ).animate().fadeIn(delay: 120.ms),
              const SizedBox(height: 14),
              _AparatLinkCard(
                aparatUrl: lesson.aparatUrl,
                isDark: isDark,
              ).animate().fadeIn(delay: 160.ms),
              const SizedBox(height: 20),
              _NavigationRow(
                currentIndex: currentIndex,
                allLessons: allLessons,
                isDark: isDark,
                onNavigate: onNavigate,
              ).animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 20),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
          sliver: SliverToBoxAdapter(
            child: _UpNextSection(
              currentLesson: lesson,
              allLessons: allLessons,
              isDark: isDark,
              onNavigate: onNavigate,
            ).animate().fadeIn(delay: 240.ms),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  Lesson Header
// ─────────────────────────────────────────────
class _LessonHeader extends StatelessWidget {
  final VideoLesson lesson;
  final bool isCompleted;
  final bool isDark;

  const _LessonHeader({
    required this.lesson,
    required this.isCompleted,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                if (isCompleted)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.success.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.done_all_rounded, color: AppTheme.success, size: 13),
                        const SizedBox(width: 4),
                        Text('تکمیل شده',
                            style: GoogleFonts.vazirmatn(
                                color: AppTheme.success, fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.accentSecondary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(lesson.topic,
                      style: GoogleFonts.vazirmatn(
                          color: AppTheme.accentSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppTheme.accent, AppTheme.accentSecondary]),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('جلسه ${lesson.sessionNumber}',
                  style: GoogleFonts.orbitron(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(lesson.title,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: GoogleFonts.vazirmatn(
                fontSize: 17, fontWeight: FontWeight.w700,
                color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight, height: 1.5)),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(lesson.duration,
                style: GoogleFonts.orbitron(fontSize: 12, color: AppTheme.accent, fontWeight: FontWeight.w600)),
            const SizedBox(width: 6),
            Icon(Icons.timer_outlined, color: AppTheme.accent.withOpacity(0.7), size: 14),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  Watch Stats Row
// ─────────────────────────────────────────────
class _WatchStatsRow extends StatelessWidget {
  final int watchedSeconds;
  final bool isDark;
  final int currentIndex;
  final int totalLessons;

  const _WatchStatsRow({
    required this.watchedSeconds,
    required this.isDark,
    required this.currentIndex,
    required this.totalLessons,
  });

  String _fmt(int s) {
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final Color bg = isDark ? Colors.white.withOpacity(0.04) : Colors.black.withOpacity(0.04);
    final Color border = isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _StatChip(label: 'مشاهده', value: _fmt(watchedSeconds),
              icon: Icons.remove_red_eye_outlined, color: AppTheme.accent, isDark: isDark),
          _Divider(isDark: isDark),
          _StatChip(label: 'جلسه', value: '${currentIndex + 1} / $totalLessons',
              icon: Icons.format_list_numbered_rounded, color: AppTheme.accentSecondary, isDark: isDark),
          _Divider(isDark: isDark),
          _StatChip(label: 'باقی‌مانده', value: '${totalLessons - currentIndex - 1}',
              icon: Icons.playlist_play_rounded, color: AppTheme.warning, isDark: isDark),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDark;

  const _StatChip({required this.label, required this.value,
      required this.icon, required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(height: 4),
        Text(value, style: GoogleFonts.orbitron(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        const SizedBox(height: 2),
        Text(label, style: GoogleFonts.vazirmatn(fontSize: 10,
            color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
            textDirection: TextDirection.rtl),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  final bool isDark;
  const _Divider({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1, height: 36,
      color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08),
    );
  }
}

// ─────────────────────────────────────────────
//  Description Card
// ─────────────────────────────────────────────
class _DescriptionCard extends StatelessWidget {
  final String description;
  final bool isExpanded;
  final bool isDark;
  final VoidCallback onToggle;

  const _DescriptionCard({
    required this.description, required this.isExpanded,
    required this.isDark, required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.accentSecondary.withOpacity(0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              children: [
                AnimatedRotation(
                  turns: isExpanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: Icon(Icons.keyboard_arrow_down_rounded,
                      color: AppTheme.accentSecondary, size: 20),
                ),
                const Spacer(),
                Text('توضیحات جلسه',
                    style: GoogleFonts.vazirmatn(fontSize: 13, fontWeight: FontWeight.w700,
                        color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight),
                    textDirection: TextDirection.rtl),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.accentSecondary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.info_outline_rounded,
                      color: AppTheme.accentSecondary, size: 14),
                ),
              ],
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 250),
              crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(description,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: GoogleFonts.vazirmatn(fontSize: 13, height: 1.8,
                        color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Aparat Link Card
// ─────────────────────────────────────────────
class _AparatLinkCard extends StatelessWidget {
  final String aparatUrl;
  final bool isDark;

  const _AparatLinkCard({required this.aparatUrl, required this.isDark});

  void _copyLink(BuildContext context) {
    Clipboard.setData(ClipboardData(text: aparatUrl));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('لینک کپی شد',
            style: GoogleFonts.vazirmatn(), textDirection: TextDirection.rtl),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE05252).withOpacity(0.25)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _copyLink(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFE05252).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.copy_rounded, color: Color(0xFFE05252), size: 16),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(aparatUrl,
                style: GoogleFonts.orbitron(fontSize: 10,
                    color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
                overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFE05252).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.play_circle_filled_rounded, color: Color(0xFFE05252), size: 14),
                const SizedBox(width: 5),
                Text('آپارات', style: GoogleFonts.vazirmatn(
                    color: const Color(0xFFE05252), fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Navigation Row
// ─────────────────────────────────────────────
class _NavigationRow extends StatelessWidget {
  final int currentIndex;
  final List<VideoLesson> allLessons;
  final bool isDark;
  final ValueChanged<int> onNavigate;

  const _NavigationRow({
    required this.currentIndex, required this.allLessons,
    required this.isDark, required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final hasPrev = currentIndex > 0;
    final hasNext = currentIndex < allLessons.length - 1;

    return Row(
      children: [
        if (hasNext)
          Expanded(child: GestureDetector(
            onTap: () => onNavigate(currentIndex + 1),
            child: _NavCard(label: 'جلسه بعدی',
                subLabel: allLessons[currentIndex + 1].title,
                icon: Icons.skip_next_rounded, isNext: true, isDark: isDark),
          ))
        else
          Expanded(child: _CompletionCard(isDark: isDark)),
        if (hasPrev) const SizedBox(width: 10),
        if (hasPrev)
          Expanded(child: GestureDetector(
            onTap: () => onNavigate(currentIndex - 1),
            child: _NavCard(label: 'جلسه قبلی',
                subLabel: allLessons[currentIndex - 1].title,
                icon: Icons.skip_previous_rounded, isNext: false, isDark: isDark),
          )),
      ],
    );
  }
}

class _NavCard extends StatelessWidget {
  final String label;
  final String subLabel;
  final IconData icon;
  final bool isNext;
  final bool isDark;

  const _NavCard({required this.label, required this.subLabel,
      required this.icon, required this.isNext, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final color = isNext ? AppTheme.accent : AppTheme.accentSecondary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: isNext ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isNext ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: isNext
                ? [Text(label, style: GoogleFonts.vazirmatn(fontSize: 11, color: color, fontWeight: FontWeight.w700),
                    textDirection: TextDirection.rtl), const SizedBox(width: 4), Icon(icon, color: color, size: 18)]
                : [Icon(icon, color: color, size: 18), const SizedBox(width: 4),
                    Text(label, style: GoogleFonts.vazirmatn(fontSize: 11, color: color, fontWeight: FontWeight.w700))],
          ),
          const SizedBox(height: 6),
          Text(subLabel,
              textDirection: isNext ? TextDirection.rtl : TextDirection.ltr,
              textAlign: isNext ? TextAlign.right : TextAlign.left,
              maxLines: 2, overflow: TextOverflow.ellipsis,
              style: GoogleFonts.vazirmatn(fontSize: 11, height: 1.4,
                  color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight)),
        ],
      ),
    );
  }
}

class _CompletionCard extends StatelessWidget {
  final bool isDark;
  const _CompletionCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AppTheme.success.withOpacity(0.12), AppTheme.success.withOpacity(0.05)]),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.success.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            Text('پایان دوره',
                style: GoogleFonts.vazirmatn(fontSize: 12, color: AppTheme.success, fontWeight: FontWeight.w700),
                textDirection: TextDirection.rtl),
            const SizedBox(width: 6),
            const Icon(Icons.emoji_events_rounded, color: AppTheme.success, size: 18),
          ]),
          const SizedBox(height: 4),
          Text('آخرین جلسه دوره را تماشا کردید!',
              textDirection: TextDirection.rtl, textAlign: TextAlign.right,
              style: GoogleFonts.vazirmatn(fontSize: 11, color: AppTheme.success.withOpacity(0.8))),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Up-Next Section
// ─────────────────────────────────────────────
class _UpNextSection extends StatelessWidget {
  final VideoLesson currentLesson;
  final List<VideoLesson> allLessons;
  final bool isDark;
  final ValueChanged<int> onNavigate;

  const _UpNextSection({
    required this.currentLesson, required this.allLessons,
    required this.isDark, required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final currentIdx = allLessons.indexWhere((l) => l.id == currentLesson.id);
    final upNext = allLessons.asMap().entries
        .where((e) => e.key > currentIdx && e.key <= currentIdx + 4).toList();

    if (upNext.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          Text('جلسات بعدی',
              style: GoogleFonts.vazirmatn(fontSize: 14, fontWeight: FontWeight.w700,
                  color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight),
              textDirection: TextDirection.rtl),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: AppTheme.accent.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.queue_play_next_rounded, color: AppTheme.accent, size: 14),
          ),
        ]),
        const SizedBox(height: 12),
        ...upNext.asMap().entries.map((entry) {
          final idx = entry.value.key;
          final lesson = entry.value.value;
          final isLessonCompleted = provider.isCompleted(lesson.id);
          final lastPos = provider.getLastPosition(lesson.id);

          return GestureDetector(
            onTap: () => onNavigate(idx),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: isLessonCompleted
                    ? AppTheme.success.withOpacity(0.25)
                    : (isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.06))),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: isLessonCompleted
                          ? [AppTheme.success.withOpacity(0.2), AppTheme.success.withOpacity(0.1)]
                          : [AppTheme.accent.withOpacity(0.15), AppTheme.accentSecondary.withOpacity(0.1)]),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(child: isLessonCompleted
                        ? const Icon(Icons.check_rounded, color: AppTheme.success, size: 20)
                        : lastPos > 0
                            ? const Icon(Icons.play_arrow_rounded, color: AppTheme.accent, size: 22)
                            : Text('${lesson.sessionNumber}',
                                style: GoogleFonts.orbitron(fontSize: 14, fontWeight: FontWeight.w700,
                                    color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(lesson.title,
                          textDirection: TextDirection.rtl, textAlign: TextAlign.right,
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.vazirmatn(fontSize: 13, fontWeight: FontWeight.w600,
                              height: 1.4, color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight)),
                      const SizedBox(height: 4),
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Text(lesson.duration,
                            style: GoogleFonts.orbitron(fontSize: 10,
                                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight)),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.accentSecondary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(lesson.topic,
                              style: GoogleFonts.vazirmatn(fontSize: 9, color: AppTheme.accentSecondary)),
                        ),
                      ]),
                    ],
                  )),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_left_rounded,
                      color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight, size: 20),
                ],
              ),
            ).animate().fadeIn(delay: Duration(milliseconds: 60 * entry.key), duration: 300.ms),
          );
        }),
      ],
    );
  }
}
