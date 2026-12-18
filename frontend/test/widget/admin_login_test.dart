import 'package:aksara_ceria/screens/admin/admin_login.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  setUp(siapkanWidgetTest);

  testWidgets('AdminLoginScreen menampilkan form login pengelola', (
    tester,
  ) async {
    await pumpLayar(tester, const AdminLoginScreen());

    expect(find.text('Masuk Admin'), findsOneWidget);
    expect(find.text('Panel Pengelola'), findsOneWidget);
    expect(find.text('Email Admin'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.text('MASUK DASHBOARD'), findsOneWidget);

    final kolom = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(kolom, hasLength(2));
    expect(kolom[0].keyboardType, TextInputType.emailAddress);
    expect(kolom[1].obscureText, isTrue);
  });

  testWidgets('submit login admin dengan kolom kosong menampilkan pesan', (
    tester,
  ) async {
    await pumpLayar(tester, const AdminLoginScreen());

    await tester.enterText(find.byType(TextField).at(0), 'admin@jafun.test');
    await tester.tap(find.text('MASUK DASHBOARD'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Email dan kata sandi wajib diisi.'), findsOneWidget);
    expect(find.byType(AdminLoginScreen), findsOneWidget);
  });
}
