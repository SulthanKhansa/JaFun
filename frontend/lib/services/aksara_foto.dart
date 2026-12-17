// Pipeline foto tulisan tangan aksara Jawa -> tensor model CRNN.
//
// Semua pengolahan piksel memakai paket `image` (Dart murni) dan dijalankan
// di isolate agar UI tidak tersendat. Alurnya:
//   foto -> koreksi EXIF + perkecil (maks 1280 px) -> potong area pilihan
//   -> skala abu-abu -> estimasi latar (blur besar) -> tinta = latar - abu
//   -> ambang Otsu + buang komponen kecil + abaikan tepi 3%
//   -> kotak pembatas -> normalisasi ketebalan (dilasi bila perlu)
//   -> sampling bilinear ke tensor [tinggi x lebar] dengan geometri yang
//      sama dengan pra-pemrosesan goresan.
//
// Ukuran tensor tidak ditulis tetap di sini; pemanggil memberikannya dari
// `crnn_meta.json`.

import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart' show Rect;
import 'package:image/image.dart' as img;

/// Hasil pra-pemrosesan satu foto.
class HasilFoto {
  /// Tensor rata sepanjang `tinggi * lebar` (baris demi baris).
  final Float32List tensor;

  /// False bila tidak ada tinta yang cukup untuk dibaca model.
  final bool terdeteksi;

  // Informasi debug/uji.
  final int lebarSumber;
  final int tinggiSumber;
  final int lebarProses;
  final int tinggiProses;
  final int jumlahPikselTinta;
  final double lebarGoresanFoto;
  final double lebarGoresanTerskala;
  final int iterasiDilasi;

  const HasilFoto({
    required this.tensor,
    required this.terdeteksi,
    required this.lebarSumber,
    required this.tinggiSumber,
    required this.lebarProses,
    required this.tinggiProses,
    required this.jumlahPikselTinta,
    required this.lebarGoresanFoto,
    required this.lebarGoresanTerskala,
    required this.iterasiDilasi,
  });
}

/// Foto sumber yang sudah dikoreksi orientasi EXIF-nya dan diperkecil.
class FotoSumber {
  final String path;
  final int lebar;
  final int tinggi;

  const FotoSumber({
    required this.path,
    required this.lebar,
    required this.tinggi,
  });
}

const int _maxSisiFoto = 1280;

Directory _folderKerja() {
  final dir = Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}jafun_aksara_foto',
  );
  if (!dir.existsSync()) dir.createSync(recursive: true);
  return dir;
}

String _pathSementara(String awalan) {
  final cap = DateTime.now().microsecondsSinceEpoch;
  return '${_folderKerja().path}${Platform.pathSeparator}${awalan}_$cap.jpg';
}

/// Mendekode foto, mengoreksi orientasi EXIF, memperkecil sisi terpanjang
/// menjadi maksimal [maxSisi] px, lalu menyimpan JPEG sementara.
Future<FotoSumber> siapkanFotoSumber(
  String path, {
  int maxSisi = _maxSisiFoto,
}) {
  return Isolate.run(() => _siapkanFotoSumberSync(path, maxSisi));
}

FotoSumber _siapkanFotoSumberSync(String path, int maxSisi) {
  final bytes = File(path).readAsBytesSync();
  var gambar = img.decodeImage(bytes);
  if (gambar == null) {
    throw const FormatException('Berkas bukan gambar yang bisa dibaca.');
  }
  gambar = img.bakeOrientation(gambar);

  final sisiTerpanjang = math.max(gambar.width, gambar.height);
  if (sisiTerpanjang > maxSisi && sisiTerpanjang > 0) {
    final rasio = maxSisi / sisiTerpanjang;
    final lebarBaru = math.max(1, (gambar.width * rasio).round());
    final tinggiBaru = math.max(1, (gambar.height * rasio).round());
    gambar = img.copyResize(
      gambar,
      width: lebarBaru,
      height: tinggiBaru,
      interpolation: img.Interpolation.average,
    );
  }

  final keluar = _pathSementara('sumber');
  File(keluar).writeAsBytesSync(img.encodeJpg(gambar, quality: 92));
  return FotoSumber(path: keluar, lebar: gambar.width, tinggi: gambar.height);
}

