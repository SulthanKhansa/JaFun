import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';

class BlockBlastPage extends StatefulWidget {
  const BlockBlastPage({super.key});

  @override
  State<BlockBlastPage> createState() => _BlockBlastPageState();
}

class _BlockBlastPageState extends State<BlockBlastPage> {
  int _skor = 340;

  Future<void> _kirimSkor() async {
    try {
      final data = await JafunApi.kirimSkor(
        game: 'BLOCK_BLAST',
        score: _skor,
        durationSec: 90,
      );
      final totalPoin = data['totalPoin'];
      final rekorBaru = (data['rekorBaru'] as bool?) ?? false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Skor tersimpan! Total poin: $totalPoin'
            '${rekorBaru ? " (rekor baru!)" : ""}',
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
    }
  }

  // Isi papan 8x8 untuk contoh tampilan.
  // 0 = kosong, 1 = coral, 2 = kuning, 3 = hijau, 4 = biru
  static const List<List<int>> _board = [
    [0, 0, 0, 0, 0, 0, 0, 0],
    [0, 0, 0, 0, 0, 0, 0, 0],
    [0, 0, 0, 0, 0, 0, 0, 0],
    [0, 0, 0, 0, 0, 0, 0, 0],
    [0, 0, 0, 0, 0, 0, 0, 0],
    [0, 0, 0, 0, 0, 3, 0, 0],
    [1, 1, 0, 2, 2, 3, 3, 0],
    [1, 1, 4, 4, 2, 3, 3, 0],
  ];

  static const List<Color> _colors = [
    Color(0xFFFFF1D6), // kosong
    Color(0xFFFF8B73), // coral
    Color(0xFFFFC53D), // kuning
    Color(0xFF6BCB77), // hijau
    Color(0xFF5AA9F0), // biru
  ];

  static const List<Color> _shadows = [
    Color(0xFFFFF1D6),
    Color(0xFFD1604A),
    Color(0xFFD19A00),
    Color(0xFF3F9952),
    Color(0xFF2B75B8),
  ];

