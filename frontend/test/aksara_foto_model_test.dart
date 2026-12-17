// Uji ujung-ke-ujung: goresan contoh -> foto sintetis (kertas, bayangan,
// noise, blur, tepi gelap) -> pipeline foto -> model LiteRT.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:aksara_ceria/services/aksara_foto.dart';
import 'package:aksara_ceria/services/aksara_ke_latin.dart';
import 'package:aksara_ceria/services/aksara_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

const int _lebarTensor = 320;
const int _tinggiTensor = 64;

List<List<List<double>>> _bacaGoresan(dynamic data) {
  return (data as List<dynamic>).map((garis) {
    return (garis as List<dynamic>).map((titik) {
      final p = titik as List<dynamic>;
      return [(p[0] as num).toDouble(), (p[1] as num).toDouble()];
    }).toList();
  }).toList();
}

img.Image _renderFoto(
  List<List<List<double>>> goresan, {
  required bool tepiGelap,
  required int seed,
}) {
  const w = 1000;
  const h = 750;
  var xmin = double.infinity;
  var ymin = double.infinity;
  var xmax = double.negativeInfinity;
  var ymax = double.negativeInfinity;
  for (final garis in goresan) {
    for (final p in garis) {
      if (p[0] < xmin) xmin = p[0];
      if (p[0] > xmax) xmax = p[0];
      if (p[1] < ymin) ymin = p[1];
      if (p[1] > ymax) ymax = p[1];
    }
  }
  final gw = math.max(xmax - xmin, 1.0);
  final gh = math.max(ymax - ymin, 1.0);
  final skala = math.min(240.0 / gh, 820.0 / gw);
  final offsetX = (w - gw * skala) / 2 - xmin * skala;
  final offsetY = (h - gh * skala) / 2 - ymin * skala;

  final gambar = img.Image(width: w, height: h);
  img.fill(gambar, color: img.ColorRgb8(236, 236, 236));
  final tinta = img.ColorRgb8(48, 48, 48);
  for (final garis in goresan) {
    if (garis.isEmpty) continue;
    if (garis.length == 1) {
      final p = garis.first;
      img.fillCircle(
        gambar,
        x: (p[0] * skala + offsetX).round(),
        y: (p[1] * skala + offsetY).round(),
        radius: 1,
        color: tinta,
      );
      continue;
    }
    for (var i = 1; i < garis.length; i++) {
      final a = garis[i - 1];
      final b = garis[i];
      img.drawLine(
        gambar,
        x1: (a[0] * skala + offsetX).round(),
        y1: (a[1] * skala + offsetY).round(),
        x2: (b[0] * skala + offsetX).round(),
        y2: (b[1] * skala + offsetY).round(),
        color: tinta,
        thickness: 2,
        antialias: true,
      );
    }
  }

  // Gradien bayangan miring + bayangan lembut.
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final p = gambar.getPixel(x, y);
      final lum = p.r * 0.299 + p.g * 0.587 + p.b * 0.114;
      final gradien = 0.80 + 0.26 * ((x / w) * 0.6 + (y / h) * 0.4);
      final dx = (x - w * 0.3) / (w * 0.45);
      final dy = (y - h * 0.75) / (h * 0.4);
      final bayangan = 1.0 - 0.10 * math.exp(-(dx * dx + dy * dy));
      final v = (lum * gradien * bayangan).clamp(0, 255).round();
      gambar.setPixelRgb(x, y, v, v, v);
    }
  }

  // Sedikit blur.
  var hasil = img.gaussianBlur(gambar, radius: 1);

  // Noise Gaussian.
  final acak = math.Random(seed);
  for (var y = 0; y < hasil.height; y++) {
    for (var x = 0; x < hasil.width; x++) {
      final p = hasil.getPixel(x, y);
      final u1 = math.max(acak.nextDouble(), 1e-9);
      final u2 = acak.nextDouble();
      final z = math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
      final v = (p.r + z * 4.5).clamp(0, 255).round();
      hasil.setPixelRgb(x, y, v, v, v);
    }
  }

  // Variasi dengan tepi gelap di pinggir foto.
  if (tepiGelap) {
    const tepi = 24;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (x < tepi || x >= w - tepi || y < tepi || y >= h - tepi) {
          final p = hasil.getPixel(x, y);
          final v = (p.r * 0.30).clamp(0, 255).round();
          hasil.setPixelRgb(x, y, v, v, v);
        }
      }
    }
  }
  return hasil;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('foto sintetis dari contoh goresan terbaca model', () async {
    final mentah = jsonDecode(
      File('test/data/contoh_goresan.json').readAsStringSync(),
    ) as List<dynamic>;
    final folderFoto = Directory(
      '${Directory.systemTemp.path}/jafun_aksara_foto_debug',
    )..createSync(recursive: true);
    final folderPng = Directory('${folderFoto.path}/tensor')
      ..createSync(recursive: true);

    var benarBersih = 0;
    var totalBersih = 0;
    final ringkasan = <String>[];

    for (final variasi in ['bersih', 'tepi_gelap']) {
      final tepiGelap = variasi == 'tepi_gelap';
      var no = 0;
      for (final item in mentah.cast<Map<String, dynamic>>()) {
        no++;
        final kata = item['kata'] as String;
        final aksaraAsli = item['aksara'] as String;
        final goresan = _bacaGoresan(item['goresan']);
        final foto = _renderFoto(
          goresan,
          tepiGelap: tepiGelap,
          seed: 1000 + no + (tepiGelap ? 500 : 0),
        );
        final pathFoto = '${folderFoto.path}/${variasi}_${kata}_foto.jpg';
        File(pathFoto).writeAsBytesSync(img.encodeJpg(foto, quality: 92));

        final pra = await prosesFotoKeTensor(
          pathFoto,
          tinggi: _tinggiTensor,
          lebar: _lebarTensor,
        );
        await simpanTensorKePng(
          pra.tensor,
          _tinggiTensor,
          _lebarTensor,
          '${folderPng.path}/${variasi}_$kata.png',
        );

        final hasil = await AksaraModel.instance.bacaFoto(pathFoto);
        final latin = AksaraKeLatin.bacaUtama(hasil.aksara);
        final benar =
            hasil.aksara == aksaraAsli ||
            latin.toLowerCase() == kata.toLowerCase();
        if (variasi == 'bersih') {
          totalBersih++;
          if (benar) benarBersih++;
        }
        final baris =
            '$variasi $kata: terdeteksi=${pra.terdeteksi} '
            'tinta=${pra.jumlahPikselTinta} '
            'lebar=${pra.lebarGoresanFoto.toStringAsFixed(2)}->'
            '${pra.lebarGoresanTerskala.toStringAsFixed(2)} '
            'dilasi=${pra.iterasiDilasi} '
            'baca="${hasil.aksara}" latin="$latin" '
            'yakin=${hasil.keyakinan.toStringAsFixed(3)} '
            'benar=$benar';
        ringkasan.add(baris);
        // ignore: avoid_print
        print(baris);
        expect(pra.terdeteksi, isTrue, reason: '$variasi $kata');
        expect(pra.tensor.length, _tinggiTensor * _lebarTensor);
      }
    }

    // ignore: avoid_print
    print('Ringkasan bersih: $benarBersih/$totalBersih benar');
    // ignore: avoid_print
    print('Debug foto/tensor: ${folderFoto.path}');
    expect(
      benarBersih,
      greaterThanOrEqualTo(3),
      reason:
          'Target minimal 3 dari 4 contoh bersih terbaca benar.\n'
          '${ringkasan.join('\n')}',
    );
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('foto kosong melalui model -> tidak terdeteksi tanpa error', () async {
    final gambar = img.Image(width: 500, height: 400);
    for (var y = 0; y < gambar.height; y++) {
      for (var x = 0; x < gambar.width; x++) {
        final v = (220 - 15 * y / gambar.height).round();
        gambar.setPixelRgb(x, y, v, v, v);
      }
    }
    final dir = Directory.systemTemp.createTempSync('jafun_model_kosong_');
    final path = '${dir.path}/kosong.jpg';
    File(path).writeAsBytesSync(img.encodeJpg(gambar, quality: 92));
    final hasil = await AksaraModel.instance.bacaFoto(path);
    expect(hasil.aksara, isEmpty);
    expect(hasil.keyakinan, 0);
    dir.deleteSync(recursive: true);
  });
}
