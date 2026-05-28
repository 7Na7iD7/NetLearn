import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_theme.dart';
import '../widgets/tools/subnet_calculator_tab.dart';
import '../widgets/tools/vlsm_tab.dart';
import '../widgets/tools/converter_tab.dart';
import '../widgets/tools/reference_tab.dart';


class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key});

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const _tabs = [
    Tab(text: 'سابنت'),
    Tab(text: 'VLSM'),
    Tab(text: 'مبدل'),
    Tab(text: 'مرجع'),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: _AppBarTitle(isDark: isDark),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: _StyledTabBar(controller: _tabController, isDark: isDark, tabs: _tabs),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        physics: const BouncingScrollPhysics(),
        children: [
          SubnetCalculatorTab(isDark: isDark),
          VlsmTab(isDark: isDark),
          ConverterTab(isDark: isDark),
          ReferenceTab(isDark: isDark),
        ],
      ),
    );
  }
}


class _AppBarTitle extends StatelessWidget {
  final bool isDark;
  const _AppBarTitle({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.accentSecondary, AppTheme.accent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Icon(Icons.terminal_rounded, color: Colors.white, size: 17),
        ),
        const SizedBox(width: 10),
        Text(
          'ابزارهای مهندسی',
          style: GoogleFonts.vazirmatn(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
          ),
        ),
      ],
    );
  }
}


class _StyledTabBar extends StatelessWidget {
  final TabController controller;
  final bool isDark;
  final List<Tab> tabs;

  const _StyledTabBar({
    required this.controller,
    required this.isDark,
    required this.tabs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      height: 40,
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.black.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: controller,
        indicator: BoxDecoration(
          gradient: const LinearGradient(
              colors: [AppTheme.accent, AppTheme.accentSecondary]),
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelPadding: EdgeInsets.zero,
        labelStyle:
            GoogleFonts.vazirmatn(fontSize: 11, fontWeight: FontWeight.w700),
        unselectedLabelStyle:
            GoogleFonts.vazirmatn(fontSize: 11, fontWeight: FontWeight.w500),
        labelColor: Colors.white,
        unselectedLabelColor:
            isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
        tabs: tabs,
      ),
    );
  }
}
