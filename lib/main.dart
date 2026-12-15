import 'package:flutter/material.dart';

import 'pages/dashboard_page.dart';
import 'pages/splash_screen_page.dart';

void main() {
  runApp(const BahariMartApp());
}

class BahariMartApp extends StatelessWidget {
  const BahariMartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BAHARI MART',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: warnaCreamBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: warnaForestGreen,
          primary: warnaForestGreen,
          secondary: warnaAccentOrange,
          surface: warnaCardSurface,
        ),
        appBarTheme: const AppBarTheme(
          elevation: 0,
          backgroundColor: warnaForestGreen,
          foregroundColor: warnaCreamBg,
        ),
      ),
      home: const SplashScreenPage(),
    );
  }
}