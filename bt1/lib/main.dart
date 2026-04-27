import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const NotesApp());
}

class NotesApp extends StatelessWidget {
  const NotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ghi Chú',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFF89B4FA),
          secondary: const Color(0xFFCBA6F7),
          surface: const Color(0xFF1E1E2E),
          error: const Color(0xFFF38BA8),
        ),
        scaffoldBackgroundColor: const Color(0xFF1E1E2E),
        fontFamily: 'Roboto',
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFF313244),
        ),
        snackBarTheme: SnackBarThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          behavior: SnackBarBehavior.floating,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
