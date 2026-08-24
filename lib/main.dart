import 'package:dscan/riverpod/document.dart' show databaseProvider;
import 'package:dscan/route/route.dart';
import 'package:dscan/service/database_service.dart';
import 'package:dscan/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final databaseService = DatabaseService();
  await databaseService.init();
  runApp(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(databaseService)],
      child: const MainApp(),
    ),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      initialRoute: '/',
      routes: RouteNav.routeNav,
      debugShowCheckedModeBanner: false,
      theme: MyTheme().lightTheme,
    );
  }
}
