import 'package:flutter/material.dart';

/// Warna tema per set flashcard, dipilih stabil dari judulnya.
class TemaSet {
  const TemaSet({
    required this.utama,
    required this.gelap,
    required this.lembut,
  });

  final Color utama;
  final Color gelap;
  final Color lembut;
}

const _daftarTema = <TemaSet>[
  TemaSet(
    utama: Color(0xFFE08A00),
    gelap: Color(0xFFC98A00),
    lembut: Color(0xFFFFF0CC),
  ),
  TemaSet(
    utama: Color(0xFF5AA9F0),
    gelap: Color(0xFF2B75B8),
    lembut: Color(0xFFDCEEFF),
  ),
  TemaSet(
    utama: Color(0xFF6BCB77),
    gelap: Color(0xFF3FA34D),
    lembut: Color(0xFFDFF5E2),
  ),
  TemaSet(
    utama: Color(0xFFB388EB),
    gelap: Color(0xFF8B5FC7),
    lembut: Color(0xFFEBDFFA),
  ),
  TemaSet(
    utama: Color(0xFFFF8B73),
    gelap: Color(0xFFD1604A),
    lembut: Color(0xFFFFE4DD),
  ),
];

TemaSet temaSet(String judul) {
  if (judul.isEmpty) return _daftarTema.first;
  final nilai = judul.codeUnits.fold<int>(0, (total, kode) => total + kode);
  return _daftarTema[nilai % _daftarTema.length];
}

String formatUkuran(int byte) {
  if (byte >= 1024 * 1024) {
    return '${(byte / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  if (byte >= 1024) return '${(byte / 1024).round()} KB';
  return '$byte B';
}
