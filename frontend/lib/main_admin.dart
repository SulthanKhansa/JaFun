// Entry point khusus dashboard admin (Flutter web).
//
// Jalankan:
//   flutter run -d chrome -t lib/main_admin.dart --dart-define=API_BASE_URL=http://localhost:3001
// Build:
//   flutter build web -t lib/main_admin.dart --release --dart-define=API_BASE_URL=<url_backend>
//
// Halaman admin tidak memakai pdfrx, jadi pdfrxFlutterInitialize() tidak dipanggil.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_navigator.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/admin/admin_login.dart';
import 'services/api_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.loadSession();

  // Sesi non-admin (mis. sisa login siswa/guru) tidak boleh membuka dashboard.
  if (ApiClient.isLoggedIn && ApiClient.role != 'ADMIN') {
    await ApiClient.clearSession();
  }

  pasangPenanganSesiBerakhir();
  runApp(const MyAppAdmin());
}

class MyAppAdmin extends StatelessWidget {
  const MyAppAdmin({super.key});

  Widget _halamanAwal() {
    if (ApiClient.isLoggedIn && ApiClient.role == 'ADMIN') {
      return const AdminDashboardScreen();
    }
    return const AdminLoginScreen();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      scaffoldMessengerKey: appMessengerKey,
      title: 'JaFun Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFCF8F4),
        textTheme: GoogleFonts.baloo2TextTheme(),
      ),
      home: _halamanAwal(),
    );
  }
}
