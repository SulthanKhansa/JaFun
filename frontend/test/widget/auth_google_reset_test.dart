import 'package:aksara_ceria/screens/admin/admin_dashboard.dart';
import 'package:aksara_ceria/screens/admin/admin_login.dart';
import 'package:aksara_ceria/screens/auth/lengkapi_profil.dart';
import 'package:aksara_ceria/screens/auth/login/gurulogin.dart';
import 'package:aksara_ceria/screens/auth/tombol_masuk_google.dart';
import 'package:aksara_ceria/screens/auth/login/userlogin.dart';
import 'package:aksara_ceria/screens/auth/lupa_password.dart';
import 'package:aksara_ceria/screens/auth/otp/otp_verifikasi.dart';
import 'package:aksara_ceria/screens/auth/register/gururegister.dart';
import 'package:aksara_ceria/screens/auth/register/userregister.dart';
import 'package:aksara_ceria/screens/auth/reset_password.dart';
import 'package:aksara_ceria/screens/dashboard/dashboard.dart';
import 'package:aksara_ceria/screens/dashboard_guru/dashboard.dart';
import 'package:aksara_ceria/services/api_client.dart';
import 'package:aksara_ceria/services/auth_gateway.dart';
import 'package:aksara_ceria/services/google_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

class FakeAuthGateway implements AuthGateway {
  int jumlahLupa = 0;
  int jumlahReset = 0;
  int jumlahGoogle = 0;
  int jumlahProfil = 0;
  int jumlahLoginGuru = 0;
  int jumlahLoginSiswa = 0;
  int jumlahLoginAdmin = 0;
  int jumlahRegisterGuru = 0;

  String? emailLupa;
  Map<String, dynamic>? permintaanReset;
  String? idTokenGoogle;
  String? peranGoogle;
  Map<String, dynamic>? permintaanProfil;
  Map<String, dynamic>? permintaanRegisterGuru;

  Object? errorLupa;
  Object? errorReset;
  Object? errorGoogle;
  Object? errorProfil;
  Object? errorLoginGuru;
  Object? errorLoginSiswa;
  Object? errorLoginAdmin;
  Object? errorRegisterGuru;

  Map<String, dynamic> balasanRegisterGuru = {
    'email': 'guru@contoh.com',
    'butuhVerifikasi': true,
    'pesan': 'Kode verifikasi sudah dikirim ke email kamu.',
  };

  Map<String, dynamic> balasanLupa = {
    'message': 'Jika email terdaftar, kode reset sudah dikirim ke email kamu.',
  };
  Map<String, dynamic> balasanReset = {
    'message': 'Kata sandi berhasil direset.',
  };
  Map<String, dynamic> balasanGoogle = {
    'accessToken': 'token-google',
    'user': {
      'id': 'u-google',
      'nama': 'Siswa Google',
      'email': 'siswa@gmail.com',
      'role': 'SISWA',
      'sekolah': '',
      'kelas': '',
      'nisn': '',
    },
    'profilLengkap': false,
  };
  Map<String, dynamic> balasanProfil = {
    'pesan': 'Profil berhasil diperbarui.',
    'user': {
      'id': 'u-google',
      'nama': 'Siswa Google',
      'email': 'siswa@gmail.com',
      'role': 'SISWA',
      'sekolah': 'SD Negeri 1',
      'kelas': 'Kelas 4 SD',
      'nisn': '0012345678',
    },
  };

  @override
  Future<Map<String, dynamic>> lupaPassword(String email) async {
    jumlahLupa++;
    emailLupa = email;
    final error = errorLupa;
    if (error != null) throw error;
    return balasanLupa;
  }

