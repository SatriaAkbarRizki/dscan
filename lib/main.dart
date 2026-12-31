import 'dart:async';

import 'package:dscan/model/app_theme.dart';
import 'package:dscan/riverpod/document.dart' show databaseProvider;
import 'package:dscan/riverpod/settings.dart'
    show settingsServiceProvider, themeModeProvider;
import 'package:dscan/route/route.dart';
import 'package:dscan/screen/shared_image_screen.dart';
import 'package:dscan/service/database_service.dart';
import 'package:dscan/service/settings_service.dart';
import 'package:dscan/service/share_intent_service.dart';
import 'package:dscan/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final databaseService = DatabaseService();
  final settingsService = SettingsService();
  await databaseService.init();
  await settingsService.init();
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(databaseService),
        settingsServiceProvider.overrideWithValue(settingsService),
      ],
      child: const MainApp(),
    ),
  );
}

class MainApp extends ConsumerStatefulWidget {
  const MainApp({super.key});

  @override
  ConsumerState<MainApp> createState() => _MainAppState();
}

class _MainAppState extends ConsumerState<MainApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<List<String>>? _shareSubscription;

  @override
  void initState() {
    super.initState();
    ShareIntentService.instance.ensureHandler();
    _shareSubscription = ShareIntentService.instance.sharedImages.listen(
      _openSharedImages,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final paths = await ShareIntentService.instance.getInitialImages();
      if (!mounted || paths.isEmpty) return;
      _openSharedImages(paths);
    });
  }

  @override
  void dispose() {
    _shareSubscription?.cancel();
    super.dispose();
  }

  void _openSharedImages(List<String> paths) {
    if (!mounted || paths.isEmpty) return;
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    navigator.push(
      MaterialPageRoute(
        builder: (_) => SharedImageScreen(imagePaths: paths),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appThemeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'Dscan',
      navigatorKey: _navigatorKey,
      initialRoute: '/',
      routes: RouteNav.routeNav,
      debugShowCheckedModeBanner: false,
      theme: MyTheme.light,
      darkTheme: MyTheme.dark,
      themeMode: appThemeMode == AppThemeMode.dark
          ? ThemeMode.dark
          : ThemeMode.light,
    );
  }
}
