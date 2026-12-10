import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../services/api_client.dart';
import '../../../../../services/jafun_api.dart';

class KuisFlashcard extends StatefulWidget {
  final List<Map<String, dynamic>> soal;

  const KuisFlashcard({super.key, this.soal = const []});

  @override
  State<KuisFlashcard> createState() => _KuisFlashcardState();
}

class _KuisFlashcardState extends State<KuisFlashcard> {
  // Controller untuk mengambil teks dari TextField
  final TextEditingController _jawabanController = TextEditingController();

  // State kuis: nomor soal, skor, dan status jawaban
  int _soalIndex = 0;
  int _skor = 0;
  bool _sudahDijawab = false;
  bool _isBenar = false;
  int _poinDidapat = 0;

  List<Map<String, dynamic>> get _daftarSoal {
    if (widget.soal.isNotEmpty) return widget.soal;
    return const [
      {'id': 0, 'aksara': 'ꦲ', 'latin': 'ha'},
      {'id': 0, 'aksara': 'ꦤ', 'latin': 'na'},
      {'id': 0, 'aksara': 'ꦕ', 'latin': 'ca'},
    ];
  }

  @override
  void dispose() {
    _jawabanController.dispose();
    super.dispose();
  }

  String _normalisasi(String teks) {
    return teks
        .trim()
        .toLowerCase()
        .replaceAll('ê', 'e')
        .replaceAll('é', 'e');
  }

  // Mengecek jawaban yang diketik
  void _cekJawaban() {
    final jawabanUser = _normalisasi(_jawabanController.text);
    final soal = _daftarSoal[_soalIndex];
    final jawabanBenar = _normalisasi((soal['latin'] as String?) ?? '');

    // Kalau kosong, tampilkan SnackBar (Modul 5.2.2)
    if (jawabanUser.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ketik jawabanmu dulu ya!')),
      );
      return;
    }

    final benar = jawabanUser == jawabanBenar;
    setState(() {
      _sudahDijawab = true;
      _isBenar = benar;
      _poinDidapat = 0;
      if (benar) {
        _skor += 10;
      }
    });

    final aksaraId = (soal['id'] as num?)?.toInt() ?? 0;
    if (aksaraId > 0) {
      _simpanProgress(aksaraId, benar);
    }
  }

  Future<void> _simpanProgress(int aksaraId, bool benar) async {
    try {
      final data = await JafunApi.kirimProgress(aksaraId, benar: benar);
      final poin = (data['poinDidapat'] as num?)?.toInt() ?? 0;
      if (mounted) setState(() => _poinDidapat = poin);
    } on ApiException {
      // Jawaban tetap dinilai lokal walau gagal menyimpan progres.
    }
  }

  // Lanjut ke soal berikutnya, atau keluar kalau soal sudah habis
  void _lanjutSoal() {
    if (_soalIndex < _daftarSoal.length - 1) {
      setState(() {
        _soalIndex++;
        _sudahDijawab = false;
        _jawabanController.clear();
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final soalSekarang = _daftarSoal[_soalIndex];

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
            Positioned(top: -40, right: -40, child: _bubble(140, const Color(0x66FFD966))),
            Positioned(bottom: -50, left: -30, child: _bubble(160, const Color(0x66FFB5A0))),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTopBar(context),
                    const SizedBox(height: 16),
                    _buildProgress(),
                    const SizedBox(height: 20),
                    _buildSoalCard(soalSekarang['aksara']!),
                    const SizedBox(height: 24),

                    // Sebelum dijawab tampil input, sesudah dijawab tampil hasil
                    _sudahDijawab
                        ? _buildHasil((soalSekarang['latin'] as String?) ?? '')
                        : _buildInput(),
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
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  // 1. BAR ATAS: tombol kembali, judul, skor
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
            icon: const Icon(Icons.close_rounded, color: Color(0xFFE08A00)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        Expanded(
          child: Text(
            'Uji Flashcard',
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFE08A00),
            ),
          ),
        ),
        // Skor sementara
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
                '$_skor',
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
          'Soal ${_soalIndex + 1} dari ${_daftarSoal.length}',
          style: GoogleFonts.baloo2(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF5A4A3A),
          ),
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: (_soalIndex + 1) / _daftarSoal.length,
          minHeight: 14,
          backgroundColor: const Color(0xFFFFE3A3),
          color: const Color(0xFFFFB400),
        ),
      ],
    );
  }

  // 3. KARTU SOAL
  Widget _buildSoalCard(String aksara) {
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
      child: Column(
        children: [
          Text(
            'Aksara ini dibaca apa?',
            style: GoogleFonts.baloo2(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text(
              aksara,
              textAlign: TextAlign.center,
              style: GoogleFonts.notoSansJavanese(
                fontSize: 100,
                color: const Color(0xFFE08A00),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 4a. INPUT JAWABAN + tombol Jawab
  Widget _buildInput() {
    return Column(
      children: [
        TextField(
          controller: _jawabanController,
          textAlign: TextAlign.center,
          style: GoogleFonts.baloo2(fontSize: 24, fontWeight: FontWeight.w800),
          decoration: InputDecoration(
            hintText: 'Ketik jawabanmu...',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(22),
              borderSide: const BorderSide(color: Color(0xFFFFD966), width: 2.5),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildTombol(
          label: 'Jawab',
          icon: Icons.check_circle_rounded,
          color: const Color(0xFF6BCB77),
          shadow: const Color(0xFF3F9952),
          onPressed: _cekJawaban,
        ),
      ],
    );
  }

  // 4b. HASIL benar / salah + tombol lanjut
  Widget _buildHasil(String jawabanBenar) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isBenar ? const Color(0xFF6BCB77) : const Color(0xFFFF8B73),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: _isBenar ? const Color(0xFF3F9952) : const Color(0xFFD1604A),
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_isBenar ? Icons.check_circle : Icons.cancel, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                _isBenar
                    ? (_poinDidapat > 0 ? 'Benar! +$_poinDidapat Poin' : 'Benar!')
                    : 'Salah, jawabannya: $jawabanBenar',
                style: GoogleFonts.baloo2(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _lanjutSoal,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF5A4A3A),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              child: Text(
                _soalIndex < _daftarSoal.length - 1 ? 'Lanjut Soal' : 'Selesai',
                style: GoogleFonts.baloo2(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Tombol besar dengan bayangan 3D (ElevatedButton - Modul 4.3.3)
  Widget _buildTombol({
    required String label,
    required IconData icon,
    required Color color,
    required Color shadow,
    required VoidCallback onPressed,
  }) {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 5))],
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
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
}