  @override
  Widget build(BuildContext context) {
    // Scaffold (Modul 4.2.2)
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
        // Stack untuk lingkaran dekorasi (Modul 4.4.4)
        child: Stack(
          children: [
            Positioned(top: -40, left: -40, child: _bubble(140, const Color(0xFFFFD966))),
            Positioned(bottom: -50, right: -30, child: _bubble(160, const Color(0xFFBFE0FF))),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildTopBar(context),
                    const SizedBox(height: 16),
                    _buildScoreRow(),
                    const SizedBox(height: 20),
                    _buildBoard(),
                    const SizedBox(height: 20),
                    _buildTray(),
                    const SizedBox(height: 12),
                    // Tombol contoh kuis
                    TextButton.icon(
                      onPressed: () => _showQuiz(context),
                      icon: const Icon(Icons.lightbulb_rounded, color: Color(0xFFE08A00)),
                      label: Text(
                        'Lihat Contoh Kuis',
                        style: GoogleFonts.baloo2(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFE08A00),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _kirimSkor,
                        icon: const Icon(Icons.save_rounded),
                        label: Text(
                          'Simpan Skor',
                          style: GoogleFonts.baloo2(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6BCB77),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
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

  // 1. BAR ATAS: tombol kembali + judul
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
            'Block Blast Jawa',
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFE08A00),
            ),
          ),
        ),
        const SizedBox(width: 48), 
      ],
    );
  }

  // 2. BARIS SKOR, WAKTU, TERBAIK
  Widget _buildScoreRow() {
    return Row(
      children: [
        Expanded(child: _scoreBox(Icons.star_rounded, 'Skor', '$_skor')),
        const SizedBox(width: 10),
        Expanded(child: _scoreBox(Icons.timer_rounded, 'Waktu', '01:30')),
        const SizedBox(width: 10),
        Expanded(child: _scoreBox(Icons.emoji_events_rounded, 'Terbaik', '1.250')),
      ],
    );
  }

  Widget _scoreBox(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFD966), width: 2.5),
        boxShadow: const [BoxShadow(color: Color(0xFFFFE3A3), offset: Offset(0, 3))],
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFFFFB400), size: 22),
          Text(label, style: GoogleFonts.baloo2(fontSize: 12, height: 1.0, color: Colors.grey.shade600)),
          Text(
            value,
            style: GoogleFonts.baloo2(
              fontSize: 20,
              height: 1.1,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFE08A00),
            ),
          ),
        ],
      ),
    );
  }

  // 3. PAPAN 8x8 (GridView - Modul 4.4.7)
  Widget _buildBoard() {
    return Center(
      child: SizedBox(
        width: 380, // batas lebar; otomatis mengecil di layar sempit
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFFFD966), width: 3),
            boxShadow: const [BoxShadow(color: Color(0xFFE6B84A), offset: Offset(0, 6))],
          ),
          child: GridView.count(
            crossAxisCount: 8,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 3,
            crossAxisSpacing: 3,
            children: List.generate(64, (index) {
              final value = _board[index ~/ 8][index % 8];
              return Container(
                decoration: BoxDecoration(
                  color: _colors[value],
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: value == 0
                      ? null
                      : [BoxShadow(color: _shadows[value], offset: const Offset(0, 2))],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  // 4. TIGA BALOK DI BAWAH
  Widget _buildTray() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.7),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildPiece(['X.', 'X.', 'XX'], 1),
          _buildPiece(['XX', 'XX'], 2),
          _buildPiece(['XXX'], 4),
        ],
      ),
    );
  }

  // Menggambar satu balok dari teks (X = kotak terisi)
  Widget _buildPiece(List<String> rows, int colorIndex) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: rows.map((row) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: row.split('').map((ch) {
            final filled = ch == 'X';
            return Container(
              width: 26,
              height: 26,
              margin: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(
                color: filled ? _colors[colorIndex] : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                boxShadow: filled
                    ? [BoxShadow(color: _shadows[colorIndex], offset: const Offset(0, 2))]
                    : null,
              ),
            );
          }).toList(),
        );
      }).toList(),
    );
  }

  // 5. DIALOG KUIS AKSARA (AlertDialog - Modul 5.2.1)
  void _jawabKuis(BuildContext dialogContext, String jawaban) {
    Navigator.of(dialogContext).pop();
    if (jawaban.toLowerCase() != 'ha') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum tepat. Aksara ꦲ dibaca "ha".'),
          backgroundColor: Color(0xFFD1604A),
        ),
      );
      return;
    }

    setState(() => _skor += 50);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Benar! +50 poin. Skormu bertambah.'),
        backgroundColor: Color(0xFF3FA34D),
      ),
    );
    _kirimSkor();
  }

  void _showQuiz(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: const BorderSide(color: Color(0xFFFFD966), width: 3),
          ),
          title: Text(
            'Kuis Aksara!',
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFE08A00),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Baris pecah! Jawab benar untuk bonus +50 poin',
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(fontSize: 15, color: const Color(0xFF5A4A3A)),
              ),
              const SizedBox(height: 12),
              Container(
                width: 110,
                height: 110,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF8B73),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [BoxShadow(color: Color(0xFFD1604A), offset: Offset(0, 5))],
                ),
                child: Text(
                  '\uA9B2', // aksara Ha
                  style: GoogleFonts.notoSansJavanese(fontSize: 60, color: Colors.white),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Aksara ini dibaca apa?',
                style: GoogleFonts.baloo2(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: ['ha', 'na', 'ca', 'ra'].map((jawaban) {
                  return SizedBox(
                    width: 100,
                    child: ElevatedButton(
                      onPressed: () => _jawabKuis(context, jawaban),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5AA9F0),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(
                        jawaban,
                        style: GoogleFonts.baloo2(fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Tutup', style: GoogleFonts.baloo2(fontSize: 16)),
            ),
          ],
        );
      },
    );
  }
}