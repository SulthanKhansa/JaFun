import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'detail_modul.dart';

class BelajarPage extends StatelessWidget {
  const BelajarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildHeader(),
          const SizedBox(height: 18),
          _buildFlashcardBanner(),
          const SizedBox(height: 24),

          Text(
            'Modul Pembelajaran',
            style: GoogleFonts.baloo2(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF5A4A3A),
            ),
          ),
          const SizedBox(height: 10),

          // Daftar modul: tiap kartu memakai method _buildModulCard yang sama
          _buildModulCard(
            context,
            title: 'Aksara Nglegena',
            desc: '20 aksara dasar (Ha, Na, Ca, Ra, Ka...)',
            tile: Text('ꦲ', style: GoogleFonts.notoSansJavanese(fontSize: 32, color: Colors.white)),
            color: const Color(0xFFFF8B73),
            colorDark: const Color(0xFFD1604A),
            soft: const Color(0xFFFFE4DD),
            progress: 0.5,
          ),
          _buildModulCard(
            context,
            title: 'Aksara Pasangan',
            desc: 'Aksara untuk mematikan vokal',
            tile: const Icon(Icons.link_rounded, size: 34, color: Colors.white),
            color: const Color(0xFF5AA9F0),
            colorDark: const Color(0xFF3B84C8),
            soft: const Color(0xFFDCEEFF),
            progress: 0.1,
          ),
          _buildModulCard(
            context,
            title: 'Sandhangan',
            desc: 'Tanda vokal (Swara, Panyigeg, Wyanjana)',
            tile: const Icon(Icons.auto_awesome_rounded, size: 32, color: Colors.white),
            color: const Color(0xFF6BCB77),
            colorDark: const Color(0xFF3FA34D),
            soft: const Color(0xFFDFF5E2),
            progress: 0.0,
          ),
          _buildModulCard(
            context,
            title: 'Angka Jawa',
            desc: 'Aksara wilangan 0 - 9',
            tile: Text('꧑꧒', style: GoogleFonts.notoSansJavanese(fontSize: 28, color: Colors.white)),
            color: const Color(0xFFB388EB),
            colorDark: const Color(0xFF8B5FC7),
            soft: const Color(0xFFEBDFFA),
            progress: 0.0,
          ),
        ],
      ),
    );
  }

  // 1. HEADER
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ayo Belajar',
                style: GoogleFonts.baloo2(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFE08A00),
                ),
              ),
              Text(
                'Pilih materi aksaramu hari ini.',
                style: GoogleFonts.baloo2(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF5A4A3A),
                ),
              ),
            ],
          ),
        ),
        // Ikon maskot kecil
        const CircleAvatar(
          radius: 24,
          backgroundColor: Color(0xFFFFB400),
          child: Icon(Icons.pets_rounded, color: Colors.white, size: 26),
        ),
      ],
    );
  }

  // 2. BANNER FLASHCARD
  Widget _buildFlashcardBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFD36B), Color(0xFFFFA94D)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0xFFC98A00), offset: Offset(0, 6))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Flashcard Aksara',
                  style: GoogleFonts.baloo2(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Uji ingatanmu dengan kartu pintar',
                  style: GoogleFonts.baloo2(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Tumpukan 2 kartu memakai Stack (Modul 4.4.4)
          SizedBox(
            width: 84,
            height: 90,
            child: Stack(
              children: [
                Positioned(left: 0, top: 0, child: _buildMiniCard(const Color(0xFF5AA9F0), '')),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: _buildMiniCard(Colors.white, 'ꦲ', textColor: const Color(0xFFE08A00)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniCard(Color color, String huruf, {Color textColor = Colors.white}) {
    return Container(
      width: 56,
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), offset: const Offset(0, 3))],
      ),
      child: Text(huruf, style: GoogleFonts.notoSansJavanese(fontSize: 30, color: textColor)),
    );
  }

  // 3. KARTU MODUL (dipakai berulang)
  Widget _buildModulCard(
    BuildContext context, {
    required String title,
    required String desc,
    required Widget tile,
    required Color color,
    required Color colorDark,
    required Color soft,
    required double progress,
  }) {
    final int persen = (progress * 100).toInt();

    return GestureDetector(
      onTap: () {
        // Pindah ke halaman detail modul (Navigator.push - Modul 5.3.4)
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DetailModul(
              judulModul: title, // mengirim judul modul
              warnaTema: color, // mengirim warna tema
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: soft, width: 3),
          boxShadow: [BoxShadow(color: soft, offset: const Offset(0, 5))],
        ),
        child: Row(
          children: [
            // Ubin ikon modul
            Container(
              width: 68,
              height: 68,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: colorDark, offset: const Offset(0, 4))],
              ),
              child: tile,
            ),
            const SizedBox(width: 14),

            // Judul, deskripsi, progress
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.baloo2(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                      color: const Color(0xFF5A4A3A),
                    ),
                  ),
                  Text(
                    desc,
                    style: GoogleFonts.baloo2(fontSize: 13, height: 1.2, color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 12,
                          backgroundColor: soft,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$persen%',
                        style: GoogleFonts.baloo2(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: colorDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.arrow_forward_ios_rounded, size: 20, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}