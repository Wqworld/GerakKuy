import 'package:flutter/material.dart';
import 'package:gerakkuy/pages/home_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GerakKuy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D0F0E),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFC6FF00),
          onPrimary: Color(0xFF0D0F0E),
          surface: Color(0xFF161918),
        ),
      ),
      home: const HomePage(),
    );
  }
}
