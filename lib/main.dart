import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/lupa_password_screen.dart';
import 'screens/register_screen.dart';
import 'screens/dashboard_admin.dart';
import 'screens/dashboard_guru.dart';
import 'screens/dashboard_parent.dart';
import 'screens/rekap_screen.dart';
import 'screens/rekap_guru_screen.dart';
import 'screens/pengaturan_screen.dart';
import 'screens/kelola_jenis_pelanggaran_screen.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(initializeDateFormatting('id_ID', null));

  runApp(const DampingApp());
}

class DampingApp extends StatelessWidget {
  const DampingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DAMPING',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/lupa_password': (context) => const LupaPasswordScreen(),
        '/register': (context) => const RegisterTypeScreen(),
        '/register_guru': (context) => const RegisterGuruScreen(),
        '/register_parent': (context) => const RegisterParentScreen(),
        '/dashboard_admin': (context) => const DashboardAdminScreen(),
        '/dashboard_guru': (context) => const DashboardGuruScreen(),
        '/dashboard_parent': (context) => const DashboardParentScreen(),
        '/rekap_admin': (context) => const RekapScreen(),
        '/rekap_guru': (context) => const RekapGuruScreen(),
        '/pengaturan': (context) => const PengaturanScreen(),
        '/kelola_jenis_pelanggaran': (context) =>
            const KelolaJenisPelanggaranScreen(),
      },
    );
  }
}
