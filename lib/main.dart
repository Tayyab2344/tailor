import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pak_tailor_measure/core/theme/app_theme.dart';
import 'package:pak_tailor_measure/features/dashboard/screens/dashboard_screen.dart';

void main() {
  runApp(
    const ProviderScope(
      child: PakTailorApp(),
    ),
  );
}

class PakTailorApp extends StatelessWidget {
  const PakTailorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PakTailor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const DashboardScreen(),
    );
  }
}