  @override
  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String kode,
    required String passwordBaru,
  }) async {
    jumlahReset++;
    permintaanReset = {
      'email': email,
      'kode': kode,
      'passwordBaru': passwordBaru,
    };
    final error = errorReset;
    if (error != null) throw error;
    return balasanReset;
  }

  @override
  Future<Map<String, dynamic>> masukDenganGoogle(
    String idToken, {
    String peran = 'SISWA',
  }) async {
    jumlahGoogle++;
    idTokenGoogle = idToken;
    peranGoogle = peran;
    final error = errorGoogle;
    if (error != null) throw error;
    return balasanGoogle;
  }

  @override
  Future<Map<String, dynamic>> loginGuru(String email, String password) async {
    jumlahLoginGuru++;
    final error = errorLoginGuru;
    if (error != null) throw error;
    return {
      'accessToken': 'token-guru',
      'user': {
        'id': 'guru-1',
        'nama': 'Bu Guru',
        'email': email,
        'role': 'GURU',
      },
    };
  }

  @override
  Future<Map<String, dynamic>> loginSiswa(String email, String password) async {
    jumlahLoginSiswa++;
    final error = errorLoginSiswa;
    if (error != null) throw error;
    return {
      'accessToken': 'token-siswa',
      'user': {
        'id': 'siswa-1',
        'nama': 'Siswa',
        'email': email,
        'role': 'SISWA',
      },
    };
  }

  @override
  Future<Map<String, dynamic>> loginAdmin(String email, String password) async {
    jumlahLoginAdmin++;
    final error = errorLoginAdmin;
    if (error != null) throw error;
    return {
      'accessToken': 'token-admin',
      'user': {
        'id': 'admin-1',
        'nama': 'Admin',
        'email': email,
        'role': 'ADMIN',
      },
    };
  }

  @override
  Future<Map<String, dynamic>> registerGuru({
    required String nama,
    required String email,
    required String sekolah,
    required String password,
  }) async {
    jumlahRegisterGuru++;
    permintaanRegisterGuru = {
      'nama': nama,
      'email': email,
      'sekolah': sekolah,
      'password': password,
    };
    final error = errorRegisterGuru;
    if (error != null) throw error;
    return balasanRegisterGuru;
  }

  @override
  Future<Map<String, dynamic>> perbaruiProfil({
    required String nama,
    required String sekolah,
    String? kelas,
    String? nisn,
  }) async {
    jumlahProfil++;
    final data = <String, dynamic>{'nama': nama, 'sekolah': sekolah};
    if (kelas != null) data['kelas'] = kelas;
    if (nisn != null) data['nisn'] = nisn;
    permintaanProfil = data;
    final error = errorProfil;
    if (error != null) throw error;
    return balasanProfil;
  }
}

class FakeGoogleAuth implements GoogleAuthGateway {
  FakeGoogleAuth({
    this.terkonfigurasi = true,
    this.idToken = 'id-token-palsu',
    this.error,
  });

  @override
  bool terkonfigurasi;

  String? idToken;
  Object? error;
  int jumlahAmbil = 0;
  int jumlahKeluar = 0;

  @override
  Future<String?> ambilIdToken() async {
    jumlahAmbil++;
    final error = this.error;
    if (error != null) throw error;
    return idToken;
  }

  @override
  Future<void> keluar() async {
    jumlahKeluar++;
  }
}