/// Memotong [crop] (koordinat ternormalisasi 0..1) dari foto sumber dan
/// menyimpannya sebagai JPEG sementara untuk pratinjau di UI.
Future<String> potongFoto(String pathSumber, Rect crop) {
  return Isolate.run(() => _potongFotoSync(pathSumber, crop));
}

String _potongFotoSync(String pathSumber, Rect crop) {
  final bytes = File(pathSumber).readAsBytesSync();
  var gambar = img.decodeImage(bytes);
  if (gambar == null) {
    throw const FormatException('Berkas bukan gambar yang bisa dibaca.');
  }
  gambar = img.bakeOrientation(gambar);

  final w = gambar.width;
  final h = gambar.height;
  final kiri = crop.left.clamp(0.0, 1.0);
  final atas = crop.top.clamp(0.0, 1.0);
  final kanan = crop.right.clamp(0.0, 1.0);
  final bawah = crop.bottom.clamp(0.0, 1.0);
  final x0 = (kiri * w).floor().clamp(0, w - 1);
  final y0 = (atas * h).floor().clamp(0, h - 1);
  final x1 = (kanan * w).ceil().clamp(x0 + 1, w);
  final y1 = (bawah * h).ceil().clamp(y0 + 1, h);

  final potongan = img.copyCrop(
    gambar,
    x: x0,
    y: y0,
    width: x1 - x0,
    height: y1 - y0,
  );
  final keluar = _pathSementara('potong');
  File(keluar).writeAsBytesSync(img.encodeJpg(potongan, quality: 92));
  return keluar;
}

/// Menjalankan pipeline foto lengkap di isolate.
Future<HasilFoto> prosesFotoKeTensor(
  String path, {
  Rect crop = const Rect.fromLTWH(0, 0, 1, 1),
  required int tinggi,
  required int lebar,
}) {
  return Isolate.run(
    () => _prosesFotoSync(
      path,
      crop.left,
      crop.top,
      crop.right,
      crop.bottom,
      tinggi,
      lebar,
    ),
  );
}

