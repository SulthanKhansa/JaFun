import 'package:aksara_ceria/screens/dashboard/pages/game/game_data.dart';
import 'package:aksara_ceria/screens/dashboard/pages/game/tulisaksara.dart';
import 'package:aksara_ceria/services/aksara_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

const _setTes = SetGame(
  id: 'set-tes',
  judul: 'Set Tes',
  kartu: [KartuGame(depan: 'ꦏ', belakang: 'ka')],
);

Finder get _kanvas => find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is DrawingPainter,
);

/// Gambar satu goresan pendek di tengah kanvas.
Future<void> _gambarGoresan(WidgetTester tester) async {
  final rect = tester.getRect(_kanvas);
  final gesture = await tester.startGesture(rect.center - const Offset(40, 20));
  for (var i = 0; i < 10; i++) {
    await gesture.moveBy(const Offset(8, 5));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
  await tester.pump();
}

Future<void> _periksaDenganHasil(
  WidgetTester tester,
  HasilAksara hasil,
) async {
  final pembaca = FakePembacaAksara(hasil: hasil);
  await pumpLayar(
    tester,
    TulisAksaraPage(
      modeSmartBoard: true,
      set: _setTes,
      pembaca: pembaca,
    ),
    ukuran: const Size(500, 1100),
  );

  expect(_kanvas, findsOneWidget);
  await _gambarGoresan(tester);

  await tester.tap(find.text('Koreksi Tulisan'));
  await tester.pump();
  await tester.pumpAndSettle();

  expect(pembaca.jumlahBaca, 1);
  expect(pembaca.goresanTerakhir, isNotNull);
  expect(pembaca.goresanTerakhir!.expand((garis) => garis), isNotEmpty);
}

void main() {
  setUp(siapkanWidgetTest);

  testWidgets('mode Smart Board: kartu soal tampil dan tombol koreksi tersedia', (
    tester,
  ) async {
    final pembaca = FakePembacaAksara();
    await pumpLayar(
      tester,
      TulisAksaraPage(
        modeSmartBoard: true,
        set: _setTes,
        pembaca: pembaca,
      ),
      ukuran: const Size(500, 1100),
    );

    expect(find.text('Tulislah aksara ini di layar:'), findsOneWidget);
    expect(find.text('ꦏ'), findsOneWidget);
    expect(find.text('dibaca: ka'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);
    expect(find.text('Koreksi Tulisan'), findsOneWidget);
    expect(_kanvas, findsOneWidget);
  });

  testWidgets('koreksi tanpa goresan menampilkan pesan dan tidak memanggil model', (
    tester,
  ) async {
    final pembaca = FakePembacaAksara();
    await pumpLayar(
      tester,
      TulisAksaraPage(
        modeSmartBoard: true,
        set: _setTes,
        pembaca: pembaca,
      ),
      ukuran: const Size(500, 1100),
    );

    await tester.tap(find.text('Koreksi Tulisan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Tulis dulu aksaranya di papan!'), findsOneWidget);
    expect(pembaca.jumlahBaca, 0);
  });

  testWidgets('goresan di kanvas tergambar dan dikirim ke pembaca saat dikoreksi', (
    tester,
  ) async {
    final pembaca = FakePembacaAksara(
      hasil: const HasilAksara(aksara: 'ꦏ', keyakinan: 0.9),
    );
    await pumpLayar(
      tester,
      TulisAksaraPage(
        modeSmartBoard: true,
        set: _setTes,
        pembaca: pembaca,
      ),
      ukuran: const Size(500, 1100),
    );

    await _gambarGoresan(tester);

    final painter =
        tester.widget<CustomPaint>(_kanvas).painter! as DrawingPainter;
    expect(painter.lines, isNotEmpty);
    expect(
      painter.lines.first.points.length,
      greaterThan(1),
      reason: 'gesture pan harus menghasilkan beberapa titik goresan',
    );
    expect(pembaca.jumlahBaca, 0, reason: 'model baru dipanggil saat dikoreksi');

    await tester.tap(find.text('Koreksi Tulisan'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(pembaca.jumlahBaca, 1);
    expect(pembaca.goresanTerakhir, isNotNull);
    expect(pembaca.goresanTerakhir!.expand((garis) => garis), isNotEmpty);
  });

  testWidgets('mode biasa: tombol Periksa tanpa foto menampilkan pesan', (
    tester,
  ) async {
    final pembaca = FakePembacaAksara();
    await pumpLayar(
      tester,
      TulisAksaraPage(set: _setTes, pembaca: pembaca),
      ukuran: const Size(500, 1100),
    );

    expect(find.text('Periksa'), findsOneWidget);
    expect(find.text('Ambil Foto'), findsOneWidget);

    await tester.tap(find.text('Periksa'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Ambil atau pilih foto tulisanmu dulu.'), findsOneWidget);
    expect(pembaca.jumlahBaca, 0);
  });

  testWidgets('hasil benar menampilkan "Tulisanmu cocok"', (tester) async {
    await _periksaDenganHasil(
      tester,
      const HasilAksara(aksara: 'ꦏ', keyakinan: 0.9),
    );

    expect(find.textContaining('Tulisanmu cocok'), findsOneWidget);
    expect(find.text('Model membaca:'), findsOneWidget);
    expect(find.text('"ka"'), findsOneWidget);
    expect(find.textContaining('Keyakinan model 90%'), findsOneWidget);
    expect(find.textContaining('kurang yakin'), findsNothing);
    expect(find.text('Siswa Berikutnya'), findsOneWidget);
  });

  testWidgets('hasil salah menampilkan pesan belum cocok dan tombol coba lagi', (
    tester,
  ) async {
    await _periksaDenganHasil(
      tester,
      const HasilAksara(aksara: 'ꦤ', keyakinan: 0.9),
    );

    expect(find.text('Belum cocok dengan soal'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.textContaining('Tulisanmu cocok'), findsNothing);
    expect(find.text('"na"'), findsOneWidget);
  });

  testWidgets('keyakinan di bawah 0,5 menampilkan keterangan kurang yakin', (
    tester,
  ) async {
    await _periksaDenganHasil(
      tester,
      const HasilAksara(aksara: 'ꦏ', keyakinan: 0.3),
    );

    expect(find.textContaining('Tulisanmu cocok'), findsOneWidget);
    expect(
      find.textContaining('Keyakinan model 30% (kurang yakin)'),
      findsOneWidget,
    );
  });
}
