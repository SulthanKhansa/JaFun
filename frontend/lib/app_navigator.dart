import 'package:flutter/material.dart';

import 'screens/admin/admin_login.dart';
import 'screens/auth/login/gurulogin.dart';
import 'screens/auth/login/userlogin.dart';
import 'services/api_client.dart';

/// Navigasi global agar lapisan layanan tidak memanggil Navigator tanpa konteks.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Halaman login yang sesuai dengan peran sebelum sesi berakhir.
Widget halamanLoginUntukPeran(String? peran) {
  switch (peran) {
    case 'ADMIN':
      return const AdminLoginScreen();
    case 'GURU':
      return const GuruLoginScreen();
    default:
      return const UserLoginScreen();
  }
}

/// Daftarkan penangan 401 global untuk aplikasi utama (siswa/guru).
void pasangPenanganSesiBerakhir() {
  ApiClient.penanganSesiBerakhir = (peran, pesan) async {
    final navigator = appNavigatorKey.currentState;
    if (navigator == null) return;
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => halamanLoginUntukPeran(peran)),
      (route) => false,
    );
    final messenger = appMessengerKey.currentState;
    if (messenger == null) return;
    final teks = pesan.trim().isEmpty
        ? 'Silakan masuk kembali.'
        : pesan;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(teks),
        backgroundColor: const Color(0xFFD1604A),
        duration: const Duration(seconds: 8),
      ),
    );
  };
}