HasilFoto _prosesFotoSync(
  String path,
  double kiri,
  double atas,
  double kanan,
  double bawah,
  int tinggi,
  int lebar,
) {
  final tensor = Float32List(math.max(0, tinggi * lebar));
  HasilFoto gagal(
    int wSumber,
    int hSumber, [
    int wProses = 0,
    int hProses = 0,
  ]) {
    return HasilFoto(
      tensor: tensor,
      terdeteksi: false,
      lebarSumber: wSumber,
      tinggiSumber: hSumber,
      lebarProses: wProses,
      tinggiProses: hProses,
      jumlahPikselTinta: 0,
      lebarGoresanFoto: 0,
      lebarGoresanTerskala: 0,
      iterasiDilasi: 0,
    );
  }

  final bytes = File(path).readAsBytesSync();
  var gambar = img.decodeImage(bytes);
  if (gambar == null) {
    throw const FormatException('Berkas bukan gambar yang bisa dibaca.');
  }
  gambar = img.bakeOrientation(gambar);

  final wSumber = gambar.width;
  final hSumber = gambar.height;
  if (wSumber <= 0 || hSumber <= 0) return gagal(wSumber, hSumber);

  final kL = kiri.clamp(0.0, 1.0);
  final kA = atas.clamp(0.0, 1.0);
  final kR = kanan.clamp(0.0, 1.0);
  final kB = bawah.clamp(0.0, 1.0);
  if (kR <= kL || kB <= kA) return gagal(wSumber, hSumber);

  final x0 = (kL * wSumber).floor().clamp(0, wSumber - 1);
  final y0 = (kA * hSumber).floor().clamp(0, hSumber - 1);
  final x1 = (kR * wSumber).ceil().clamp(x0 + 1, wSumber);
  final y1 = (kB * hSumber).ceil().clamp(y0 + 1, hSumber);
  final cw = x1 - x0;
  final ch = y1 - y0;
  final jumlah = cw * ch;
  if (jumlah <= 0 || tinggi <= 0 || lebar <= 0) {
    return gagal(wSumber, hSumber, cw, ch);
  }

  // a. Skala abu-abu (luminans) dari area crop.
  final rgb = gambar.getBytes(order: img.ChannelOrder.rgb);
  final abu = Float32List(jumlah);
  for (var y = 0; y < ch; y++) {
    final barisGambar = (y0 + y) * wSumber;
    for (var x = 0; x < cw; x++) {
      final i = (barisGambar + x0 + x) * 3;
      final l =
          (rgb[i] * 299 + rgb[i + 1] * 587 + rgb[i + 2] * 114 + 500) ~/ 1000;
      abu[y * cw + x] = l.toDouble();
    }
  }

  // b. Perkirakan latar dengan blur kotak besar (~1/8 sisi terpendek), lalu
  //    hitung tinta = clamp((latar - abu) / max(latar, eps), 0, 1).
  final radius = math.max(4, (math.min(cw, ch) / 8).round());
  final latar = _boxBlur(abu, cw, ch, radius);
  final tinta = Float32List(jumlah);
  var maksTinta = 0.0;
  final hist = List<int>.filled(256, 0);
  for (var i = 0; i < jumlah; i++) {
    final latarI = latar[i] < 1.0 ? 1.0 : latar[i];
    var nilai = (latarI - abu[i]) / (latarI < 40.0 ? 40.0 : latarI);
    if (nilai < 0) {
      nilai = 0;
    } else if (nilai > 1) {
      nilai = 1;
    }
    tinta[i] = nilai;
    if (nilai > maksTinta) maksTinta = nilai;
    hist[(nilai * 255).round().clamp(0, 255)]++;
  }

  // Kertas hampir polos / kontras terlalu lemah: tidak ada tulisan.
  if (maksTinta < 0.12) {
    return gagal(wSumber, hSumber, cw, ch);
  }

  // c. Ambang Otsu pada tinta + buang tepi 3% + hapus komponen sangat kecil.
  final ambang = _otsu(hist, jumlah);
  final mask = Uint8List(jumlah);
  // Pakai 3% dari sisi terpanjang untuk kedua arah supaya bingkai/bayangan
  // tepi yang tebal di pinggir foto ikut terbuang.
  final margin = math.max(2, (math.max(cw, ch) * 0.03).round());
  final marginX = margin;
  final marginY = margin;
  for (var y = marginY; y < ch - marginY; y++) {
    final dasar = y * cw;
    for (var x = marginX; x < cw - marginX; x++) {
      final i = dasar + x;
      if (tinta[i] * 255 >= ambang && tinta[i] > 0) {
        mask[i] = 1;
      }
    }
  }

  final minArea = math.max(6, (jumlah * 0.000008).round());
  _buangKomponenKecil(mask, cw, ch, minArea);

  var jumlahTinta = 0;
  var xmin = cw;
  var xmax = -1;
  var ymin = ch;
  var ymax = -1;
  for (var y = 0; y < ch; y++) {
    final dasar = y * cw;
    for (var x = 0; x < cw; x++) {
      if (mask[dasar + x] == 0) continue;
      jumlahTinta++;
      if (x < xmin) xmin = x;
      if (x > xmax) xmax = x;
      if (y < ymin) ymin = y;
      if (y > ymax) ymax = y;
    }
  }
  if (jumlahTinta == 0 || xmax < 0 || ymax < 0) {
    return gagal(wSumber, hSumber, cw, ch);
  }

  // d. Geometri kotak pembatas, sama seperti spesifikasi bagian 3.
  final bw = math.max((xmax - xmin + 1).toDouble(), 20.0);
  final bh = math.max((ymax - ymin + 1).toDouble(), 40.0);
  var skala = 44.0 / bh;
  const pad = 8.0;
  if (bw * skala > lebar - 2 * pad) {
    skala = (lebar - 2 * pad) / bw;
  }

  // e. Normalisasi ketebalan goresan.
  var keliling = 0;
  for (var y = ymin; y <= ymax; y++) {
    final dasar = y * cw;
    for (var x = xmin; x <= xmax; x++) {
      if (mask[dasar + x] == 0) continue;
      if (y == 0 || mask[(y - 1) * cw + x] == 0) keliling++;
      if (y == ch - 1 || mask[(y + 1) * cw + x] == 0) keliling++;
      if (x == 0 || mask[dasar + x - 1] == 0) keliling++;
      if (x == cw - 1 || mask[dasar + x + 1] == 0) keliling++;
    }
  }
  final lebarGoresanFoto = keliling == 0 ? 0.0 : 2.0 * jumlahTinta / keliling;
  final lebarTerskala = lebarGoresanFoto * skala;

  var iterasiDilasi = 0;
  if (lebarTerskala > 0 && lebarTerskala < 3.0) {
    final radiusFoto = (3.0 / skala - lebarGoresanFoto) / 2.0;
    iterasiDilasi = radiusFoto.round().clamp(1, 12);
    for (var it = 0; it < iterasiDilasi; it++) {
      _dilasi3x3(mask, cw, ch);
    }
  }

  // Hitung ulang kotak pembatas setelah dilasi agar goresan tidak terpotong.
  if (iterasiDilasi > 0) {
    var xa = cw;
    var xb = -1;
    var ya = ch;
    var yb = -1;
    for (var y = 0; y < ch; y++) {
      final dasar = y * cw;
      for (var x = 0; x < cw; x++) {
        if (mask[dasar + x] == 0) continue;
        if (x < xa) xa = x;
        if (x > xb) xb = x;
        if (y < ya) ya = y;
        if (y > yb) yb = y;
      }
    }
    if (xb < 0 || yb < 0) return gagal(wSumber, hSumber, cw, ch);
    xmin = xa;
    xmax = xb;
    ymin = ya;
    ymax = yb;
  }
  final bwAkhir = math.max((xmax - xmin + 1).toDouble(), 20.0);
  final bhAkhir = math.max((ymax - ymin + 1).toDouble(), 40.0);
  var skalaAkhir = 44.0 / bhAkhir;
  if (bwAkhir * skalaAkhir > lebar - 2 * pad) {
    skalaAkhir = (lebar - 2 * pad) / bwAkhir;
  }

  final offsetX = pad - xmin * skalaAkhir;
  final offsetY = (tinggi - bhAkhir * skalaAkhir) / 2 - ymin * skalaAkhir;

  double ambil(int x, int y) {
    if (x < 0 || x >= cw || y < 0 || y >= ch) return 0;
    return mask[y * cw + x].toDouble();
  }

  // f. Sampling bilinear ke tensor + normalisasi nilai yang sama dengan
  //    pra-pemrosesan goresan.
  for (var ty = 0; ty < tinggi; ty++) {
    final sy = (ty + 0.5 - offsetY) / skalaAkhir - 0.5;
    for (var tx = 0; tx < lebar; tx++) {
      final sx = (tx + 0.5 - offsetX) / skalaAkhir - 0.5;
      if (sx < -1 || sy < -1 || sx > cw || sy > ch) continue;
      final ix = sx.floor();
      final iy = sy.floor();
      final fx = sx - ix;
      final fy = sy - iy;
      final a = ambil(ix, iy);
      final b = ambil(ix + 1, iy);
      final c = ambil(ix, iy + 1);
      final d = ambil(ix + 1, iy + 1);
      final cakupan =
          (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy;
      if (cakupan > 0) {
        tensor[ty * lebar + tx] = math.min(cakupan * 1.3, 1.0) * 0.95;
      }
    }
  }

  return HasilFoto(
    tensor: tensor,
    terdeteksi: true,
    lebarSumber: wSumber,
    tinggiSumber: hSumber,
    lebarProses: cw,
    tinggiProses: ch,
    jumlahPikselTinta: jumlahTinta,
    lebarGoresanFoto: lebarGoresanFoto,
    lebarGoresanTerskala: lebarTerskala,
    iterasiDilasi: iterasiDilasi,
  );
}

/// Blur kotak O(N) dengan penanganan tepi clamp-to-edge.
Float32List _boxBlur(Float32List src, int w, int h, int r) {
  final tmp = Float32List(w * h);
  final out = Float32List(w * h);
  final ukuran = 2 * r + 1;

  for (var y = 0; y < h; y++) {
    final dasar = y * w;
    var jumlah = 0.0;
    for (var k = -r; k <= r; k++) {
      jumlah += src[dasar + k.clamp(0, w - 1)];
    }
    for (var x = 0; x < w; x++) {
      tmp[dasar + x] = jumlah / ukuran;
      jumlah -= src[dasar + (x - r).clamp(0, w - 1)];
      jumlah += src[dasar + (x + r + 1).clamp(0, w - 1)];
    }
  }

  for (var x = 0; x < w; x++) {
    var jumlah = 0.0;
    for (var k = -r; k <= r; k++) {
      jumlah += tmp[k.clamp(0, h - 1) * w + x];
    }
    for (var y = 0; y < h; y++) {
      out[y * w + x] = jumlah / ukuran;
      jumlah -= tmp[(y - r).clamp(0, h - 1) * w + x];
      jumlah += tmp[(y + r + 1).clamp(0, h - 1) * w + x];
    }
  }
  return out;
}

int _otsu(List<int> hist, int total) {
  var jumlahSemua = 0.0;
  for (var i = 0; i < 256; i++) {
    jumlahSemua += i * hist[i];
  }
  var jumlahBelakang = 0.0;
  var beratBelakang = 0;
  var variansMaks = -1.0;
  var ambang = 127;
  for (var t = 0; t < 256; t++) {
    beratBelakang += hist[t];
    if (beratBelakang == 0) continue;
    final beratDepan = total - beratBelakang;
    if (beratDepan == 0) break;
    jumlahBelakang += t * hist[t];
    final rataBelakang = jumlahBelakang / beratBelakang;
    final rataDepan = (jumlahSemua - jumlahBelakang) / beratDepan;
    final selisih = rataBelakang - rataDepan;
    final varians = beratBelakang * beratDepan * selisih * selisih;
    if (varians > variansMaks) {
      variansMaks = varians;
      ambang = t;
    }
  }
  return ambang;
}

/// Menghapus komponen terhubung (4-arah) yang luasnya < [minArea].
/// Nilai mask: 1 = tinta, 0 = latar, 2 = sementara (dikunjungi).
void _buangKomponenKecil(Uint8List mask, int w, int h, int minArea) {
  final tumpukan = <int>[];
  final komponen = <int>[];
  for (var awal = 0; awal < mask.length; awal++) {
    if (mask[awal] != 1) continue;
    tumpukan
      ..clear()
      ..add(awal);
    komponen.clear();
    mask[awal] = 2;
    while (tumpukan.isNotEmpty) {
      final i = tumpukan.removeLast();
      komponen.add(i);
      final x = i % w;
      final y = i ~/ w;
      void cek(int j) {
        if (mask[j] == 1) {
          mask[j] = 2;
          tumpukan.add(j);
        }
      }

      if (x > 0) cek(i - 1);
      if (x < w - 1) cek(i + 1);
      if (y > 0) cek(i - w);
      if (y < h - 1) cek(i + w);
    }
    if (komponen.length < minArea) {
      for (final i in komponen) {
        mask[i] = 0;
      }
    } else {
      for (final i in komponen) {
        mask[i] = 1;
      }
    }
  }
}

/// Dilasi biner 3x3 satu iterasi.
void _dilasi3x3(Uint8List mask, int w, int h) {
  final baru = Uint8List.fromList(mask);
  for (var y = 1; y < h - 1; y++) {
    final dasar = y * w;
    for (var x = 1; x < w - 1; x++) {
      final i = dasar + x;
      if (mask[i] != 0) continue;
      if (mask[i - 1] != 0 ||
          mask[i + 1] != 0 ||
          mask[i - w] != 0 ||
          mask[i + w] != 0 ||
          mask[i - w - 1] != 0 ||
          mask[i - w + 1] != 0 ||
          mask[i + w - 1] != 0 ||
          mask[i + w + 1] != 0) {
        baru[i] = 1;
      }
    }
  }
  mask.setAll(0, baru);
}

/// Menyimpan tensor sebagai PNG 8-bit (tinta terang di latar gelap) untuk
/// pemeriksaan visual saat pengujian.
Future<void> simpanTensorKePng(
  Float32List tensor,
  int tinggi,
  int lebar,
  String path,
) async {
  final gambar = img.Image(width: lebar, height: tinggi, numChannels: 3);
  for (var y = 0; y < tinggi; y++) {
    for (var x = 0; x < lebar; x++) {
      final i = y * lebar + x;
      final nilai = i < tensor.length
          ? (tensor[i] / 0.95 * 255.0).round().clamp(0, 255)
          : 0;
      gambar.setPixelRgb(x, y, nilai, nilai, nilai);
    }
  }
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(img.encodePng(gambar));
}
