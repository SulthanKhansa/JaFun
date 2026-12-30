import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import 'game_data.dart';

/// Block Blast: susun balok di papan 8x8. Setiap kali satu baris/kolom penuh,
/// muncul bonus kuis aksara dari set flashcard yang dipilih.
class BlockBlastPage extends StatefulWidget {
  const BlockBlastPage({super.key, required this.set, this.tantangan = false});

  final SetGame set;
  final bool tantangan;

  @override
  State<BlockBlastPage> createState() => _BlockBlastPageState();
}

class _Potongan {
  const _Potongan(this.bentuk, this.warna);

  final List<List<int>> bentuk;
  final int warna;

  int get baris => bentuk.length;
  int get kolom => bentuk.first.length;
  int get jumlah =>
      bentuk.expand((baris) => baris).where((nilai) => nilai == 1).length;
}

class _BlockBlastPageState extends State<BlockBlastPage> {
  static const int _ukuran = 8;
  static const int _detikAwal = 90;

  static const List<List<List<int>>> _bentukDasar = [
    [
      [1],
    ],
    [
      [1, 1],
    ],
    [
      [1],
      [1],
    ],
    [
      [1, 1, 1],
    ],
    [
      [1],
      [1],
      [1],
    ],
    [
      [1, 1, 1, 1],
    ],
    [
      [1],
      [1],
      [1],
      [1],
    ],
    [
      [1, 1],
      [1, 1],
    ],
    [
      [1, 1, 1],
      [1, 1, 1],
    ],
    [
      [1, 0],
      [1, 0],
      [1, 1],
    ],
    [
      [0, 1],
      [0, 1],
      [1, 1],
    ],
    [
      [1, 1, 1],
      [1, 0, 0],
    ],
    [
      [1, 1, 1],
      [0, 0, 1],
    ],
    [
      [1, 1, 1],
      [0, 1, 0],
    ],
    [
      [0, 1, 1],
      [1, 1, 0],
    ],
    [
      [1, 1, 0],
      [0, 1, 1],
    ],
    [
      [1, 1],
      [1, 0],
    ],
  ];

  static const List<Color> _warna = [
    Color(0xFFFFF1D6),
    Color(0xFFFF8B73),
    Color(0xFFFFC53D),
    Color(0xFF6BCB77),
    Color(0xFF5AA9F0),
    Color(0xFFB388EB),
  ];

  static const List<Color> _bayangan = [
    Color(0xFFFFF1D6),
    Color(0xFFD1604A),
    Color(0xFFD19A00),
    Color(0xFF3F9952),
    Color(0xFF2B75B8),
    Color(0xFF8B5FC7),
  ];

  final math.Random _acak = math.Random();
  final GlobalKey _gridKey = GlobalKey();

  late List<List<int>> _papan;
  late List<_Potongan?> _tray;
  Timer? _timer;

  int? _seret;
  int? _hoverBaris;
  int? _hoverKolom;
  bool _hoverMuat = false;
  int _skor = 0;
  int _garis = 0;
  int _sisa = _detikAwal;
  bool _selesai = false;
  bool _bonus = false;

