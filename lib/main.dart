import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'theme.dart';

void main() => runApp(const YukHadirApp());

class YukHadirApp extends StatelessWidget {
  const YukHadirApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YUKHADIR!',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const SplashScreen(),
    );
  }
}
