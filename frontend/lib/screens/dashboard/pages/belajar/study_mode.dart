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

class StudyModeScreen extends StatefulWidget {
  const StudyModeScreen({
    super.key,
    required this.judul,
    required this.kartu,
  });

  final String judul;
  final List<Map<String, dynamic>> kartu;

  @override
  State<StudyModeScreen> createState() => _StudyModeScreenState();
}

class _StudyModeScreenState extends State<StudyModeScreen> {
  final Random _random = Random();
  late List<Map<String, dynamic>> _antrian;
  Map<String, dynamic>? _aktif;
  List<String> _opsi = const [];
  String? _dipilih;
  bool? _benar;
  int _totalDijawab = 0;
  int _benarDijawab = 0;
  bool _selesai = false;

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  void _mulai() {
    _antrian = [...widget.kartu];
    _totalDijawab = 0;
    _benarDijawab = 0;
    _selesai = _antrian.isEmpty;
    _siapkan();
  }

  void _siapkan() {
    if (_antrian.isEmpty) {
      _aktif = null;
      _opsi = const [];
      return;
    }

    _aktif = _antrian.first;
    _dipilih = null;
    _benar = null;

    final jawaban = (_aktif!['belakang'] as String?) ?? '';
    final lain = <String>{};
    for (final kartu in widget.kartu) {
      final teks = (kartu['belakang'] as String?) ?? '';
      if (teks.isNotEmpty && teks != jawaban) lain.add(teks);
    }
    final pengganggu = lain.toList()..shuffle(_random);
    final opsi = <String>[jawaban, ...pengganggu.take(3)];
    opsi.shuffle(_random);
    _opsi = opsi;
  }

  Future<void> _pilih(String opsi) async {
    if (_dipilih != null || _aktif == null) return;

    final benar = opsi == ((_aktif!['belakang'] as String?) ?? '');
    setState(() {
      _dipilih = opsi;
      _benar = benar;
      _totalDijawab += 1;
      if (benar) _benarDijawab += 1;
    });

    final id = (_aktif!['id'] as num?)?.toInt() ?? 0;
    if (id > 0) {
      try {
        await JafunApi.kirimProgressKartu(id, benar: benar);
      } on ApiException {
        // Progres gagal tersimpan tidak menghentikan latihan.
      }
    }
  }

  void _lanjut() {
    if (_dipilih == null) return;

    setState(() {
      final kartu = _antrian.removeAt(0);
      if (_benar != true) _antrian.add(kartu);

      if (_antrian.isEmpty) {
        _selesai = true;
        _aktif = null;
        _opsi = const [];
        _dipilih = null;
        _benar = null;
      } else {
        _siapkan();
      }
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
          'Study',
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
                'Belum ada kartu untuk dilatih.',
                style: GoogleFonts.baloo2(color: _kBrown),
              ),
            )
          : _selesai
              ? _buildSelesai()
              : _buildLatihan(),
    );
  }

  Widget _buildLatihan() {
    final tema = temaSet(widget.judul);
    final aktif = _aktif!;
    final jumlahAwal = widget.kartu.length;
    final sisa = _antrian.length;
    final progres = jumlahAwal == 0
        ? 0.0
        : ((jumlahAwal - sisa) / jumlahAwal).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progres.toDouble(),
                    minHeight: 9,
                    backgroundColor: tema.lembut,
                    color: tema.utama,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$sisa kartu tersisa',
                style: GoogleFonts.baloo2(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _kBrown,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: tema.lembut, width: 3),
            ),
            child: Column(
              children: [
                Text(
                  'Apa cara baca aksara ini?',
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
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: _opsi.length,
              separatorBuilder: (_, __) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                return _buildOpsi(_opsi[index]);
              },
            ),
          ),
          if (_dipilih != null) ...[
            const SizedBox(height: 8),
            Text(
              _benar == true
                  ? 'Benar! Jawaban tepat.'
                  : 'Belum tepat. Jawaban: ${(aktif['belakang'] as String?) ?? ''}',
              style: GoogleFonts.baloo2(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _benar == true ? _kHijau : _kMerah,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _lanjut,
                style: FilledButton.styleFrom(
                  backgroundColor: tema.utama,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  'Lanjutkan',
                  style: GoogleFonts.baloo2(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOpsi(String opsi) {
    final sudahJawab = _dipilih != null;
    final jawabanBenar = opsi == ((_aktif?['belakang'] as String?) ?? '');

    Color border = const Color(0xFFFFE3A3);
    Color isi = Colors.white;
    Color teks = _kBrown;
    IconData? ikon;

    if (sudahJawab) {
      if (jawabanBenar) {
        border = _kHijau;
        isi = const Color(0xFFDFF5E2);
        teks = _kHijau;
        ikon = Icons.check_circle_rounded;
      } else if (opsi == _dipilih) {
        border = _kMerah;
        isi = const Color(0xFFFFE4DD);
        teks = _kMerah;
        ikon = Icons.cancel_rounded;
      }
    }

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: sudahJawab ? null : () => _pilih(opsi),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isi,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: 2.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                opsi,
                style: GoogleFonts.baloo2(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: teks,
                ),
              ),
            ),
            if (ikon != null) Icon(ikon, color: teks, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _buildSelesai() {
    final tema = temaSet(widget.judul);
    final persen = _totalDijawab == 0
        ? 0
        : ((_benarDijawab / _totalDijawab) * 100).round();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: tema.lembut,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.emoji_events_rounded, color: tema.utama, size: 52),
          ),
          const SizedBox(height: 18),
          Text(
            'Latihan selesai!',
            style: GoogleFonts.baloo2(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: _kBrown,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Kamu menjawab $_benarDijawab dari $_totalDijawab percobaan dengan benar ($persen%).',
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 14.5,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => setState(_mulai),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Latih Lagi'),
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
