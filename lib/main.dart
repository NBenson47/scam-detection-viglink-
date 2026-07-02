import 'package:flutter/material.dart';
import 'navigation/main_navigation.dart';

void main() {
  runApp(const ShieldIQApp());
}

class ShieldIQApp extends StatelessWidget {
  const ShieldIQApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ShieldIQ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1A3C72),
        fontFamily: 'Inter',
      ),
      home: const MainNavigation(),
    );
  }
}