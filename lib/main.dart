import 'package:flutter/material.dart';
import 'package:gerakkuy/pages/home_page.dart';
import 'package:gerakkuy/theme/app_colors.dart';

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
        scaffoldBackgroundColor: AppColors.bgDark,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.accentLime,
          onPrimary: AppColors.bgDark,
          surface: AppColors.bgCard,
        ),
      ),
      home: const HomePage(),
    );
  }
}
