import 'package:flutter/material.dart';
import 'screens/setup_screen.dart';

void main() => runApp(const PranchetaApp());

class PranchetaApp extends StatelessWidget {
  const PranchetaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Prancheta Futebol',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF3EFDC),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFE600),
          brightness: Brightness.light,
        ),
        fontFamily: 'monospace',
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: -1.5,
          ),
          headlineMedium: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          ),
          titleLarge: TextStyle(fontWeight: FontWeight.w900),
          bodyMedium: TextStyle(fontWeight: FontWeight.w700),
          labelLarge: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5),
        ),
      ),
      home: const SetupScreen(),
    );
  }
}
