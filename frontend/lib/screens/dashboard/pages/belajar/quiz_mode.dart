import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import 'flashcard_tema.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kKrem = Color(0xFFFFF3D6);
const _kHijau = Color(0xFF3FA34D);
const _kMerah = Color(0xFFD1604A);

class QuizModeScreen extends StatefulWidget {
  const QuizModeScreen({
    super.key,
    required this.judul,
    required this.kartu,
  });

  final String judul;
  final List<Map<String, dynamic>> kartu;

  @override
  State<QuizModeScreen> createState() => _QuizModeScreenState();
}

class _QuizModeScreenState extends State<QuizModeScreen> {
  final Random _random = Random();
  final TextEditingController _jawaban = TextEditingController();
  late List<Map<String, dynamic>> _soal;
  int _index = 0;
  int _skor = 0;
  bool _sudahPeriksa = false;
  bool? _benar;
  bool _selesai = false;

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  @override
  void dispose() {
    _jawaban.dispose();
    super.dispose();
  }

  void _mulai() {
    _soal = [...widget.kartu]..shuffle(_random);
    _index = 0;
    _skor = 0;
    _sudahPeriksa = false;
    _benar = null;
    _selesai = _soal.isEmpty;
    _jawaban.text = '';
  }

  String _normalisasi(String teks) {
    var hasil = teks.toLowerCase().trim();
    const pengganti = {
      'ê': 'e',
      'é': 'e',
      'è': 'e',
      'å': 'a',
      'ā': 'a',
      'ī': 'i',
      'ū': 'u',
    };
    pengganti.forEach((dari, ke) {
      hasil = hasil.replaceAll(dari, ke);
    });
    return hasil.replaceAll(RegExp(r'\s+'), ' ');
  }

  Future<void> _periksa() async {
    if (_sudahPeriksa) return;
    final aktif = _soal[_index];
    final jawaban = _jawaban.text.trim();
    if (jawaban.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tulis jawabanmu dulu.')),
      );
      return;
    }

    final benar =
        _normalisasi(jawaban) == _normalisasi((aktif['belakang'] as String?) ?? '');
    setState(() {
      _sudahPeriksa = true;
      _benar = benar;
      if (benar) _skor += 1;
    });

    final id = (aktif['id'] as num?)?.toInt() ?? 0;
    if (id > 0) {
      try {
        await JafunApi.kirimProgressKartu(id, benar: benar);
      } on ApiException {
        // Nilai tetap dihitung walau progres gagal tersimpan.
      }
    }
  }

  void _lanjut() {
    if (!_sudahPeriksa) return;
    if (_index >= _soal.length - 1) {
      setState(() => _selesai = true);
      return;
    }
    setState(() {
      _index += 1;
      _sudahPeriksa = false;
      _benar = null;
      _jawaban.text = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kKrem,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _kBrown),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Quiz',
          style: GoogleFonts.baloo2(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: _kBrown,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Mulai ulang',
            onPressed: () => setState(_mulai),
            icon: const Icon(Icons.refresh_rounded, color: _kOrange),
          ),
        ],
      ),
      body: widget.kartu.isEmpty
          ? Center(
              child: Text(
                'Belum ada kartu untuk diuji.',
                style: GoogleFonts.baloo2(color: _kBrown),
              ),
            )
          : _selesai
              ? _buildHasil()
              : _buildQuiz(),
    );
  }

  Widget _buildQuiz() {
    final tema = temaSet(widget.judul);
    final aktif = _soal[_index];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: (_index + 1) / _soal.length,
                  minHeight: 9,
                  backgroundColor: tema.lembut,
                  color: tema.utama,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${_index + 1} / ${_soal.length}',
              style: GoogleFonts.baloo2(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: _kBrown,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: tema.lembut, width: 3),
          ),
          child: Column(
            children: [
              Text(
                'Tulis cara baca aksara ini',
                style: GoogleFonts.baloo2(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                (aktif['depan'] as String?) ?? '',
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 72,
                  fontWeight: FontWeight.w800,
                  color: tema.gelap,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _jawaban,
          enabled: !_sudahPeriksa,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _sudahPeriksa ? _lanjut() : _periksa(),
          style: GoogleFonts.baloo2(fontSize: 18, color: _kBrown),
          decoration: InputDecoration(
            hintText: 'Jawabanmu...',
            hintStyle: GoogleFonts.baloo2(
              fontSize: 15,
              color: Colors.grey.shade500,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 15,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFFFE3A3), width: 2.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: tema.utama, width: 2.5),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: _benar == true ? _kHijau : _kMerah,
                width: 2.5,
              ),
            ),
          ),
        ),
        if (_sudahPeriksa) ...[
          const SizedBox(height: 12),
          Text(
            _benar == true
                ? 'Benar!'
                : 'Belum tepat. Jawaban yang benar: ${(aktif['belakang'] as String?) ?? ''}',
            style: GoogleFonts.baloo2(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: _benar == true ? _kHijau : _kMerah,
            ),
          ),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _sudahPeriksa ? _lanjut : _periksa,
          style: FilledButton.styleFrom(
            backgroundColor: tema.utama,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: Text(
            _sudahPeriksa
                ? (_index >= _soal.length - 1 ? 'Lihat Hasil' : 'Lanjut')
                : 'Periksa',
            style: GoogleFonts.baloo2(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHasil() {
    final tema = temaSet(widget.judul);
    final total = _soal.length;
    final persen = total == 0 ? 0 : ((_skor / total) * 100).round();
    final pesan = persen >= 90
        ? 'Luar biasa! Kamu sudah menguasai set ini.'
        : persen >= 70
            ? 'Bagus! Sedikit lagi menuju sempurna.'
            : persen >= 50
                ? 'Cukup baik. Coba ulangi untuk hasil lebih baik.'
                : 'Jangan menyerah, ulangi quiz untuk berlatih lagi.';

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: tema.lembut,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$persen%',
                style: GoogleFonts.baloo2(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: tema.gelap,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Skor Akhir',
            style: GoogleFonts.baloo2(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: _kBrown,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$_skor benar dari $total kartu',
            style: GoogleFonts.baloo2(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: tema.gelap,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => setState(_mulai),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Ulangi Quiz'),
              style: FilledButton.styleFrom(
                backgroundColor: tema.utama,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: _kBrown,
                side: const BorderSide(color: Color(0xFFFFE3A3), width: 2),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('Selesai'),
            ),
          ),
        ],
      ),
    );
  }
}
