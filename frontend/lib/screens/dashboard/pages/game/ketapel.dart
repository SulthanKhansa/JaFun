import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import 'game_data.dart';

/// Ketapel: tarik batu dari ketapel di bawah, lepaskan untuk menembak.
/// Ledakkan balon yang memuat jawaban benar. Balon bergerak acak.
class KetapelPage extends StatefulWidget {
  const KetapelPage({super.key, required this.set, this.tantangan = false});

  final SetGame set;
  final bool tantangan;

  @override
  State<KetapelPage> createState() => _KetapelPageState();
}

class _Balon {
  _Balon(this.jawaban, this.posisi, this.kecepatan);

  final String jawaban;
  Offset posisi; // posisi ternormalisasi 0..1
  Offset kecepatan; // satuan ternormalisasi per detik
}

class _KetapelPageState extends State<KetapelPage>
    with SingleTickerProviderStateMixin {
  static const int _maksSoal = 10;
  static const int _detikAwal = 90;
  static const double _tarikMaks = 90;

  final math.Random _acak = math.Random();

  late List<KartuGame> _soal;
  late Ticker _ticker;
  Timer? _timer;

  Duration _terakhir = Duration.zero;
  Size _arena = Size.zero;

  int _index = 0;
  int _skor = 0;
  int _benar = 0;
  int _nyawa = 3;
  int _sisa = _detikAwal;
  int? _terpilih;
  bool _menunggu = false;
  bool _selesai = false;

  List<String> _pilihan = [];
  List<_Balon> _balon = [];

  Offset? _tarik;
  Offset? _batu;
  Offset _kecepatanBatu = Offset.zero;
  bool _batuTerbang = false;

  KartuGame get _kartu => _soal[_index];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    _mulaiUlang();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ticker.dispose();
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
    _tarik = null;
    _batu = null;
    _batuTerbang = false;
    _siapkanPilihan();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _selesai || _menunggu) return;
      setState(() => _sisa--);
      if (_sisa <= 0) _akhiri();
    });
    setState(() {});
  }

  void _siapkanPilihan() {
    final kunci = _kartu.belakang;
    final lain =
        widget.set.kartu
            .map((item) => item.belakang)
            .where((item) => item != kunci)
            .toSet()
            .toList()
          ..shuffle(_acak);

    final pilihan = <String>[kunci, ...lain.take(3)]..shuffle(_acak);
    _pilihan = pilihan;
    _siapkanBalon();
  }

  void _siapkanBalon() {
    _balon = List.generate(_pilihan.length, (i) {
      final sudut = _acak.nextDouble() * 2 * math.pi;
      final laju = 0.07 + _acak.nextDouble() * 0.08;
      // Sebar di area atas, jangan menutupi ketapel di bawah.
      final x = 0.18 + _acak.nextDouble() * 0.64;
      final y =
          0.16 +
          (i / math.max(_pilihan.length, 1)) * 0.42 +
          _acak.nextDouble() * 0.08;
      return _Balon(
        _pilihan[i],
        Offset(x, y.clamp(0.14, 0.68)),
        Offset(math.cos(sudut), math.sin(sudut)) * laju,
      );
    });
  }

  Offset get _titikKetapel => Offset(_arena.width / 2, _arena.height - 40);

  double get _jariBalon {
    if (_arena == Size.zero) return 48;
    return (_arena.shortestSide * 0.13).clamp(38.0, 58.0);
  }

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _terakhir).inMicroseconds / 1000000).clamp(
      0.0,
      0.05,
    );
    _terakhir = elapsed;
    if (!mounted || _selesai || _menunggu || _arena == Size.zero) return;
    setState(() => _perbarui(dt));
  }

  void _perbarui(double dt) {
    final w = _arena.width;
    final h = _arena.height;
    final r = _jariBalon;
    final rx = r / w;
    final ry = r / h;
    final batasBawah = (h - r - 76) / h;

    for (final balon in _balon) {
      final laju = balon.kecepatan.distance;
      final arah =
          math.atan2(balon.kecepatan.dy, balon.kecepatan.dx) +
          (_acak.nextDouble() - 0.5) * 2.6 * dt;
      balon.kecepatan = Offset(math.cos(arah), math.sin(arah)) * laju;

      var x = balon.posisi.dx + balon.kecepatan.dx * dt;
      var y = balon.posisi.dy + balon.kecepatan.dy * dt;
      if (x < rx) {
        x = rx;
        balon.kecepatan = Offset(-balon.kecepatan.dx, balon.kecepatan.dy);
      } else if (x > 1 - rx) {
        x = 1 - rx;
        balon.kecepatan = Offset(-balon.kecepatan.dx, balon.kecepatan.dy);
      }
      if (y < ry) {
        y = ry;
        balon.kecepatan = Offset(balon.kecepatan.dx, -balon.kecepatan.dy);
      } else if (y > batasBawah) {
        y = batasBawah;
        balon.kecepatan = Offset(balon.kecepatan.dx, -balon.kecepatan.dy);
      }
      balon.posisi = Offset(x, y);
    }

    if (_batuTerbang && _batu != null) {
      final baru = _batu! + _kecepatanBatu * dt;
      _kecepatanBatu += const Offset(0, 900) * dt;

      for (var i = 0; i < _balon.length; i++) {
        final balon = _balon[i];
        final pusat = Offset(balon.posisi.dx * w, balon.posisi.dy * h);
        if ((baru - pusat).distance <= r + 8) {
          _batuTerbang = false;
          _batu = null;
          _kecepatanBatu = Offset.zero;
          _jawab(balon.jawaban);
          return;
        }
      }

      if (baru.dx < -120 ||
          baru.dx > w + 120 ||
          baru.dy > h + 120 ||
          baru.dy < -h) {
        _batuTerbang = false;
        _batu = null;
        _kecepatanBatu = Offset.zero;
      } else {
        _batu = baru;
      }
    }
  }

  void _mulaiTarik(Offset lokal) {
    if (_selesai || _menunggu || _batuTerbang) return;
    final titik = _titikKetapel;
    if ((lokal - titik).distance > 170) return;

    var tarik = lokal - titik;
    if (tarik.dy < 0) tarik = Offset(tarik.dx, 0);
    if (tarik.distance > _tarikMaks) {
      tarik = tarik / tarik.distance * _tarikMaks;
    }
    setState(() {
      _tarik = tarik;
      _batu = titik + tarik;
    });
  }

  void _perbaruiTarik(Offset lokal) {
    if (_tarik == null || _batuTerbang) return;
    final titik = _titikKetapel;
    var tarik = lokal - titik;
    if (tarik.dy < 0) tarik = Offset(tarik.dx, 0);
    if (tarik.distance > _tarikMaks) {
      tarik = tarik / tarik.distance * _tarikMaks;
    }
    setState(() {
      _tarik = tarik;
      _batu = titik + tarik;
    });
  }

  void _lepasTarik() {
    if (_tarik == null || _batuTerbang) return;
    final tarik = _tarik!;
    setState(() {
      _tarik = null;
      if (tarik.distance < 14) {
        _batu = null;
        return;
      }
      _batu = _titikKetapel;
      _kecepatanBatu = -tarik * 9.0;
      _batuTerbang = true;
    });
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
      Future.delayed(const Duration(milliseconds: 620), () {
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
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _akhiri();
      });
      return;
    }
    Future.delayed(const Duration(milliseconds: 520), () {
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
      _batu = null;
      _batuTerbang = false;
      _kecepatanBatu = Offset.zero;
      _siapkanPilihan();
    });
  }

  Future<void> _akhiri() async {
    if (_selesai) return;
    _selesai = true;
    _timer?.cancel();
    setState(() {});
    if (!mounted) return;

    int? totalPoin;
    String? pesanGagal;
    try {
      final data = await JafunApi.kirimSkor(
        game: 'KETAPEL',
        score: _skor,
        durationSec: _detikAwal - math.max(_sisa, 0),
      );
      totalPoin = data['totalPoin'] as int?;
    } on ApiException catch (error) {
      pesanGagal = error.message;
    } catch (_) {
      pesanGagal = 'Skor belum tersimpan. Coba lagi nanti.';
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
            if (pesanGagal != null) ...[
              const SizedBox(height: 8),
              Text(
                pesanGagal,
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 13,
                  color: const Color(0xFFFFCDD2),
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
      _mulaiUlang();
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
                  'Tarik batu dari ketapel ke belakang, lalu lepaskan untuk menembak balon jawaban yang benar!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.baloo2(
                    fontSize: 12.5,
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
          _arena = Size(batasan.maxWidth, batasan.maxHeight);
          final r = _jariBalon;
          final titik = _titikKetapel;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (detail) => _mulaiTarik(detail.localPosition),
            onPanUpdate: (detail) => _perbaruiTarik(detail.localPosition),
            onPanEnd: (_) => _lepasTarik(),
            onPanCancel: _lepasTarik,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _KetapelPainter(
                      titik: titik,
                      batu: _batu,
                      menegang: _tarik != null,
                      selesai: _selesai,
                    ),
                  ),
                ),
                for (var i = 0; i < _balon.length; i++)
                  _buildBalon(i: i, radius: r, ukuran: _arena),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBalon({
    required int i,
    required double radius,
    required Size ukuran,
  }) {
    final balon = _balon[i];
    final jawaban = balon.jawaban;
    final terpilih = _terpilih == i;
    final kunci = _kartu.belakang;
    final warna = terpilih
        ? (jawaban == kunci ? const Color(0xFF6BCB77) : const Color(0xFFFF8B73))
        : const Color(0xFF5AA9F0);
    final bayangan = terpilih
        ? (jawaban == kunci ? const Color(0xFF3FA34D) : const Color(0xFFD1604A))
        : const Color(0xFF2B75B8);
    final pakaiAksara = teksAksara(jawaban);
    final diameter = radius * 2;

    return Positioned(
      left: balon.posisi.dx * ukuran.width - radius,
      top: balon.posisi.dy * ukuran.height - radius,
      width: diameter,
      height: diameter,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: warna,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [BoxShadow(color: bayangan, offset: const Offset(0, 4))],
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Text(
                jawaban,
                maxLines: 1,
                style: pakaiAksara
                    ? gayaAksara(radius * 0.9, Colors.white)
                    : GoogleFonts.baloo2(
                        fontSize: radius * 0.62,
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

class _KetapelPainter extends CustomPainter {
  _KetapelPainter({
    required this.titik,
    required this.batu,
    required this.menegang,
    required this.selesai,
  });

  final Offset titik;
  final Offset? batu;
  final bool menegang;
  final bool selesai;

  @override
  void paint(Canvas canvas, Size size) {
    if (selesai) return;
    final kiri = titik + const Offset(-16, -22);
    final kanan = titik + const Offset(16, -22);
    final ujungKaret = menegang ? (batu ?? titik) : titik;

    final kayu = Paint()
      ..color = const Color(0xFF7A4B22)
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final kayuMuda = Paint()
      ..color = const Color(0xFF9A6234)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Dahan ketapel.
    canvas.drawLine(titik + const Offset(0, 34), titik, kayu);
    canvas.drawLine(titik, kiri, kayu);
    canvas.drawLine(titik, kanan, kayu);
    canvas.drawLine(titik + const Offset(0, 20), titik, kayuMuda);

    // Karet.
    final karet = Paint()
      ..color = const Color(0xFFE08A00)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(kiri, ujungKaret, karet);
    canvas.drawLine(kanan, ujungKaret, karet);

    // Batu (di kantong saat ditarik, lalu meluncur sendiri setelah dilepas).
    final pusatBatu = batu ?? titik;
    final bayangan = Paint()..color = const Color(0x33000000);
    canvas.drawCircle(pusatBatu + const Offset(0, 3), 12, bayangan);
    final batuPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.4, -0.4),
        colors: [Color(0xFF9AA0A6), Color(0xFF5F6368)],
      ).createShader(Rect.fromCircle(center: pusatBatu, radius: 12));
    canvas.drawCircle(pusatBatu, 12, batuPaint);
    canvas.drawCircle(
      pusatBatu + const Offset(-4, -4),
      3,
      Paint()..color = const Color(0x66FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_KetapelPainter old) {
    return old.titik != titik ||
        old.batu != batu ||
        old.menegang != menegang ||
        old.selesai != selesai;
  }
}
