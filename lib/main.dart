import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:gerakkuy/pages/home_page.dart';
import 'package:gerakkuy/theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Allows offline startup and platforms/tests without native Firebase config.
  }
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
