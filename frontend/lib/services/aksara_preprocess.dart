// Pra-pemrosesan goresan kanvas menjadi tensor input model CRNN aksara Jawa.
//
// Kontrak (lihat SPESIFIKASI_MODEL_FLUTTER.md):
//   tensor float32 [1, tinggi, lebar, 1], latar 0, tinta mendekati 1.
//   Kotak pembatas -> tinggi tinta 44 px -> pad 8 -> garis 3 px, anti-aliasing.
//
// Gambar dirender 4x lebih besar lalu diperkecil agar tepi garis mendapat
// cakupan anti-aliasing yang halus, lalu nilai piksel diubah menjadi
// min(cakupan * 1.3, 1) * 0.95.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart' show Offset;

/// Merender [goresan] (tiap goresan = daftar titik) menjadi tensor rata
/// sepanjang `tinggi * lebar` dengan urutan baris demi baris.
///
/// Ukuran diambil dari meta model, bukan ditulis tetap di sini.
Future<Float32List> renderGoresanKeTensor(
  List<List<Offset>> goresan, {
  required int tinggi,
  required int lebar,
}) async {
  final tensor = Float32List(tinggi * lebar);
  if (goresan.isEmpty || tinggi <= 0 || lebar <= 0) return tensor;

  var xmin = double.infinity;
  var ymin = double.infinity;
  var xmax = double.negativeInfinity;
  var ymax = double.negativeInfinity;
  var adaTitik = false;

  for (final garis in goresan) {
    for (final titik in garis) {
      if (!titik.dx.isFinite || !titik.dy.isFinite) continue;
      adaTitik = true;
      if (titik.dx < xmin) xmin = titik.dx;
      if (titik.dy < ymin) ymin = titik.dy;
      if (titik.dx > xmax) xmax = titik.dx;
      if (titik.dy > ymax) ymax = titik.dy;
    }
  }
  if (!adaTitik) return tensor;

  final bw = math.max(xmax - xmin, 20.0);
  final bh = math.max(ymax - ymin, 40.0);

  var skala = 44.0 / bh;
  const pad = 8.0;
  if (bw * skala > lebar - 2 * pad) {
    skala = (lebar - 2 * pad) / bw;
  }

  final offsetX = pad - xmin * skala;
  // Tinta (setinggi bh * skala) dipusatkan vertikal.
  final offsetY = (tinggi - bh * skala) / 2 - ymin * skala;

  const superSample = 4;
  const tebalGaris = 3.0;

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final lebarBesar = (lebar * superSample).toDouble();
  final tinggiBesar = (tinggi * superSample).toDouble();

  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, lebarBesar, tinggiBesar),
    ui.Paint()..color = const ui.Color(0xFF000000),
  );

  final catGaris = ui.Paint()
    ..color = const ui.Color(0xFFFFFFFF)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = tebalGaris * superSample
    ..strokeCap = ui.StrokeCap.round
    ..strokeJoin = ui.StrokeJoin.round
    ..isAntiAlias = true;

  final catTitik = ui.Paint()
    ..color = const ui.Color(0xFFFFFFFF)
    ..style = ui.PaintingStyle.fill
    ..isAntiAlias = true;

  ui.Offset ubah(Offset titik) {
    return ui.Offset(
      (titik.dx * skala + offsetX) * superSample,
      (titik.dy * skala + offsetY) * superSample,
    );
  }

  for (final garis in goresan) {
    final titikValid = garis
        .where((t) => t.dx.isFinite && t.dy.isFinite)
        .toList();
    if (titikValid.isEmpty) continue;

    if (titikValid.length == 1) {
      canvas.drawCircle(
        ubah(titikValid.first),
        tebalGaris * superSample / 2,
        catTitik,
      );
      continue;
    }

    final path = ui.Path()
      ..moveTo(ubah(titikValid.first).dx, ubah(titikValid.first).dy);
    for (var i = 1; i < titikValid.length; i++) {
      final p = ubah(titikValid[i]);
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, catGaris);
  }

  final gambarBesar = await recorder.endRecording().toImage(
    lebar * superSample,
    tinggi * superSample,
  );

  final recorderKecil = ui.PictureRecorder();
  final canvasKecil = ui.Canvas(recorderKecil);
  canvasKecil.drawImageRect(
    gambarBesar,
    ui.Rect.fromLTWH(
      0,
      0,
      gambarBesar.width.toDouble(),
      gambarBesar.height.toDouble(),
    ),
    ui.Rect.fromLTWH(0, 0, lebar.toDouble(), tinggi.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.high,
  );
  gambarBesar.dispose();

  final gambarKecil = await recorderKecil.endRecording().toImage(lebar, tinggi);
  final data = await gambarKecil.toByteData(format: ui.ImageByteFormat.rawRgba);
  gambarKecil.dispose();
  if (data == null) return tensor;

  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  final jumlah = math.min(tinggi * lebar, bytes.length ~/ 4);
  for (var i = 0; i < jumlah; i++) {
    final cakupan = bytes[i * 4] / 255.0;
    final nilai = math.min(cakupan * 1.3, 1.0) * 0.95;
    tensor[i] = nilai;
  }
  return tensor;
}
