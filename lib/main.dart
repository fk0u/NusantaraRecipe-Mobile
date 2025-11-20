import 'package:flutter/material.dart';
import 'package:resep_indonesia/pages/splash_page.dart';
import 'package:resep_indonesia/theme.dart';
import 'package:resep_indonesia/utils/smooth_page_transition.dart';

void main() {
  runApp(const ResepIndonesiaApp());
}

class ResepIndonesiaApp extends StatelessWidget {
  const ResepIndonesiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseColorScheme = ColorScheme.fromSeed(
      seedColor: chiliRed,
      primary: chiliRed,
      secondary: greenColor,
    );

    return MaterialApp(
      title: 'Resep Indonesia',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: creamColor,
        colorScheme: baseColorScheme,
        textTheme: defaultTextTheme,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: SmoothPageTransitionsBuilder(),
            TargetPlatform.iOS: SmoothPageTransitionsBuilder(),
            TargetPlatform.macOS: SmoothPageTransitionsBuilder(),
            TargetPlatform.windows: SmoothPageTransitionsBuilder(),
            TargetPlatform.linux: SmoothPageTransitionsBuilder(),
          },
        ),
      ),
      home: const SplashPage(),
    );
  }
}
