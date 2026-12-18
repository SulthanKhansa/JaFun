// Integration test JaFun: alur Tulis Aksara memakai MODEL NYATA
// (assets/model/crnn_aksara.tflite) tanpa backend/login.
//
// Jalankan di perangkat/emulator:
//   flutter test integration_test -d <id_perangkat>
//
// Tes ini tidak memanggil jaringan dan tidak mengirim skor karena halaman
// memakai modeSmartBoard: true.

import 'dart:convert';

import 'package:aksara_ceria/screens/dashboard/pages/game/tulisaksara.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

Finder get _kanvas => find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is DrawingPainter,
);

bool _mengandungAksaraJawa(String teks) {
  for (final kode in teks.codeUnits) {
    if (kode >= 0xA980 && kode <= 0xA9DF) return true;
  }
  return false;
}

/// Halaman sederhana untuk menguji navigasi buka/kembali tanpa login/backend.
class _HalamanLatihan extends StatelessWidget {
  const _HalamanLatihan();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const TulisAksaraPage(modeSmartBoard: true),
              ),
            );
          },
          child: const Text('Latihan Tulis Aksara'),
        ),
      ),
    );
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('model nyata membaca goresan contoh dari kanvas', (tester) async {
    final mentah = await rootBundle.loadString(
      'test/data/contoh_goresan.json',
    );
    final daftar = (jsonDecode(mentah) as List<dynamic>)
        .map((item) => (item as Map).cast<String, dynamic>())
        .toList();
    expect(daftar, isNotEmpty);

    final contoh = daftar.firstWhere(
      (item) => item['kata'] == 'trampil',
      orElse: () => daftar.first,
    );
    final kata = contoh['kata'] as String;
    final aksaraDiharapkan = contoh['aksara'] as String;
    final goresan = (contoh['goresan'] as List<dynamic>)
        .map(
          (garis) => (garis as List<dynamic>)
              .map(
                (titik) => Offset(
                  ((titik as List<dynamic>)[0] as num).toDouble(),
                  (titik[1] as num).toDouble(),
                ),
              )
              .toList(),
        )
        .where((garis) => garis.isNotEmpty)
        .toList();
    expect(goresan, isNotEmpty, reason: 'contoh $kata harus punya goresan');

    await tester.pumpWidget(
      const MaterialApp(home: TulisAksaraPage(modeSmartBoard: true)),
    );
    await tester.pumpAndSettle();

    // Kartu target dipilih acak oleh halaman; fokus tes ini adalah bacaan model
    // atas goresan contoh, jadi target kartu tidak dijadikan patokan.
    expect(_kanvas, findsOneWidget);
    final rect = tester.getRect(_kanvas);
    expect(rect.width, greaterThan(0));
    expect(rect.height, greaterThan(0));

    // Hitung kotak pembatas goresan lalu sesuaikan ke ukuran kanvas dengan
    // rasio tetap dan sedikit margin agar tidak menyentuh tepi.
    var xmin = double.infinity;
    var ymin = double.infinity;
    var xmax = double.negativeInfinity;
    var ymax = double.negativeInfinity;
    for (final garis in goresan) {
      for (final titik in garis) {
        if (titik.dx < xmin) xmin = titik.dx;
        if (titik.dy < ymin) ymin = titik.dy;
        if (titik.dx > xmax) xmax = titik.dx;
        if (titik.dy > ymax) ymax = titik.dy;
      }
    }
    const margin = 12.0;
    final lebarGoresan = (xmax - xmin).clamp(1.0, double.infinity);
    final tinggiGoresan = (ymax - ymin).clamp(1.0, double.infinity);
    final area = rect.deflate(margin);
    final skala = (area.width / lebarGoresan) < (area.height / tinggiGoresan)
        ? area.width / lebarGoresan
        : area.height / tinggiGoresan;
    final offsetX = area.left + (area.width - lebarGoresan * skala) / 2;
    final offsetY = area.top + (area.height - tinggiGoresan * skala) / 2;

    Offset peta(Offset titik) => Offset(
      offsetX + (titik.dx - xmin) * skala,
      offsetY + (titik.dy - ymin) * skala,
    );

    for (final garis in goresan) {
      final gesture = await tester.startGesture(peta(garis.first));
      for (var i = 1; i < garis.length; i++) {
        await gesture.moveTo(peta(garis[i]));
      }
      await gesture.up();
      await tester.pump();
    }

    final painter =
        tester.widget<CustomPaint>(_kanvas).painter! as DrawingPainter;
    expect(painter.lines, isNotEmpty);

    await tester.tap(find.text('Koreksi Tulisan'));
    await tester.pump();

    // Tunggu inferensi model nyata (isolate + LiteRT) selesai, dengan batas
    // waktu yang longgar untuk perangkat lambat.
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 90),
    );

    // Model harus berjalan: tidak ada pesan gagal model / belum terbaca.
    expect(
      find.textContaining('Model aksara belum bisa dijalankan'),
      findsNothing,
      reason: 'model LiteRT harus bisa dimuat dan dijalankan di perangkat',
    );
    expect(
      find.textContaining('Tulisan belum terbaca'),
      findsNothing,
      reason: 'bacaan model tidak boleh kosong',
    );

    // Bacaan non-kosong ditandai bagian "Model membaca:" di kartu hasil.
    expect(find.text('Model membaca:'), findsOneWidget);

    final teksTampil = tester
        .widgetList<Text>(find.byType(Text))
        .map((widget) => widget.data ?? '')
        .where(_mengandungAksaraJawa)
        .toList();
    expect(
      teksTampil,
      isNotEmpty,
      reason: 'aksara hasil bacaan model harus tampil di layar',
    );

    // Toleransi akurasi: bacaan boleh berbeda dari aksara contoh karena akurasi
    // model dinilai di tes model terpisah. Tes ini hanya gagal bila model tidak
    // berjalan atau hasilnya kosong. Bila persis sama, catat sebagai info.
    if (teksTampil.any((teks) => teks.contains(aksaraDiharapkan))) {
      debugPrint('Bacaan model untuk "$kata" cocok persis: $aksaraDiharapkan');
    } else {
      debugPrint(
        'Bacaan model untuk "$kata" berbeda dari contoh ($aksaraDiharapkan), '
        'tetapi model berjalan dan menghasilkan bacaan non-kosong.',
      );
    }
  });

  testWidgets('dua halaman: buka Tulis Aksara dari tombol lalu kembali', (
    tester,
  ) async {
    // Halaman asli yang menuju Tulis Aksara (Minigame) membutuhkan login dan
    // memanggil backend, jadi alur navigasi diuji dengan halaman tombol lokal.
    await tester.pumpWidget(const MaterialApp(home: _HalamanLatihan()));
    await tester.pumpAndSettle();

    expect(find.text('Latihan Tulis Aksara'), findsOneWidget);
    expect(find.byType(TulisAksaraPage), findsNothing);

    await tester.tap(find.text('Latihan Tulis Aksara'));
    await tester.pumpAndSettle();

    expect(find.byType(TulisAksaraPage), findsOneWidget);
    expect(find.text('Tulis Aksara'), findsOneWidget);
    expect(find.text('Koreksi Tulisan'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(TulisAksaraPage), findsNothing);
    expect(find.text('Latihan Tulis Aksara'), findsOneWidget);
  });
}
