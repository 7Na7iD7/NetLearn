import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import 'home_screen.dart';
import 'tools_screen.dart';
import 'analytics_screen.dart';
import 'book_screen.dart';
import 'settings_screen.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  static const List<Widget> _pages = [
    HomeScreen(),
    ToolsScreen(),
    AnalyticsScreen(),
    BookScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return Scaffold(
      body: IndexedStack(
        index: provider.selectedTab,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: provider.selectedTab,
        onDestinationSelected: provider.setTab,
        height: 65,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        animationDuration: const Duration(milliseconds: 400),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.play_lesson_outlined, size: 22),
            selectedIcon: Icon(Icons.play_lesson_rounded, size: 24),
            label: 'دروس',
          ),
          NavigationDestination(
            icon: Icon(Icons.handyman_outlined, size: 22),
            selectedIcon: Icon(Icons.handyman_rounded, size: 24),
            label: 'ابزارها',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined, size: 22),
            selectedIcon: Icon(Icons.analytics_rounded, size: 24),
            label: 'تحلیل',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined, size: 22),
            selectedIcon: Icon(Icons.menu_book_rounded, size: 24),
            label: 'کتاب',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined, size: 22),
            selectedIcon: Icon(Icons.settings_rounded, size: 24),
            label: 'تنظیمات',
          ),
        ],
      ),
    );
  }
}
