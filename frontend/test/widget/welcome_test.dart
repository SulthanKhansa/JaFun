import 'package:aksara_ceria/screens/auth/login/userlogin.dart';
import 'package:aksara_ceria/screens/auth/register/userregister.dart';
import 'package:aksara_ceria/screens/welcome/welcome.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  setUp(siapkanWidgetTest);

  testWidgets('WelcomeScreen menampilkan judul, tombol, dan menu utama', (
    tester,
  ) async {
    await pumpLayar(tester, const WelcomeScreen());

    expect(find.text('JaFun'), findsOneWidget);
    expect(find.textContaining('Belajar Aksara Jawa'), findsOneWidget);
    expect(find.text('Dengarkan Pelafalan'), findsOneWidget);
    expect(find.text('MASUK AKUN'), findsOneWidget);
    expect(find.text('DAFTAR AKUN BARU'), findsOneWidget);
    expect(find.text('Portal Guru'), findsOneWidget);
    expect(find.text('Masuk Admin'), findsOneWidget);
  });

  testWidgets('tombol MASUK AKUN membuka halaman login siswa', (tester) async {
    await pumpLayar(tester, const WelcomeScreen());

    await tester.tap(find.text('MASUK AKUN'));
    await tester.pumpAndSettle();

    expect(find.byType(UserLoginScreen), findsOneWidget);
    expect(find.text('Masuk Siswa'), findsOneWidget);
    expect(find.text('Selamat Datang Kembali'), findsOneWidget);
  });

  testWidgets('tombol DAFTAR AKUN BARU membuka halaman pendaftaran siswa', (
    tester,
  ) async {
    await pumpLayar(tester, const WelcomeScreen());

    await tester.tap(find.text('DAFTAR AKUN BARU'));
    await tester.pumpAndSettle();

    expect(find.byType(UserRegisterScreen), findsOneWidget);
    expect(find.text('Daftar Akun Baru'), findsOneWidget);
    expect(find.text('DAFTAR SEKARANG'), findsOneWidget);
  });

  testWidgets('tombol Dengarkan Pelafalan menampilkan SnackBar', (
    tester,
  ) async {
    await pumpLayar(tester, const WelcomeScreen());

    await tester.tap(find.text('Dengarkan Pelafalan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Sugeng Rawuh ing JaFun'), findsOneWidget);
  });
}
