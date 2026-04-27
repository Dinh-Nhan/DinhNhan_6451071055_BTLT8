import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const NotesCategoryApp());
}

class NotesCategoryApp extends StatelessWidget {
  const NotesCategoryApp({super.key});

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
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF181825),
          indicatorColor: const Color(0xFF313244),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                  color: Color(0xFFCDD6F4),
                  fontSize: 12,
                  fontWeight: FontWeight.w600);
            }
            return const TextStyle(color: Color(0xFF6C7086), fontSize: 12);
          }),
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