  @override
  void initState() {
    super.initState();
    _siapkan();
    _pasangTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _siapkan() {
    _papan = List.generate(_ukuran, (_) => List.filled(_ukuran, 0));
    _tray = _buatTray();
    _seret = null;
    _hoverBaris = null;
    _hoverKolom = null;
    _hoverMuat = false;
    _skor = 0;
    _garis = 0;
    _sisa = _detikAwal;
    _selesai = false;
    _bonus = false;
  }

  void _pasangTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _selesai) return;
      setState(() => _sisa--);
      if (_sisa <= 0) _akhiri();
    });
  }

  void _mulaiUlang() {
    _timer?.cancel();
    _pasangTimer();
    setState(_siapkan);
  }

  List<_Potongan?> _buatTray() {
    return List.generate(3, (_) {
      final bentuk = _bentukDasar[_acak.nextInt(_bentukDasar.length)];
      return _Potongan(bentuk, 1 + _acak.nextInt(5));
    });
  }

  bool _muat(_Potongan potongan, int baris, int kolom) {
    if (baris + potongan.baris > _ukuran) return false;
    if (kolom + potongan.kolom > _ukuran) return false;
    for (var r = 0; r < potongan.baris; r++) {
      for (var c = 0; c < potongan.kolom; c++) {
        if (potongan.bentuk[r][c] != 1) continue;
        if (_papan[baris + r][kolom + c] != 0) return false;
      }
    }
    return true;
  }

  bool _bisaDitempatkan(_Potongan potongan) {
    for (var r = 0; r < _ukuran; r++) {
      for (var c = 0; c < _ukuran; c++) {
        if (_muat(potongan, r, c)) return true;
      }
    }
    return false;
  }

  bool get _masihAdaLangkah => _tray.whereType<_Potongan>().any(
    (potongan) => _bisaDitempatkan(potongan),
  );

  /// Ubah posisi jari (koordinat global) menjadi sel papan.
  ({int baris, int kolom})? _selDariGlobal(Offset global) {
    final box = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final lokal = box.globalToLocal(global);
    const jarak = 3.0;
    final sisi = (box.size.width - jarak * (_ukuran - 1)) / _ukuran;
    final langkah = sisi + jarak;
    final kolom = (lokal.dx / langkah).floor().clamp(0, _ukuran - 1);
    final baris = (lokal.dy / langkah).floor().clamp(0, _ukuran - 1);
    return (baris: baris, kolom: kolom);
  }

  Offset _titikPotongan(int indeks, Offset umpanBalik) {
    final potongan = _tray[indeks];
    if (potongan == null) return umpanBalik;
    return umpanBalik -
        Offset(
          potongan.kolom * _langkahUmpan / 2,
          potongan.baris * _langkahUmpan / 2,
        );
  }

  void _perbaruiHover(int indeks, Offset global) {
    final sel = _selDariGlobal(_titikPotongan(indeks, global));
    final potongan = _tray[indeks];
    if (sel == null || potongan == null) {
      _bersihkanHover();
      return;
    }
    final muat = _muat(potongan, sel.baris, sel.kolom);
    if (_hoverBaris == sel.baris &&
        _hoverKolom == sel.kolom &&
        _hoverMuat == muat) {
      return;
    }
    setState(() {
      _hoverBaris = sel.baris;
      _hoverKolom = sel.kolom;
      _hoverMuat = muat;
    });
  }

  void _bersihkanHover() {
    if (_hoverBaris == null && _hoverKolom == null) return;
    setState(() {
      _hoverBaris = null;
      _hoverKolom = null;
      _hoverMuat = false;
    });
  }

  void _tempatkan(int indeks, int baris, int kolom) {
    if (_selesai || _bonus) return;
    final potongan = _tray[indeks];
    if (potongan == null) return;

    if (!_muat(potongan, baris, kolom)) {
      _pesan('Balok tidak muat di sana.');
      return;
    }

    for (var r = 0; r < potongan.baris; r++) {
      for (var c = 0; c < potongan.kolom; c++) {
        if (potongan.bentuk[r][c] == 1) {
          _papan[baris + r][kolom + c] = potongan.warna;
        }
      }
    }

    final barisPenuh = <int>[];
    for (var r = 0; r < _ukuran; r++) {
      if (_papan[r].every((nilai) => nilai != 0)) barisPenuh.add(r);
    }
    final kolomPenuh = <int>[];
    for (var c = 0; c < _ukuran; c++) {
      var penuh = true;
      for (var r = 0; r < _ukuran; r++) {
        if (_papan[r][c] == 0) {
          penuh = false;
          break;
        }
      }
      if (penuh) kolomPenuh.add(c);
    }

    for (final r in barisPenuh) {
      for (var c = 0; c < _ukuran; c++) {
        _papan[r][c] = 0;
      }
    }
    for (final c in kolomPenuh) {
      for (var r = 0; r < _ukuran; r++) {
        _papan[r][c] = 0;
      }
    }

    final dibersihkan = barisPenuh.length + kolomPenuh.length;
    final tambahan = potongan.jumlah * 2 + dibersihkan * 25;

    setState(() {
      _skor += tambahan;
      _garis += dibersihkan;
      _tray[indeks] = null;
      _seret = null;
      _hoverBaris = null;
      _hoverKolom = null;
      _hoverMuat = false;
      if (_tray.every((item) => item == null)) {
        _tray = _buatTray();
      }
    });

    if (dibersihkan > 0) {
      _kuisBonus(dibersihkan);
    }
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(teks),
        duration: const Duration(milliseconds: 1200),
      ),
    );
  }

  Future<void> _kuisBonus(int jumlahGaris) async {
    if (_selesai || _bonus) return;
    _bonus = true;
    _timer?.cancel();

    final kartu = List<KartuGame>.from(widget.set.kartu)..shuffle(_acak);
    if (kartu.isEmpty) {
      _bonus = false;
      _pasangTimer();
      return;
    }
    final soal = kartu.first;
    final kunci = soal.belakang;
    final lain =
        widget.set.kartu
            .map((item) => item.belakang)
            .where((item) => item != kunci)
            .toSet()
            .toList()
          ..shuffle(_acak);
    final pilihan = <String>[kunci, ...lain.take(3)]..shuffle(_acak);
    final opsi = pilihan;

    final benar = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: const BorderSide(color: Color(0xFFFFC53D), width: 3),
        ),
        title: Text(
          'Bonus Kuis!',
          textAlign: TextAlign.center,
          style: GoogleFonts.baloo2(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: const Color(0xFFE08A00),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$jumlahGaris garis pecah! Jawab benar untuk +25 poin.',
              textAlign: TextAlign.center,
              style: GoogleFonts.baloo2(
                fontSize: 14,
                color: const Color(0xFF5A4A3A),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3D6),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFFFC53D), width: 2.5),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  soal.depan,
                  style: teksAksara(soal.depan)
                      ? gayaAksara(52, const Color(0xFFE08A00))
                      : GoogleFonts.baloo2(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFE08A00),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Apa bacaan aksara ini?',
              style: GoogleFonts.baloo2(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF5A4A3A),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: opsi.map((jawaban) {
                return SizedBox(
                  width: 120,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, jawaban == kunci),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5AA9F0),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: Text(
                      jawaban,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.baloo2(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    _bonus = false;

    if (benar == true) {
      setState(() => _skor += 25);
      _pesan('Benar! +25 poin');
    } else {
      _pesan('Belum tepat. Jawabannya: $kunci');
    }

    if (_selesai) return;
    _pasangTimer();
  }

  Future<void> _akhiri() async {
    if (_selesai) return;
    _selesai = true;
    _timer?.cancel();
    setState(() {});

    int? totalPoin;
    String? pesanGagal;
    try {
      final data = await JafunApi.kirimSkor(
        game: 'BLOCK_BLAST',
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
          side: const BorderSide(color: Color(0xFFFFC53D), width: 3),
        ),
        title: Text(
          'Permainan Selesai',
          textAlign: TextAlign.center,
          style: GoogleFonts.baloo2(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: const Color(0xFFE08A00),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$_skor',
              style: GoogleFonts.baloo2(
                fontSize: 52,
                height: 1.0,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFE08A00),
              ),
            ),
            Text(
              'poin • $_garis garis dibersihkan',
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
                  color: const Color(0xFFD1604A),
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
              style: GoogleFonts.baloo2(color: Colors.grey.shade700),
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
            colors: [Color(0xFFFFF3D6), Color(0xFFFFE3D3)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              children: [
                _buildTopBar(),
                const SizedBox(height: 14),
                _buildScoreRow(),
                const SizedBox(height: 10),
                Text(
                  'Set: ${widget.set.judul}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.baloo2(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 12),
                _buildBoard(),
                const SizedBox(height: 14),
                _buildTray(),
                const SizedBox(height: 10),
                Text(
                  'Seret balok ke papan, lalu lepaskan di posisi yang pas.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.baloo2(
                    fontSize: 13,
                    color: const Color(0xFF5A4A3A),
                  ),
                ),
              ],
            ),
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
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFFFD966), width: 2.5),
          ),
          child: IconButton(
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: Color(0xFFE08A00),
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        Expanded(
          child: Text(
            'Block Blast Jawa',
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFE08A00),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFFFD966), width: 2.5),
          ),
          child: IconButton(
            tooltip: 'Acak ulang (saat tidak ada langkah)',
            icon: Icon(
              Icons.refresh_rounded,
              color: _masihAdaLangkah
                  ? Colors.grey.shade400
                  : const Color(0xFFE08A00),
            ),
            onPressed: (_masihAdaLangkah || _selesai) ? null : _mulaiUlang,
          ),
        ),
      ],
    );
  }

  Widget _buildScoreRow() {
    return Row(
      children: [
        Expanded(child: _scoreBox(Icons.star_rounded, 'Skor', '$_skor')),
        const SizedBox(width: 8),
        Expanded(child: _scoreBox(Icons.timer_rounded, 'Waktu', _waktu)),
        const SizedBox(width: 8),
        Expanded(child: _scoreBox(Icons.grid_view_rounded, 'Garis', '$_garis')),
      ],
    );
  }

  Widget _scoreBox(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFD966), width: 2.5),
        boxShadow: const [
          BoxShadow(color: Color(0xFFFFE3A3), offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFFFFB400), size: 20),
          Text(
            label,
            style: GoogleFonts.baloo2(
              fontSize: 11,
              height: 1.0,
              color: Colors.grey.shade600,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.baloo2(
              fontSize: 18,
              height: 1.1,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFE08A00),
            ),
          ),
        ],
      ),
    );
  }

  bool _termasukHover(int r, int c) {
    final hr = _hoverBaris;
    final hc = _hoverKolom;
    final indeks = _seret;
    if (hr == null || hc == null || indeks == null) return false;
    final potongan = _tray[indeks];
    if (potongan == null) return false;
    final dr = r - hr;
    final dc = c - hc;
    if (dr < 0 || dc < 0 || dr >= potongan.baris || dc >= potongan.kolom) {
      return false;
    }
    return potongan.bentuk[dr][dc] == 1;
  }

  Widget _buildBoard() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFFFFD966), width: 3),
            boxShadow: const [
              BoxShadow(color: Color(0xFFE6B84A), offset: Offset(0, 6)),
            ],
          ),
          child: AspectRatio(
            aspectRatio: 1,
            child: DragTarget<int>(
              onWillAcceptWithDetails: (details) {
                setState(() => _seret = details.data);
                return true;
              },
              onMove: (details) => _perbaruiHover(details.data, details.offset),
              onLeave: (_) => _bersihkanHover(),
              onAcceptWithDetails: (details) {
                final sel = _selDariGlobal(
                  _titikPotongan(details.data, details.offset),
                );
                final indeks = details.data;
                setState(() {
                  _seret = null;
                  _hoverBaris = null;
                  _hoverKolom = null;
                  _hoverMuat = false;
                });
                if (sel != null) {
                  _tempatkan(indeks, sel.baris, sel.kolom);
                }
              },
              builder: (context, kandidat, ditolak) {
                return GridView.count(
                  key: _gridKey,
                  crossAxisCount: _ukuran,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 3,
                  crossAxisSpacing: 3,
                  children: List.generate(_ukuran * _ukuran, (index) {
                    final r = index ~/ _ukuran;
                    final c = index % _ukuran;
                    final nilai = _papan[r][c];
                    final hover = _termasukHover(r, c);
                    final indeks = _seret;
                    final potongan = indeks == null ? null : _tray[indeks];
                    final warnaHover = !hover
                        ? null
                        : _hoverMuat
                        ? _warna[potongan?.warna ?? 1]
                        : const Color(0xFFFFB1A6);
                    return Container(
                      decoration: BoxDecoration(
                        color: warnaHover ?? _warna[nilai],
                        borderRadius: BorderRadius.circular(7),
                        border: hover
                            ? Border.all(
                                color: _hoverMuat
                                    ? const Color(0xFF3F9952)
                                    : const Color(0xFFD1604A),
                                width: 2,
                              )
                            : null,
                        boxShadow: (nilai == 0 && warnaHover == null)
                            ? null
                            : [
                                BoxShadow(
                                  color: warnaHover != null
                                      ? (_hoverMuat
                                            ? _bayangan[potongan?.warna ?? 1]
                                            : const Color(0xFFD1604A))
                                      : _bayangan[nilai],
                                  offset: const Offset(0, 2),
                                ),
                              ],
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTray() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(_tray.length, (index) {
          final potongan = _tray[index];
          return SizedBox(
            width: 76,
            height: 76,
            child: potongan == null
                ? const SizedBox.shrink()
                : Draggable<int>(
                    data: index,
                    dragAnchorStrategy: pointerDragAnchorStrategy,
                    maxSimultaneousDrags: (_selesai || _bonus) ? 0 : 1,
                    feedbackOffset: Offset(
                      -potongan.kolom * _langkahUmpan / 2,
                      -potongan.baris * _langkahUmpan / 2,
                    ),
                    feedback: Material(
                      color: Colors.transparent,
                      child: Opacity(
                        opacity: 0.9,
                        child: _buildPratinjau(
                          potongan,
                          ukuranKotak: _ukuranUmpanBalik,
                        ),
                      ),
                    ),
                    childWhenDragging: Opacity(
                      opacity: 0.25,
                      child: _buildPratinjau(potongan),
                    ),
                    onDragEnd: (_) {
                      if (!mounted) return;
                      setState(() {
                        _seret = null;
                        _hoverBaris = null;
                        _hoverKolom = null;
                        _hoverMuat = false;
                      });
                    },
                    child: Center(child: _buildPratinjau(potongan)),
                  ),
          );
        }),
      ),
    );
  }

  static const double _ukuranUmpanBalik = 28;
  static const double _langkahUmpan = 30;

  Widget _buildPratinjau(_Potongan potongan, {double ukuranKotak = 18}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: potongan.bentuk.map((baris) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: baris.map((nilai) {
            final terisi = nilai == 1;
            return Container(
              width: ukuranKotak,
              height: ukuranKotak,
              margin: const EdgeInsets.all(1),
              decoration: BoxDecoration(
                color: terisi ? _warna[potongan.warna] : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
                boxShadow: terisi
                    ? [
                        BoxShadow(
                          color: _bayangan[potongan.warna],
                          offset: const Offset(0, 1.5),
                        ),
                      ]
                    : null,
              ),
            );
          }).toList(),
        );
      }).toList(),
    );
  }
}
