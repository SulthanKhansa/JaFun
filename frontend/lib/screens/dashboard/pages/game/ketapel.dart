import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import 'game_data.dart';

/// Game ketapel: aksara muncul di atas, jawaban melayang-layang.
/// Tembak jawaban yang benar sebelum waktu habis.
class KetapelPage extends StatefulWidget {
  const KetapelPage({super.key, required this.set, this.tantangan = false});

  final SetGame set;
  final bool tantangan;

  @override
  State<KetapelPage> createState() => _KetapelPageState();
}

class _KetapelPageState extends State<KetapelPage>
    with SingleTickerProviderStateMixin {
  static const int _maksSoal = 10;
  static const int _detikAwal = 60;

  final math.Random _acak = math.Random();

  late List<KartuGame> _soal;
  late AnimationController _gerak;
  Timer? _timer;

  int _index = 0;
  int _skor = 0;
  int _benar = 0;
  int _nyawa = 3;
  int _sisa = _detikAwal;
  int? _terpilih;
  bool _menunggu = false;
  bool _selesai = false;

  List<String> _pilihan = [];

  KartuGame get _kartu => _soal[_index];

  @override
  void initState() {
    super.initState();
    _gerak = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
    _mulaiUlang();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _gerak.dispose();
    super.dispose();
  }

  void _mulaiUlang() {
    _timer?.cancel();
    _soal = List<KartuGame>.from(widget.set.kartu)..shuffle(_acak);
    if (_soal.length > _maksSoal) {
      _soal = _soal.sublist(0, _maksSoal);
    }
    _index = 0;
    _skor = 0;
    _benar = 0;
    _nyawa = 3;
    _sisa = _detikAwal;
    _terpilih = null;
    _menunggu = false;
    _selesai = false;
    _siapkanPilihan();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _selesai) return;
      setState(() => _sisa--);
      if (_sisa <= 0) _akhiri();
    });
    if (!_gerak.isAnimating) _gerak.repeat();
    setState(() {});
  }

  void _siapkanPilihan() {
    final kunci = _kartu.belakang;
    final lain = widget.set.kartu
        .map((item) => item.belakang)
        .where((item) => item != kunci)
        .toSet()
        .toList()
      ..shuffle(_acak);

    final pilihan = <String>[kunci, ...lain.take(3)]..shuffle(_acak);
    _pilihan = pilihan;
  }

  void _jawab(String jawaban) {
    if (_selesai || _menunggu) return;
    final kunci = _kartu.belakang;

    if (jawaban == kunci) {
      _menunggu = true;
      setState(() {
        _terpilih = _pilihan.indexOf(jawaban);
        _skor += 10;
        _benar++;
      });
      Future.delayed(const Duration(milliseconds: 380), () {
        if (!mounted || _selesai) return;
        _lanjut();
      });
      return;
    }

    setState(() {
      _terpilih = _pilihan.indexOf(jawaban);
      _nyawa--;
    });
    if (_nyawa <= 0) {
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) _akhiri();
      });
      return;
    }
    Future.delayed(const Duration(milliseconds: 420), () {
      if (!mounted || _selesai) return;
      setState(() => _terpilih = null);
    });
  }

  void _lanjut() {
    if (_index + 1 >= _soal.length) {
      _akhiri();
      return;
    }
    setState(() {
      _index++;
      _terpilih = null;
      _menunggu = false;
      _siapkanPilihan();
    });
  }

  Future<void> _akhiri() async {
    if (_selesai) return;
    _selesai = true;
    _timer?.cancel();
    _gerak.stop();
    setState(() {});
    if (!mounted) return;

    int? totalPoin;
    try {
      final data = await JafunApi.kirimSkor(
        game: 'KETAPEL',
        score: _skor,
        durationSec: _detikAwal - math.max(_sisa, 0),
      );
      totalPoin = data['totalPoin'] as int?;
    } on ApiException {
      // Skor tetap ditampilkan walau gagal dikirim.
    }
    if (!mounted) return;

    final lanjut = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: const BorderSide(color: Color(0xFF6BCB77), width: 3),
        ),
        title: Text(
          _benar > 0 ? 'Hebat!' : 'Waktu Habis',
          textAlign: TextAlign.center,
          style: GoogleFonts.baloo2(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF3FA34D),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$_skor',
              style: GoogleFonts.baloo2(
                fontSize: 54,
                height: 1.0,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFE08A00),
              ),
            ),
            Text(
              'poin dari $_benar jawaban benar',
              style: GoogleFonts.baloo2(color: const Color(0xFF5A4A3A)),
            ),
            if (totalPoin != null) ...[
              const SizedBox(height: 6),
              Text(
                'Total poinmu sekarang: $totalPoin',
                style: GoogleFonts.baloo2(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Selesai',
              style: GoogleFonts.baloo2(
                fontSize: 16,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6BCB77),
              foregroundColor: Colors.white,
            ),
            child: Text(
              'Main Lagi',
              style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (lanjut == true) {
      setState(() {
        _mulaiUlang();
      });
    } else {
      Navigator.pop(context);
    }
  }

  String get _waktu {
    final menit = _sisa ~/ 60;
    final detik = _sisa % 60;
    return '$menit:${detik.toString().padLeft(2, '0')}';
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
            colors: [Color(0xFF2E7D4F), Color(0xFF14532D)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: _buildTopBar(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _buildStatBar(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _buildSoal(),
              ),
              const SizedBox(height: 8),
              Expanded(child: _buildLayarJawaban()),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Text(
                  'Ketuk jawaban yang benar sebelum waktunya habis!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.baloo2(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: Color(0xFF2E7D4F),
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                'Ketapel Aksara',
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                widget.set.judul,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3D6),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.stars_rounded,
                color: Color(0xFFFFB400),
                size: 20,
              ),
              const SizedBox(width: 4),
              Text(
                '$_skor',
                style: GoogleFonts.baloo2(
                  fontSize: 17,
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

  Widget _buildStatBar() {
    return Row(
      children: [
        Expanded(
          child: _kotakStat(
            ikon: Icons.favorite_rounded,
            warna: const Color(0xFFFF8B73),
            isi: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (index) {
                return Icon(
                  index < _nyawa
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 18,
                  color: index < _nyawa
                      ? const Color(0xFFFF8B73)
                      : Colors.grey.shade400,
                );
              }),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _kotakStat(
            ikon: Icons.timer_rounded,
            warna: const Color(0xFF5AA9F0),
            isi: Text(
              _waktu,
              textAlign: TextAlign.center,
              style: GoogleFonts.baloo2(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _sisa <= 10
                    ? const Color(0xFFD1604A)
                    : const Color(0xFF2B75B8),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _kotakStat(
            ikon: Icons.flag_rounded,
            warna: const Color(0xFFB388EB),
            isi: Text(
              '${_index + 1}/${_soal.length}',
              textAlign: TextAlign.center,
              style: GoogleFonts.baloo2(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF8B5FC7),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _kotakStat({
    required IconData ikon,
    required Color warna,
    required Widget isi,
  }) {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: warna.withOpacity(0.5), width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(ikon, size: 18, color: warna),
          const SizedBox(width: 5),
          Flexible(child: isi),
        ],
      ),
    );
  }

  Widget _buildSoal() {
    final kartu = _kartu;
    final pakaiAksara = teksAksara(kartu.depan);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFFFD966), width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        children: [
          Text(
            pakaiAksara ? 'Apa bacaan aksara ini?' : 'Aksara apa untuk ini?',
            style: GoogleFonts.baloo2(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              kartu.depan,
              style: pakaiAksara
                  ? gayaAksara(58, const Color(0xFFE08A00))
                  : GoogleFonts.baloo2(
                      fontSize: 40,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFE08A00),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLayarJawaban() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: LayoutBuilder(
        builder: (context, batasan) {
          final lebar = batasan.maxWidth;
          final tinggi = batasan.maxHeight;
          final jumlahBaris = (_pilihan.length / 2).ceil().clamp(1, 2);
          final lebarSel = lebar / 2;
          final tinggiSel = tinggi / jumlahBaris;
          final lebarBalon = math.min(lebarSel - 24, 168.0);
          final tinggiBalon = math.min(tinggiSel - 12, 68.0);
          final ampX = lebarSel * 0.04;
          final ampY = math.min(tinggiSel * 0.10, 10.0);

          return AnimatedBuilder(
            animation: _gerak,
            builder: (context, _) {
              final t = _gerak.value * 2 * math.pi;
              return Stack(
                children: [
                  for (var i = 0; i < _pilihan.length; i++)
                    _buildBalon(
                      i: i,
                      t: t,
                      lebarSel: lebarSel,
                      tinggiSel: tinggiSel,
                      lebarBalon: lebarBalon,
                      tinggiBalon: tinggiBalon,
                      ampX: ampX,
                      ampY: ampY,
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildBalon({
    required int i,
    required double t,
    required double lebarSel,
    required double tinggiSel,
    required double lebarBalon,
    required double tinggiBalon,
    required double ampX,
    required double ampY,
  }) {
    final kolom = i % 2;
    final baris = i ~/ 2;
    final pusatX = (kolom + 0.5) * lebarSel;
    final pusatY = (baris + 0.5) * tinggiSel;

    final dx = math.sin(t * 2 + i * 1.7) * ampX;
    final dy = math.cos(t * 3 + i * 1.1) * ampY;

    final jawaban = _pilihan[i];
    final terpilih = _terpilih == i;
    final kunci = _kartu.belakang;
    final warna = terpilih
        ? (jawaban == kunci
              ? const Color(0xFF6BCB77)
              : const Color(0xFFFF8B73))
        : const Color(0xFF5AA9F0);
    final bayangan = terpilih
        ? (jawaban == kunci
              ? const Color(0xFF3FA34D)
              : const Color(0xFFD1604A))
        : const Color(0xFF2B75B8);

    final pakaiAksara = teksAksara(jawaban);

    return Positioned(
      left: pusatX - lebarBalon / 2 + dx,
      top: pusatY - tinggiBalon / 2 + dy,
      width: lebarBalon,
      height: tinggiBalon,
      child: GestureDetector(
        onTap: () => _jawab(jawaban),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: warna,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(color: bayangan, offset: const Offset(0, 4)),
            ],
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                jawaban,
                maxLines: 1,
                style: pakaiAksara
                    ? gayaAksara(30, Colors.white)
                    : GoogleFonts.baloo2(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
