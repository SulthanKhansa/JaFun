import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdfrx/pdfrx.dart';

import 'app_navigator.dart';
import 'screens/dashboard/dashboard.dart';
import 'screens/dashboard_guru/dashboard.dart';
import 'screens/welcome/welcome.dart';
import 'services/api_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await pdfrxFlutterInitialize();
  await ApiClient.loadSession();
  pasangPenanganSesiBerakhir();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Widget _halamanAwal() {
    if (!ApiClient.isLoggedIn) return const WelcomeScreen();
    if (ApiClient.role == 'GURU') return const DashboardGuru();
    return const DashboardSiswaScreen();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      scaffoldMessengerKey: appMessengerKey,
      title: 'JaFun',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFCF8F4),
        textTheme: GoogleFonts.baloo2TextTheme(),
      ),
      home: _halamanAwal(),
    );
  }
}
