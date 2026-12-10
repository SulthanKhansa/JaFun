import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';

class TebakHewanPage extends StatefulWidget {
  const TebakHewanPage({super.key});

  @override
  State<TebakHewanPage> createState() => _TebakHewanPageState();
}

class _TebakHewanPageState extends State<TebakHewanPage> {
  // Contoh soal: MACAN. Dua huruf pertama sudah terisi.
  final List<String> _jawaban = ['M', 'A', '', '', ''];
  static const String _kunci = 'MACAN';
  static const List<String> _pilihanHuruf = ['C', 'R', 'N', 'A', 'K'];
  static const List<Color> _warnaHuruf = [
    Color(0xFFFF8B73),
    Color(0xFF5AA9F0),
    Color(0xFF6BCB77),
    Color(0xFFB388EB),
    Color(0xFFFFC53D),
  ];

  bool _mengirimSkor = false;

  void _pilihHuruf(String huruf) {
    final index = _jawaban.indexWhere((item) => item.isEmpty);
    if (index == -1) return;
    setState(() => _jawaban[index] = huruf);
  }

  void _hapusHuruf() {
    // Jangan hapus dua huruf awal yang sudah terisi (M dan A).
    for (var i = _jawaban.length - 1; i >= 2; i--) {
      if (_jawaban[i].isNotEmpty) {
        setState(() => _jawaban[i] = '');
        return;
      }
    }
  }

  Future<void> _periksaJawaban() async {
    if (_jawaban.any((huruf) => huruf.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lengkapi dulu huruf-hurufnya ya!')),
      );
      return;
    }

    if (_jawaban.join() != _kunci) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum tepat. Coba susun hurufnya lagi.'),
          backgroundColor: Color(0xFFD1604A),
        ),
      );
      return;
    }

    if (_mengirimSkor) return;
    setState(() => _mengirimSkor = true);
    try {
      final data = await JafunApi.kirimSkor(
        game: 'TEBAK_HEWAN',
        score: 50,
        durationSec: 60,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Benar! MACAN 🐯 Total poin: ${data['totalPoin']}',
          ),
          backgroundColor: const Color(0xFF3FA34D),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: const Color(0xFFD1604A),
        ),
      );
    } finally {
      if (mounted) setState(() => _mengirimSkor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
        child: Stack(
          children: [
            Positioned(top: -40, right: -40, child: _bubble(140, const Color(0xFFC8F0C0))),
            Positioned(bottom: -50, left: -30, child: _bubble(160, const Color(0xFFFFD966))),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildTopBar(context),
                    const SizedBox(height: 16),
                    _buildProgress(),
                    const SizedBox(height: 20),
                    _buildSoalCard(),
                    const SizedBox(height: 24),
                    _buildSlotJawaban(),
                    const SizedBox(height: 24),
                    _buildPilihanHuruf(),
                    const SizedBox(height: 28),
                    _buildTombol(
                      label: 'Periksa Jawaban',
                      icon: Icons.check_circle_rounded,
                      color: const Color(0xFF6BCB77),
                      shadow: const Color(0xFF3F9952),
                      onTap: _periksaJawaban,
                    ),
                    const SizedBox(height: 14),
                    _buildTombolKecil(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withOpacity(0.4), shape: BoxShape.circle),
    );
  }

  // 1. BAR ATAS
  Widget _buildTopBar(BuildContext context) {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFFFD966), width: 2.5),
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFE08A00)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        Expanded(
          child: Text(
            'Tebak Hewan',
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFE08A00),
            ),
          ),
        ),
        // Jumlah bintang yang didapat
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFD966), width: 2.5),
          ),
          child: Row(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xFFFFB400), size: 20),
              const SizedBox(width: 2),
              Text(
                '3',
                style: GoogleFonts.baloo2(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFE08A00),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 2. PROGRESS SOAL
  Widget _buildProgress() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Soal 2 dari 5',
          style: GoogleFonts.baloo2(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF5A4A3A),
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: const LinearProgressIndicator(
            value: 0.4,
            minHeight: 14,
            backgroundColor: Color(0xFFFFE3A3),
            color: Color(0xFFFFB400),
          ),
        ),
      ],
    );
  }

  // 3. KARTU SOAL: gambar hewan + petunjuk
  Widget _buildSoalCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFBFE8C4), width: 3),
        boxShadow: const [BoxShadow(color: Color(0xFFBFE8C4), offset: Offset(0, 6))],
      ),
      child: Column(
        children: [
          Text(
            'Hewan apa ini?',
            style: GoogleFonts.baloo2(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF5A4A3A),
            ),
          ),
          const SizedBox(height: 12),
          // Tempat gambar hewan (nanti ganti dengan Image.asset - Modul 4.3.5)
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE9C2),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 5),
              boxShadow: [
                BoxShadow(color: Colors.orange.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6)),
              ],
            ),
            child: const Icon(Icons.pets_rounded, size: 90, color: Color(0xFFFFB400)),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3D6),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lightbulb_rounded, color: Color(0xFFE08A00), size: 20),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Petunjuk: hewan belang yang suka mengaum',
                    style: GoogleFonts.baloo2(fontSize: 14, color: const Color(0xFF5A4A3A)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 4. KOTAK JAWABAN (sebagian terisi)
  Widget _buildSlotJawaban() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: _jawaban.map((huruf) {
        final terisi = huruf.isNotEmpty;
        return Container(
          width: 52,
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: terisi ? const Color(0xFFFFC53D) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: terisi ? const Color(0xFFD19A00) : const Color(0xFFFFD966),
              width: 3,
            ),
          ),
          child: Text(
            huruf,
            style: GoogleFonts.baloo2(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        );
      }).toList(),
    );
  }

  // 5. PILIHAN HURUF
  Widget _buildPilihanHuruf() {
    return Column(
      children: [
        Text(
          'Susun huruf-hurufnya ya!',
          style: GoogleFonts.baloo2(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF5A4A3A),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: List.generate(_pilihanHuruf.length, (i) {
            return GestureDetector(
              onTap: () => _pilihHuruf(_pilihanHuruf[i]),
              child: Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _warnaHuruf[i],
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: _warnaHuruf[i].withOpacity(0.5),
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Text(
                  _pilihanHuruf[i],
                  style: GoogleFonts.baloo2(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // Tombol besar dengan bayangan 3D (ElevatedButton - Modul 4.3.3)
  Widget _buildTombol({
    required String label,
    required IconData icon,
    required Color color,
    required Color shadow,
    VoidCallback? onTap,
  }) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 5))],
      ),
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 28),
        label: Text(label, style: GoogleFonts.baloo2(fontSize: 20, fontWeight: FontWeight.w800)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        ),
      ),
    );
  }

  // Tombol kecil: hapus, petunjuk, dengarkan
  Widget _buildTombolKecil() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _kecil(Icons.backspace_rounded, 'Hapus', _hapusHuruf),
        const SizedBox(width: 10),
        _kecil(Icons.volume_up_rounded, 'Dengar', () {}),
        const SizedBox(width: 10),
        _kecil(Icons.help_rounded, 'Bantuan', () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Petunjuk: hewan belang yang suka mengaum.'),
            ),
          );
        }),
      ],
    );
  }

  Widget _kecil(IconData icon, String label, VoidCallback onTap) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      label: Text(label, style: GoogleFonts.baloo2(fontSize: 14, fontWeight: FontWeight.w700)),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white.withOpacity(0.7),
        foregroundColor: const Color(0xFF1F3A5F),
        side: const BorderSide(color: Color(0xFF9CC4F0), width: 2.5),
        shape: const StadiumBorder(),
      ),
    );
  }
}