Future<void> _pumpSampaiAnimasiSelesai(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() async {
    siapkanWidgetTest();
    await ApiClient.clearSession();
  });

  testWidgets('login siswa menampilkan tautan lupa sandi dan tombol Google', (
    tester,
  ) async {
    final auth = FakeAuthGateway();
    final google = FakeGoogleAuth();

    await pumpLayar(tester, UserLoginScreen(auth: auth, google: google));

    expect(find.text('Lupa kata sandi?'), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(find.byType(TombolMasukGoogle), findsOneWidget);

    await tester.tap(find.text('Lupa kata sandi?'));
    await tester.pumpAndSettle();

    expect(find.byType(LupaPasswordScreen), findsOneWidget);
    expect(find.text('Atur Ulang Kata Sandi'), findsOneWidget);
    expect(find.text('KIRIM KODE'), findsOneWidget);
  });

  testWidgets('daftar siswa menampilkan tombol Masuk dengan Google', (
    tester,
  ) async {
    await pumpLayar(
      tester,
      UserRegisterScreen(auth: FakeAuthGateway(), google: FakeGoogleAuth()),
    );

    expect(find.text('Daftar Akun Baru'), findsOneWidget);
    expect(find.text('DAFTAR SEKARANG'), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsOneWidget);
  });

  testWidgets(
    'login guru punya tautan lupa sandi dan tombol Google berperan GURU',
    (tester) async {
      final auth = FakeAuthGateway();
      final google = FakeGoogleAuth();
      auth.balasanGoogle = {
        'accessToken': 'token-google-guru',
        'user': {
          'id': 'guru-google',
          'nama': 'Bu Guru',
          'email': 'guru@gmail.com',
          'role': 'GURU',
          'sekolah': 'SD Negeri 1',
        },
        'profilLengkap': true,
      };

      await pumpLayar(tester, GuruLoginScreen(auth: auth, google: google));

      expect(find.text('Portal Guru'), findsOneWidget);
      expect(find.text('Lupa kata sandi?'), findsOneWidget);
      expect(find.text('Masuk dengan Google'), findsOneWidget);
      expect(find.byType(TombolMasukGoogle), findsOneWidget);

      await tester.tap(find.text('Lupa kata sandi?'));
      await tester.pumpAndSettle();
      expect(find.byType(LupaPasswordScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Masuk dengan Google'));
      await _pumpSampaiAnimasiSelesai(tester);

      expect(google.jumlahAmbil, 1);
      expect(auth.jumlahGoogle, 1);
      expect(auth.peranGoogle, 'GURU');
      expect(ApiClient.role, 'GURU');
      expect(find.byType(DashboardGuru), findsOneWidget);
    },
  );

  testWidgets(
    'Google guru dengan profil belum lengkap membuka Lengkapi Data Guru '
    '(hanya nama dan sekolah) lalu menyimpan tanpa kelas/NISN',
    (tester) async {
      final auth = FakeAuthGateway();
      final google = FakeGoogleAuth(idToken: 'id-token-uji');
      auth.balasanGoogle = {
        'accessToken': 'token-google-guru',
        'user': {
          'id': 'guru-google',
          'nama': 'Bu Guru',
          'email': 'guru@gmail.com',
          'role': 'GURU',
          'sekolah': '',
        },
        'profilLengkap': false,
      };
      auth.balasanProfil = {
        'pesan': 'Profil berhasil diperbarui.',
        'user': {
          'id': 'guru-google',
          'nama': 'Bu Guru',
          'email': 'guru@gmail.com',
          'role': 'GURU',
          'sekolah': 'SD Negeri 1',
        },
      };

      await pumpLayar(tester, GuruRegisterScreen(auth: auth, google: google));
      await tester.tap(find.text('Masuk dengan Google'));
      await _pumpSampaiAnimasiSelesai(tester);

      expect(auth.peranGoogle, 'GURU');
      expect(find.byType(LengkapiProfilScreen), findsOneWidget);
      expect(find.text('Lengkapi Data Guru'), findsOneWidget);
      expect(find.text('Nomor Induk Siswa (NISN)'), findsNothing);
      expect(find.byType(TextField), findsNWidgets(2));

      await tester.enterText(find.byType(TextField).at(1), 'SD Negeri 1');
      await tester.tap(find.text('SIMPAN PROFIL'));
      await _pumpSampaiAnimasiSelesai(tester);

      expect(auth.jumlahProfil, 1);
      expect(auth.permintaanProfil, {
        'nama': 'Bu Guru',
        'sekolah': 'SD Negeri 1',
      });
      expect(find.byType(DashboardGuru), findsOneWidget);
    },
  );

  testWidgets('pesan 403 Google guru tampil jelas apa adanya', (tester) async {
    final auth = FakeAuthGateway();
    final google = FakeGoogleAuth();
    auth.errorGoogle = ApiException(
      403,
      'Akun ini terdaftar sebagai siswa. Masuk lewat halaman siswa.',
      kode: kodePeranTidakCocok,
    );

    await pumpLayar(tester, GuruLoginScreen(auth: auth, google: google));
    await tester.tap(find.text('Masuk dengan Google'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.text('Akun ini terdaftar sebagai siswa. Masuk lewat halaman siswa.'),
      findsOneWidget,
    );
    expect(find.byType(GuruLoginScreen), findsOneWidget);
    expect(find.byType(DashboardGuru), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Google siswa mengirim peran SISWA', (tester) async {
    final auth = FakeAuthGateway();
    final google = FakeGoogleAuth(idToken: 'id-token-uji');
    auth.balasanGoogle = {...auth.balasanGoogle, 'profilLengkap': true};

    await pumpLayar(tester, UserLoginScreen(auth: auth, google: google));
    await tester.tap(find.text('Masuk dengan Google'));
    await _pumpSampaiAnimasiSelesai(tester);

    expect(auth.peranGoogle, 'SISWA');
    expect(find.byType(DashboardSiswaScreen), findsOneWidget);
  });

  testWidgets('daftar guru sukses membuka layar OTP, bukan dashboard', (
    tester,
  ) async {
    final auth = FakeAuthGateway();
    final google = FakeGoogleAuth();

    await pumpLayar(tester, GuruRegisterScreen(auth: auth, google: google));
    expect(find.text('Masuk dengan Google'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Bu Guru');
    await tester.enterText(find.byType(TextField).at(1), 'SD Negeri 1');
    await tester.enterText(find.byType(TextField).at(2), 'guru@contoh.com');
    await tester.enterText(find.byType(TextField).at(3), 'sandiGuru123');
    await tester.tap(find.text('DAFTAR AKUN GURU'));
    await _pumpSampaiAnimasiSelesai(tester);

    expect(auth.jumlahRegisterGuru, 1);
    expect(auth.permintaanRegisterGuru, {
      'nama': 'Bu Guru',
      'email': 'guru@contoh.com',
      'sekolah': 'SD Negeri 1',
      'password': 'sandiGuru123',
    });
    expect(find.byType(OtpVerifikasiScreen), findsOneWidget);
    final otp = tester.widget<OtpVerifikasiScreen>(
      find.byType(OtpVerifikasiScreen),
    );
    expect(otp.email, 'guru@contoh.com');
    expect(otp.peran, 'GURU');
    expect(find.byType(DashboardGuru), findsNothing);
    expect(ApiClient.isLoggedIn, isFalse);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('login guru belum terverifikasi diarahkan ke layar OTP', (
    tester,
  ) async {
    final auth = FakeAuthGateway();
    auth.errorLoginGuru = ApiException(
      403,
      'Email belum diverifikasi. Masukkan kode yang dikirim ke email kamu.',
      kode: kodeEmailBelumVerifikasi,
    );

    await pumpLayar(tester, GuruLoginScreen(auth: auth));
    await tester.enterText(find.byType(TextField).at(0), 'guru@contoh.com');
    await tester.enterText(find.byType(TextField).at(1), 'sandiGuru123');
    await tester.tap(find.text('Masuk Dashboard'));
    await _pumpSampaiAnimasiSelesai(tester);

    expect(auth.jumlahLoginGuru, 1);
    expect(find.byType(OtpVerifikasiScreen), findsOneWidget);
    final otp = tester.widget<OtpVerifikasiScreen>(
      find.byType(OtpVerifikasiScreen),
    );
    expect(otp.email, 'guru@contoh.com');
    expect(otp.peran, 'GURU');
  });

  testWidgets('login siswa 403 EMAIL_BELUM_VERIFIKASI membuka layar OTP', (
    tester,
  ) async {
    final auth = FakeAuthGateway();
    auth.errorLoginSiswa = ApiException(
      403,
      'Email belum diverifikasi. Masukkan kode yang dikirim ke email kamu.',
      kode: kodeEmailBelumVerifikasi,
    );

    await pumpLayar(tester, UserLoginScreen(auth: auth));
    await tester.enterText(find.byType(TextField).at(0), 'siswa@contoh.com');
    await tester.enterText(find.byType(TextField).at(1), 'sandiSiswa123');
    await tester.tap(find.text('MASUK'));
    await _pumpSampaiAnimasiSelesai(tester);

    expect(auth.jumlahLoginSiswa, 1);
    expect(find.byType(OtpVerifikasiScreen), findsOneWidget);
    final otp = tester.widget<OtpVerifikasiScreen>(
      find.byType(OtpVerifikasiScreen),
    );
    expect(otp.email, 'siswa@contoh.com');
    expect(otp.peran, 'SISWA');
  });

  testWidgets('login siswa 403 lain tidak membuka OTP dan tampilkan pesannya', (
    tester,
  ) async {
    final auth = FakeAuthGateway();
    auth.errorLoginSiswa = ApiException(
      403,
      'Akun ini terdaftar sebagai guru. Masuk lewat halaman guru.',
      kode: kodePeranTidakCocok,
    );

    await pumpLayar(tester, UserLoginScreen(auth: auth));
    await tester.enterText(find.byType(TextField).at(0), 'siswa@contoh.com');
    await tester.enterText(find.byType(TextField).at(1), 'sandiSiswa123');
    await tester.tap(find.text('MASUK'));
    await _pumpSampaiAnimasiSelesai(tester);

    expect(auth.jumlahLoginSiswa, 1);
    expect(find.byType(OtpVerifikasiScreen), findsNothing);
    expect(
      find.text('Akun ini terdaftar sebagai guru. Masuk lewat halaman guru.'),
      findsOneWidget,
    );
    expect(find.byType(UserLoginScreen), findsOneWidget);
  });

  testWidgets('login guru 403 lain tidak membuka OTP dan tampilkan pesannya', (
    tester,
  ) async {
    final auth = FakeAuthGateway();
    auth.errorLoginGuru = ApiException(
      403,
      'Akun ini terdaftar sebagai siswa. Masuk lewat halaman siswa.',
      kode: kodePeranTidakCocok,
    );

    await pumpLayar(tester, GuruLoginScreen(auth: auth));
    await tester.enterText(find.byType(TextField).at(0), 'guru@contoh.com');
    await tester.enterText(find.byType(TextField).at(1), 'sandiGuru123');
    await tester.tap(find.text('Masuk Dashboard'));
    await _pumpSampaiAnimasiSelesai(tester);

    expect(auth.jumlahLoginGuru, 1);
    expect(find.byType(OtpVerifikasiScreen), findsNothing);
    expect(
      find.text('Akun ini terdaftar sebagai siswa. Masuk lewat halaman siswa.'),
      findsOneWidget,
    );
    expect(find.byType(GuruLoginScreen), findsOneWidget);
  });

  testWidgets(
    'login siswa 403 tanpa kode dari server lama tetap membuka OTP '
    'bila pesan menyebut belum diverifikasi',
    (tester) async {
      final auth = FakeAuthGateway();
      auth.errorLoginSiswa = ApiException(
        403,
        'Email belum diverifikasi. Masukkan kode yang dikirim ke email kamu.',
      );

      await pumpLayar(tester, UserLoginScreen(auth: auth));
      await tester.enterText(find.byType(TextField).at(0), 'siswa@contoh.com');
      await tester.enterText(find.byType(TextField).at(1), 'sandiSiswa123');
      await tester.tap(find.text('MASUK'));
      await _pumpSampaiAnimasiSelesai(tester);

      expect(find.byType(OtpVerifikasiScreen), findsOneWidget);
    },
  );

  testWidgets('login siswa 429 menampilkan pesan akun terkunci apa adanya', (
    tester,
  ) async {
    final auth = FakeAuthGateway();
    const pesan =
        'Terlalu banyak percobaan masuk. Coba lagi dalam 5 menit.';
    auth.errorLoginSiswa = ApiException(429, pesan);

    await pumpLayar(tester, UserLoginScreen(auth: auth));
    await tester.enterText(find.byType(TextField).at(0), 'siswa@contoh.com');
    await tester.enterText(find.byType(TextField).at(1), 'sandiSiswa123');
    await tester.tap(find.text('MASUK'));
    await _pumpSampaiAnimasiSelesai(tester);

    expect(find.text(pesan), findsOneWidget);
    expect(find.byType(DashboardSiswaScreen), findsNothing);
  });

  testWidgets('login admin 429 menampilkan pesan akun terkunci apa adanya', (
    tester,
  ) async {
    final auth = FakeAuthGateway();
    const pesan =
        'Terlalu banyak percobaan masuk. Coba lagi dalam 5 menit.';
    auth.errorLoginAdmin = ApiException(429, pesan);

    await pumpLayar(tester, AdminLoginScreen(auth: auth));
    await tester.enterText(find.byType(TextField).at(0), 'admin@jafun.test');
    await tester.enterText(find.byType(TextField).at(1), 'sandiAdmin123');
    await tester.tap(find.text('MASUK DASHBOARD'));
    await _pumpSampaiAnimasiSelesai(tester);

    expect(find.text(pesan), findsOneWidget);
    expect(find.byType(AdminDashboardScreen), findsNothing);
  });

  testWidgets('login guru 429 menampilkan pesan akun terkunci apa adanya', (
    tester,
  ) async {
    final auth = FakeAuthGateway();
    const pesan =
        'Terlalu banyak percobaan masuk. Coba lagi dalam 5 menit.';
    auth.errorLoginGuru = ApiException(429, pesan);

    await pumpLayar(tester, GuruLoginScreen(auth: auth));
    await tester.enterText(find.byType(TextField).at(0), 'guru@contoh.com');
    await tester.enterText(find.byType(TextField).at(1), 'sandiGuru123');
    await tester.tap(find.text('Masuk Dashboard'));
    await _pumpSampaiAnimasiSelesai(tester);

    expect(find.text(pesan), findsOneWidget);
    expect(find.byType(DashboardGuru), findsNothing);
  });

  testWidgets('login admin tidak menampilkan tombol Google', (tester) async {
    await pumpLayar(tester, const AdminLoginScreen());

    expect(find.text('Masuk Admin'), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsNothing);
    expect(find.byType(TombolMasukGoogle), findsNothing);
  });

  testWidgets('form lupa sandi menolak email kosong atau tidak valid', (
    tester,
  ) async {
    final auth = FakeAuthGateway();
    await pumpLayar(tester, LupaPasswordScreen(auth: auth));

    await tester.tap(find.text('KIRIM KODE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(auth.jumlahLupa, 0);

    await tester.enterText(find.byType(TextField), 'bukan-email');
    await tester.tap(find.text('KIRIM KODE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Alamat email belum valid.'), findsOneWidget);
    expect(auth.jumlahLupa, 0);
    expect(find.byType(LupaPasswordScreen), findsOneWidget);
  });

  testWidgets(
    'alur lupa -> reset memvalidasi kode/konfirmasi lalu sukses kembali ke login',
    (tester) async {
      final auth = FakeAuthGateway();
      final google = FakeGoogleAuth();

      await pumpLayar(tester, UserLoginScreen(auth: auth, google: google));
      await tester.tap(find.text('Lupa kata sandi?'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'siswa@contoh.com');
      await tester.tap(find.text('KIRIM KODE'));
      await _pumpSampaiAnimasiSelesai(tester);

      expect(auth.jumlahLupa, 1);
      expect(auth.emailLupa, 'siswa@contoh.com');
      expect(find.byType(ResetPasswordScreen), findsOneWidget);
      expect(
        find.text(
          'Jika email terdaftar, kode reset sudah dikirim ke email kamu.',
        ),
        findsOneWidget,
      );

      // Kode bukan 6 digit angka.
      await tester.enterText(find.byType(TextField).at(0), '12ab');
      await tester.enterText(find.byType(TextField).at(1), 'rahasia123');
      await tester.enterText(find.byType(TextField).at(2), 'rahasia123');
      await tester.tap(find.text('RESET KATA SANDI'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Kode reset harus 6 digit angka.'), findsOneWidget);
      expect(auth.jumlahReset, 0);

      // Kata sandi terlalu pendek.
      await tester.enterText(find.byType(TextField).at(0), '123456');
      await tester.enterText(find.byType(TextField).at(1), '123');
      await tester.enterText(find.byType(TextField).at(2), '123');
      await tester.tap(find.text('RESET KATA SANDI'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Kata sandi minimal 6 karakter.'), findsOneWidget);
      expect(auth.jumlahReset, 0);

      // Konfirmasi tidak cocok.
      await tester.enterText(find.byType(TextField).at(1), 'rahasia123');
      await tester.enterText(find.byType(TextField).at(2), 'rahasia124');
      await tester.tap(find.text('RESET KATA SANDI'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Konfirmasi kata sandi tidak cocok.'), findsOneWidget);
      expect(auth.jumlahReset, 0);

      // Konfirmasi cocok -> sukses.
      await tester.enterText(find.byType(TextField).at(2), 'rahasia123');
      await tester.tap(find.text('RESET KATA SANDI'));
      await _pumpSampaiAnimasiSelesai(tester);

      expect(auth.jumlahReset, 1);
      expect(auth.permintaanReset, {
        'email': 'siswa@contoh.com',
        'kode': '123456',
        'passwordBaru': 'rahasia123',
      });
      expect(find.byType(UserLoginScreen), findsOneWidget);
      expect(find.text('Kata sandi berhasil direset.'), findsOneWidget);

      // Biarkan SnackBar/animasi selesai agar tidak ada timer menggantung.
      await tester.pump(const Duration(seconds: 5));
    },
  );

  testWidgets('reset password: tombol kirim ulang terkunci 60 detik', (
    tester,
  ) async {
    final auth = FakeAuthGateway();
    await pumpLayar(
      tester,
      ResetPasswordScreen(email: 'siswa@contoh.com', auth: auth),
    );

    expect(find.text('Kirim ulang dalam 60 dtk'), findsOneWidget);
    final tombolTerkunci = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Kirim ulang dalam 60 dtk'),
    );
    expect(tombolTerkunci.onPressed, isNull);

    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(find.text('Kirim Ulang Kode'), findsOneWidget);
    await tester.tap(find.text('Kirim Ulang Kode'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(auth.jumlahLupa, 1);
    expect(auth.emailLupa, 'siswa@contoh.com');
    expect(find.text('Kirim ulang dalam 60 dtk'), findsOneWidget);

    // Lepas layar agar timer hitung mundur dibatalkan di dispose.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'tombol Google tanpa konfigurasi menampilkan pesan, tanpa crash',
    (tester) async {
      final auth = FakeAuthGateway();
      final google = FakeGoogleAuth(terkonfigurasi: false);

      await pumpLayar(
        tester,
        Scaffold(
          body: Center(
            child: TombolMasukGoogle(auth: auth, google: google),
          ),
        ),
      );

      await tester.tap(find.text('Masuk dengan Google'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Masuk Google belum dikonfigurasi'), findsOneWidget);
      expect(google.jumlahAmbil, 0);
      expect(auth.jumlahGoogle, 0);
    },
  );

  testWidgets('batal memilih akun Google bukan error', (tester) async {
    final auth = FakeAuthGateway();
    final google = FakeGoogleAuth(idToken: null);

    await pumpLayar(
      tester,
      Scaffold(
        body: Center(
          child: TombolMasukGoogle(auth: auth, google: google),
        ),
      ),
    );

    await tester.tap(find.text('Masuk dengan Google'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(google.jumlahAmbil, 1);
    expect(auth.jumlahGoogle, 0);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(TombolMasukGoogle), findsOneWidget);
  });

  testWidgets(
    'Google sukses dengan profil belum lengkap membuka LengkapiProfilScreen',
    (tester) async {
      final auth = FakeAuthGateway();
      final google = FakeGoogleAuth(idToken: 'id-token-uji');

      await pumpLayar(tester, UserLoginScreen(auth: auth, google: google));
      await tester.tap(find.text('Masuk dengan Google'));
      await _pumpSampaiAnimasiSelesai(tester);

      expect(google.jumlahAmbil, 1);
      expect(auth.jumlahGoogle, 1);
      expect(auth.idTokenGoogle, 'id-token-uji');
      expect(ApiClient.isLoggedIn, isTrue);
      expect(ApiClient.token, 'token-google');
      expect(ApiClient.role, 'SISWA');
      expect(find.byType(LengkapiProfilScreen), findsOneWidget);
      expect(find.text('Lengkapi Data Siswa'), findsOneWidget);

      // NISN duplikat dari backend ditampilkan sebagai pesan yang jelas.
      auth.errorProfil = ApiException(409, 'NISN sudah terdaftar');
      await tester.enterText(find.byType(TextField).at(1), 'SD Negeri 1');
      await tester.enterText(find.byType(TextField).at(2), '0012345678');
      await tester.tap(find.text('SIMPAN PROFIL'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(auth.jumlahProfil, 1);
      expect(auth.permintaanProfil, {
        'nama': 'Siswa Google',
        'sekolah': 'SD Negeri 1',
        'kelas': 'Umum',
        'nisn': '0012345678',
      });
      expect(find.text('NISN sudah terdaftar'), findsOneWidget);
      expect(find.byType(LengkapiProfilScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Google sukses dengan profil lengkap langsung ke dashboard siswa',
    (tester) async {
      final auth = FakeAuthGateway();
      auth.balasanGoogle = {
        ...auth.balasanGoogle,
        'profilLengkap': true,
        'user': {
          'id': 'u-google',
          'nama': 'Siswa Google',
          'email': 'siswa@gmail.com',
          'role': 'SISWA',
          'sekolah': 'SD Negeri 1',
          'kelas': 'Kelas 4 SD',
          'nisn': '0012345678',
        },
      };
      final google = FakeGoogleAuth(idToken: 'id-token-uji');

      await pumpLayar(tester, UserLoginScreen(auth: auth, google: google));
      await tester.tap(find.text('Masuk dengan Google'));
      await _pumpSampaiAnimasiSelesai(tester);

      expect(auth.peranGoogle, 'SISWA');
      expect(find.byType(DashboardSiswaScreen), findsOneWidget);
      expect(find.byType(LengkapiProfilScreen), findsNothing);
      expect(ApiClient.isLoggedIn, isTrue);
      await tester.pump(const Duration(milliseconds: 100));
    },
  );

  testWidgets('LengkapiProfilScreen menolak isian wajib yang kosong', (
    tester,
  ) async {
    final auth = FakeAuthGateway();
    await pumpLayar(
      tester,
      LengkapiProfilScreen(
        user: const {'nama': '', 'email': 'siswa@gmail.com', 'role': 'SISWA'},
        auth: auth,
      ),
    );

    await tester.tap(find.text('SIMPAN PROFIL'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Nama, sekolah, dan NISN wajib diisi.'), findsOneWidget);
    expect(auth.jumlahProfil, 0);
  });
}
