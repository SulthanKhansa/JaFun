import 'package:aksara_ceria/screens/auth/login/userlogin.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  setUp(siapkanWidgetTest);

  testWidgets(
    'UserLoginScreen menampilkan form email, kata sandi, dan tombol',
    (tester) async {
      await pumpLayar(tester, const UserLoginScreen());

      expect(find.text('Masuk Siswa'), findsOneWidget);
      expect(find.text('Selamat Datang Kembali'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Kata Sandi'), findsOneWidget);
      expect(find.text('MASUK'), findsOneWidget);

      final kolom = tester
          .widgetList<TextField>(find.byType(TextField))
          .toList();
      expect(kolom, hasLength(2));
      expect(kolom[0].keyboardType, TextInputType.emailAddress);
      expect(kolom[1].obscureText, isTrue);
    },
  );

  testWidgets('submit dengan kolom kosong menampilkan pesan validasi', (
    tester,
  ) async {
    await pumpLayar(tester, const UserLoginScreen());

    await tester.tap(find.text('MASUK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Email dan kata sandi wajib diisi.'), findsOneWidget);
  });

  testWidgets(
    'submit dengan salah satu kolom kosong menampilkan pesan yang sama',
    (tester) async {
      await pumpLayar(tester, const UserLoginScreen());

      await tester.enterText(find.byType(TextField).at(0), 'siswa@contoh.com');
      await tester.tap(find.text('MASUK'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Email dan kata sandi wajib diisi.'), findsOneWidget);
    },
  );

  testWidgets('kolom bisa diisi dan tombol mata mengubah tampilan kata sandi', (
    tester,
  ) async {
    await pumpLayar(tester, const UserLoginScreen());

    await tester.enterText(find.byType(TextField).at(0), 'siswa@contoh.com');
    await tester.enterText(find.byType(TextField).at(1), 'rahasia123');
    await tester.pump();

    expect(find.text('siswa@contoh.com'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).obscureText,
      isTrue,
    );

    await tester.tap(find.byIcon(Icons.visibility_off_rounded));
    await tester.pump();

    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).obscureText,
      isFalse,
    );
    expect(find.byIcon(Icons.visibility_rounded), findsOneWidget);
    expect(find.text('MASUK'), findsOneWidget);
  });
}
