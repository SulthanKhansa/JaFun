import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);

/// Panduan singkat pemakaian JaFun untuk siswa.
class PanduanScreen extends StatelessWidget {
  const PanduanScreen({super.key});

  static const _panduan = [
    (
      Icons.menu_book_rounded,
      Color(0xFF1E78D0),
      'Belajar',
      'Buka tab Belajar untuk membaca materi, flashcard, dan kuis aksara Jawa.',
    ),
    (
      Icons.school_rounded,
      Color(0xFF6BCB77),
      'Gabung Kelas',
      'Minta kode 6 karakter dari gurumu, lalu masukkan di tab Kelas untuk bergabung.',
    ),
    (
      Icons.stars_rounded,
      Color(0xFFFFB400),
      'Poin, Level, dan Lencana',
      'Selesaikan materi dan minigame untuk mengumpulkan poin, naik level, dan membuka lencana.',
    ),
    (
      Icons.sports_esports_rounded,
      Color(0xFFFF8B73),
      'Minigame',
      'Latih kemampuan membaca dan menulis aksara lewat permainan seru yang singkat.',
    ),
    (
      Icons.lock_reset_rounded,
      Color(0xFF8E6CCF),
      'Akun dan Kata Sandi',
      'Lupa kata sandi? Ketuk "Lupa kata sandi?" di halaman masuk, lalu ikuti kode yang dikirim ke email.',
    ),
    (
      Icons.login_rounded,
      Color(0xFF0F9D58),
      'Masuk dengan Google',
      'Di halaman masuk atau daftar siswa, ketuk "Masuk dengan Google" lalu pilih akun Gmail-mu.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6),
      appBar: AppBar(
        title: Text(
          'Panduan',
          style: GoogleFonts.baloo2(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: _kBrown,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF3D6), Color(0xFFFFE3D3)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cara Memakai JaFun',
                  style: GoogleFonts.baloo2(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: _kOrange,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ikuti langkah singkat berikut agar belajar makin lancar.',
                  style: GoogleFonts.baloo2(fontSize: 14, color: _kBrown),
                ),
                const SizedBox(height: 18),
                ..._panduan.map(
                  (item) => _buildPanduanCard(
                    icon: item.$1,
                    warna: item.$2,
                    judul: item.$3,
                    isi: item.$4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPanduanCard({
    required IconData icon,
    required Color warna,
    required String judul,
    required String isi,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: warna.withValues(alpha: 0.35), width: 3),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: warna, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: GoogleFonts.baloo2(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _kBrown,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isi,
                  style: GoogleFonts.baloo2(
                    fontSize: 13,
                    height: 1.35,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
