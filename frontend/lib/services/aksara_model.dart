// Model pembaca tulisan tangan aksara Jawa (CRNN + CTC) yang berjalan di
// perangkat memakai LiteRT/TFLite.
//
// Ukuran input, jumlah langkah waktu, dan daftar karakter dibaca dari
// assets/model/crnn_meta.json supaya model bisa diganti tanpa mengubah kode.

import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_litert/flutter_litert.dart';

import 'aksara_foto.dart';
import 'aksara_preprocess.dart';

class HasilAksara {
  /// String aksara Jawa hasil decode CTC.
  final String aksara;

  /// Rata-rata probabilitas maksimum pada langkah non-blank (0..1).
  final double keyakinan;

  const HasilAksara({required this.aksara, required this.keyakinan});

  bool get kosong => aksara.isEmpty;

  @override
  String toString() =>
      'HasilAksara(aksara: $aksara, keyakinan: ${keyakinan.toStringAsFixed(3)})';
}

/// Antarmuka pembaca aksara. Implementasi bawaan adalah [AksaraModel];
/// antarmuka ini memungkinkan tes mengganti model dengan pembaca palsu.
abstract class PembacaAksara {
  /// Membaca satu kata dari goresan kanvas.
  Future<HasilAksara> baca(List<List<Offset>> goresan);

  /// Membaca satu kata dari foto tulisan tangan. Area [crop] memakai koordinat
  /// ternormalisasi 0..1 terhadap foto; bawaan seluruh foto.
  Future<HasilAksara> bacaFoto(
    String path, {
    Rect crop = const Rect.fromLTWH(0, 0, 1, 1),
  });
}

class AksaraModel implements PembacaAksara {
  AksaraModel._();

  static final AksaraModel instance = AksaraModel._();

  static const String _pathMeta = 'assets/model/crnn_meta.json';
  static const String _pathModel = 'assets/model/crnn_aksara.tflite';

  Future<_MetaModel>? _meta;
  Future<Uint8List>? _model;

  Future<_MetaModel> _muatMeta() async {
    final teks = await rootBundle.loadString(_pathMeta);
    final json = jsonDecode(teks) as Map<String, dynamic>;
    return _MetaModel(
      chars: (json['chars'] as List<dynamic>).cast<String>(),
      blank: (json['blank'] as num?)?.toInt() ?? 0,
      tinggi: (json['tinggi'] as num).toInt(),
      lebar: (json['lebar'] as num).toInt(),
      langkahWaktu: (json['langkah_waktu'] as num).toInt(),
    );
  }

  Future<Uint8List> _muatModel() async {
    final data = await rootBundle.load(_pathModel);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  /// Membaca satu kata dari goresan kanvas.
  @override
  Future<HasilAksara> baca(List<List<Offset>> goresan) async {
    // Offset berasal dari dart:ui lewat package:flutter/painting.
    if (goresan.every((garis) => garis.isEmpty)) {
      return const HasilAksara(aksara: '', keyakinan: 0);
    }

    _meta ??= _muatMeta();

    final meta = await _meta!;
    final tensor = await renderGoresanKeTensor(
      goresan,
      tinggi: meta.tinggi,
      lebar: meta.lebar,
    );
    return _jalankanInferensi(tensor, meta);
  }

  /// Membaca satu kata dari foto tulisan tangan. Area [crop] memakai koordinat
  /// ternormalisasi 0..1 terhadap foto; bawaan seluruh foto.
  @override
  Future<HasilAksara> bacaFoto(
    String path, {
    Rect crop = const Rect.fromLTWH(0, 0, 1, 1),
  }) async {
    _meta ??= _muatMeta();

    final meta = await _meta!;
    final hasilFoto = await prosesFotoKeTensor(
      path,
      crop: crop,
      tinggi: meta.tinggi,
      lebar: meta.lebar,
    );
    if (!hasilFoto.terdeteksi) {
      return const HasilAksara(aksara: '', keyakinan: 0);
    }
    return _jalankanInferensi(hasilFoto.tensor, meta);
  }

  Future<HasilAksara> _jalankanInferensi(
    Float32List tensor,
    _MetaModel meta,
  ) async {
    _model ??= _muatModel();
    final bytes = await _model!;

    final data = _DataInferensi(
      model: bytes,
      tensor: tensor,
      chars: List<String>.from(meta.chars),
      blank: meta.blank,
      langkahWaktu: meta.langkahWaktu,
    );

    // Jalankan di isolate agar UI tidak tersendat. Bila isolate tidak
    // tersedia/gagal (mis. platform web), jalankan di isolate utama.
    if (!kIsWeb) {
      try {
        return await Isolate.run(() => _inferensi(data));
      } catch (_) {
        // jatuh ke jalur utama di bawah
      }
    }
    return _inferensi(data);
  }
}

class _MetaModel {
  final List<String> chars;
  final int blank;
  final int tinggi;
  final int lebar;
  final int langkahWaktu;

  const _MetaModel({
    required this.chars,
    required this.blank,
    required this.tinggi,
    required this.lebar,
    required this.langkahWaktu,
  });
}

class _DataInferensi {
  final Uint8List model;
  final Float32List tensor;
  final List<String> chars;
  final int blank;
  final int langkahWaktu;

  const _DataInferensi({
    required this.model,
    required this.tensor,
    required this.chars,
    required this.blank,
    required this.langkahWaktu,
  });
}

/// Dijalankan di isolate terpisah (atau langsung di web).
HasilAksara _inferensi(_DataInferensi data) {
  final interpreter = Interpreter.fromBuffer(data.model);
  try {
    final tensorInput = interpreter.getInputTensor(0);
    final jumlahInput = tensorInput.shape.fold<int>(1, (a, b) => a * b);
    if (jumlahInput != data.tensor.length) {
      throw StateError(
        'Ukuran input model ($jumlahInput) tidak sama dengan tensor '
        '(${data.tensor.length}).',
      );
    }

    final tensorOutput = interpreter.getOutputTensor(0);
    final bentuk = tensorOutput.shape;
    final langkah = bentuk.length >= 3
        ? bentuk[bentuk.length - 2]
        : data.langkahWaktu;
    final kelas = bentuk.isNotEmpty
        ? bentuk.last
        : data.chars.length + data.blank + 1;

    final output = Float32List(langkah * kelas);
    interpreter.run(data.tensor, output);

    final teks = StringBuffer();
    var sebelumnya = -1;
    var totalKeyakinan = 0.0;
    var jumlahKeyakinan = 0;

    for (var t = 0; t < langkah; t++) {
      final awal = t * kelas;
      var indeksTerbaik = 0;
      var probTerbaik = output[awal];
      for (var c = 1; c < kelas; c++) {
        final p = output[awal + c];
        if (p > probTerbaik) {
          probTerbaik = p;
          indeksTerbaik = c;
        }
      }

      if (indeksTerbaik != data.blank) {
        totalKeyakinan += probTerbaik;
        jumlahKeyakinan++;
        if (indeksTerbaik != sebelumnya) {
          final posisi = indeksTerbaik - data.blank - 1;
          if (posisi >= 0 && posisi < data.chars.length) {
            teks.write(data.chars[posisi]);
          }
        }
      }
      sebelumnya = indeksTerbaik;
    }

    return HasilAksara(
      aksara: teks.toString(),
      keyakinan: jumlahKeyakinan == 0 ? 0 : totalKeyakinan / jumlahKeyakinan,
    );
  } finally {
    interpreter.close();
  }
}
