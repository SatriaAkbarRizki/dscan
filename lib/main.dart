import 'package:dscan/model/app_theme.dart';
import 'package:dscan/riverpod/document.dart' show databaseProvider;
import 'package:dscan/riverpod/settings.dart'
    show settingsServiceProvider, themeColorProvider;
import 'package:dscan/route/route.dart';
import 'package:dscan/service/database_service.dart';
import 'package:dscan/service/settings_service.dart';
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

class MainApp extends ConsumerWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeColor = ref.watch(themeColorProvider);
    return MaterialApp(
      initialRoute: '/',
      routes: RouteNav.routeNav,
      debugShowCheckedModeBanner: false,
      theme: MyTheme(primaryColor: themeColor.color).lightTheme,
    );
  }
}
