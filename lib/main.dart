import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/video_lesson.dart';
import 'providers/app_provider.dart';
import 'services/i_storage_service.dart';
import 'services/hive_storage_service.dart';
import 'utils/app_theme.dart';
import 'screens/welcome_screen.dart';
import 'screens/main_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  Hive.registerAdapter(VideoProgressAdapter());

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  final IStorageService storage = HiveStorageService();
  await storage.init();

  final provider = AppProvider(storage);
  provider.init();

  // بررسی اینکه آیا اولین بار باز شدن اپ است
  final prefs = await SharedPreferences.getInstance();
  final bool hasSeenWelcome = prefs.getBool('has_seen_welcome') ?? false;

  runApp(
    ChangeNotifierProvider.value(
      value: provider,
      child: NetLearnApp(showWelcome: !hasSeenWelcome),
    ),
  );
}

class NetLearnApp extends StatelessWidget {
  final bool showWelcome;

  const NetLearnApp({super.key, required this.showWelcome});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return MaterialApp(
      title: 'NetLearn',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: provider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: showWelcome ? const WelcomeScreen() : const MainScreen(),
    );
  }
}
