import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:aksara_ceria/services/aksara_foto.dart';
import 'package:flutter/painting.dart' show Rect;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('jafun_foto_test_');
  });

  tearDown(() {
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  test('foto kosong -> tidak terdeteksi dan tensor nol', () async {
    final gambar = img.Image(width: 640, height: 480);
    for (var y = 0; y < gambar.height; y++) {
      for (var x = 0; x < gambar.width; x++) {
        final v = (225 - 20 * x / gambar.width).round().clamp(0, 255);
        gambar.setPixelRgb(x, y, v, v, v);
      }
    }
    final path = '${tmp.path}/kosong.jpg';
    File(path).writeAsBytesSync(img.encodeJpg(gambar, quality: 92));

    final hasil = await prosesFotoKeTensor(path, tinggi: 64, lebar: 320);
    expect(hasil.terdeteksi, isFalse);
    expect(hasil.tensor.length, 64 * 320);
    expect(hasil.tensor.every((nilai) => nilai == 0), isTrue);
  });

  test('bentuk tensor tepat tinggi*lebar dan tinta terdeteksi', () async {
    // Gambar garis tebal menyerupai satu coretan pada kertas terang.
    final gambar = img.Image(width: 700, height: 500);
    img.fill(gambar, color: img.ColorRgb8(230, 230, 230));
    img.drawLine(
      gambar,
      x1: 150,
      y1: 260,
      x2: 260,
      y2: 150,
      color: img.ColorRgb8(50, 50, 50),
      thickness: 2,
      antialias: true,
    );
    img.drawLine(
      gambar,
      x1: 260,
      y1: 150,
      x2: 370,
      y2: 260,
      color: img.ColorRgb8(50, 50, 50),
      thickness: 2,
      antialias: true,
    );
    img.drawLine(
      gambar,
      x1: 370,
      y1: 260,
      x2: 520,
      y2: 260,
      color: img.ColorRgb8(50, 50, 50),
      thickness: 2,
      antialias: true,
    );
    final path = '${tmp.path}/garis.jpg';
    File(path).writeAsBytesSync(img.encodeJpg(gambar, quality: 92));

    final hasil = await prosesFotoKeTensor(path, tinggi: 64, lebar: 320);
    expect(hasil.terdeteksi, isTrue);
    expect(hasil.tensor.length, 64 * 320);
    expect(hasil.tensor.reduce(math.max), greaterThan(0.5));
    expect(hasil.jumlahPikselTinta, greaterThan(0));
  });

  test('foto besar + orientasi EXIF diperkecil tanpa memelonjak', () async {
    final gambar = img.Image(width: 3000, height: 2000);
    img.fill(gambar, color: img.ColorRgb8(225, 225, 225));
    img.drawLine(
      gambar,
      x1: 200,
      y1: 1000,
      x2: 2800,
      y2: 1000,
      color: img.ColorRgb8(30, 30, 30),
      thickness: 8,
    );
    // Orientation 6 = perlu diputar 90 derajat.
    gambar.exif.imageIfd.orientation = 6;
    final path = '${tmp.path}/besar.jpg';
    File(path).writeAsBytesSync(img.encodeJpg(gambar, quality: 90));

    final sumber = await siapkanFotoSumber(path, maxSisi: 1280);
    expect(math.max(sumber.lebar, sumber.tinggi), lessThanOrEqualTo(1280));
    // Setelah diputar, gambar asli 3000x2000 menjadi potret.
    expect(sumber.tinggi, greaterThan(sumber.lebar));
    expect(File(sumber.path).existsSync(), isTrue);

    final potongan = await potongFoto(
      sumber.path,
      const Rect.fromLTWH(0.1, 0.1, 0.8, 0.8),
    );
    expect(File(potongan).existsSync(), isTrue);
  });

  test('simpanTensorKePng menulis PNG 64x320', () async {
    final tensor = Float32List(64 * 320);
    tensor[0] = 0.95;
    final path = '${tmp.path}/debug.png';
    await simpanTensorKePng(tensor, 64, 320, path);
    final bytes = File(path).readAsBytesSync();
    expect(bytes.length, greaterThan(8));
    expect(bytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
  });
}
