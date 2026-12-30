import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../services/aksara_foto.dart';
import '../../../../services/aksara_ke_latin.dart';
import '../../../../services/aksara_model.dart';
import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import 'crop_foto.dart';
import 'game_data.dart';

class TulisAksaraPage extends StatefulWidget {
  // Jika true, halaman dipakai dari Smart Board: hanya mode tulis di layar
  // (tidak ada kamera, galeri, ataupun pilihan mode).
  final bool modeSmartBoard;

  // Nama siswa yang sedang mendapat giliran (opsional, dari Smart Board)
  final String? namaSiswa;

  // Set flashcard yang dipakai sebagai soal. Jika null, memakai contoh aksara.
  final SetGame? set;

  // Pembaca aksara opsional (untuk tes). Jika null, memakai [AksaraModel.instance].
  final PembacaAksara? pembaca;

  const TulisAksaraPage({
    super.key,
    this.modeSmartBoard = false,
    this.namaSiswa,
    this.set,
    this.pembaca,
  });

  @override
  State<TulisAksaraPage> createState() => _TulisAksaraPageState();
}

class _TulisAksaraPageState extends State<TulisAksaraPage> {
  // Contoh aksara ketika belum ada set yang dipilih (misalnya Smart Board).
  static const List<KartuGame> _contoh = [
    KartuGame(depan: '\uA9B2', belakang: 'ha'),
    KartuGame(depan: '\uA9A4', belakang: 'na'),
    KartuGame(depan: '\uA995', belakang: 'ca'),
    KartuGame(depan: '\uA9AB', belakang: 'ra'),
    KartuGame(depan: '\uA9A9', belakang: 'ma'),
    KartuGame(depan: '\uA9A7', belakang: 'ka'),
  ];

  final math.Random _acak = math.Random();

  late bool _isTulisLayar;
  late List<KartuGame> _kartu;

  bool _isMemproses = false;
  bool? _benar;
  int _index = 0;
  int _skor = 0;

  String? _fotoPath;
  FotoSumber? _fotoSumber;
  Rect _fotoCrop = const Rect.fromLTWH(0, 0, 1, 1);
  List<DrawnLine> lines = [];
  DrawnLine? currentLine;

  // Hasil pembacaan model untuk mode tulis di layar.
  String? _bacaanAksara;
  String? _bacaanLatin;
  List<String> _kandidat = const [];
  double? _keyakinan;

  KartuGame get _target => _kartu[_index % _kartu.length];

  PembacaAksara get _pembaca => widget.pembaca ?? AksaraModel.instance;

  @override
  void initState() {
    super.initState();
    _kartu = List<KartuGame>.from(widget.set?.kartu ?? _contoh)..shuffle(_acak);
    _isTulisLayar = widget.modeSmartBoard;
  }

  // ---------- Aksi ----------

  Future<void> _pilihFoto() async {
    if (_isMemproses) return;
    final sumber = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_rounded,
                  color: Color(0xFF5AA9F0),
                ),
                title: Text(
                  'Ambil Foto dari Kamera',
                  style: GoogleFonts.baloo2(fontWeight: FontWeight.w700),
                ),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_rounded,
                  color: Color(0xFFE08A00),
                ),
                title: Text(
                  'Pilih dari Galeri',
                  style: GoogleFonts.baloo2(fontWeight: FontWeight.w700),
                ),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (!mounted || sumber == null) return;

    try {
      final hasil = await ImagePicker().pickImage(
        source: sumber,
        imageQuality: 95,
        maxWidth: 2400,
        maxHeight: 2400,
      );
      if (!mounted || hasil == null) return;
      await _muatDanPotong(hasil.path);
    } catch (_) {
      if (!mounted) return;
      _pesan('Gagal membuka foto. Coba lagi ya.');
    }
  }

  Future<void> _muatDanPotong(String path) async {
    setState(() => _isMemproses = true);
    try {
      final sumber = await siapkanFotoSumber(path);
      if (!mounted) return;
      setState(() => _isMemproses = false);
      final crop = await Navigator.of(context).push<Rect>(
        MaterialPageRoute(
          builder: (_) => CropFotoPage(
            path: sumber.path,
            lebar: sumber.lebar,
            tinggi: sumber.tinggi,
          ),
        ),
      );
      if (!mounted || crop == null) return;
      await _pasangFoto(sumber, crop);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isMemproses = false);
      _pesan('Gagal membuka foto. Coba lagi ya.');
    }
  }

  Future<void> _pasangFoto(FotoSumber sumber, Rect crop) async {
    if (!mounted) return;
    setState(() => _isMemproses = true);
    try {
      final pratinjau = await potongFoto(sumber.path, crop);
      if (!mounted) return;
      setState(() {
        _fotoSumber = sumber;
        _fotoCrop = crop;
        _fotoPath = pratinjau;
        _isMemproses = false;
        _benar = null;
        _bacaanAksara = null;
        _bacaanLatin = null;
        _kandidat = const [];
        _keyakinan = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isMemproses = false);
      _pesan('Gagal menyiapkan potongan foto. Coba lagi ya.');
    }
  }

  Future<void> _potongUlang() async {
    final sumber = _fotoSumber;
    if (sumber == null) {
      await _pilihFoto();
      return;
    }
    final crop = await Navigator.of(context).push<Rect>(
      MaterialPageRoute(
        builder: (_) => CropFotoPage(
          path: sumber.path,
          lebar: sumber.lebar,
          tinggi: sumber.tinggi,
          initialCrop: _fotoCrop,
        ),
      ),
    );
    if (!mounted || crop == null) return;
    await _pasangFoto(sumber, crop);
  }

  Future<void> _periksa() async {
    if (_isMemproses) return;

    if (_isTulisLayar) {
      if (lines.isEmpty) {
        _pesan('Tulis dulu aksaranya di papan!');
        return;
      }
    } else if (_fotoPath == null) {
      _pesan('Ambil atau pilih foto tulisanmu dulu.');
      return;
    }

    setState(() => _isMemproses = true);

    if (_isTulisLayar) {
      await _periksaTulisanLayar();
      return;
    }
    await _periksaFoto();
  }

  Future<void> _periksaTulisanLayar() async {
    try {
      final hasil = await _pembaca.baca(
        lines.map((garis) => List<Offset>.from(garis.points)).toList(),
      );
      await _terapkanHasil(hasil);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isMemproses = false);
      _pesan('Model aksara belum bisa dijalankan di perangkat ini.');
    }
  }

  Future<void> _periksaFoto() async {
    try {
      final sumber = _fotoSumber;
      final hasil = sumber == null
          ? const HasilAksara(aksara: '', keyakinan: 0)
          : await _pembaca.bacaFoto(sumber.path, crop: _fotoCrop);
      await _terapkanHasil(hasil);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isMemproses = false);
      _pesan('Foto belum bisa dibaca. Coba foto yang lebih jelas.');
    }
  }

  Future<void> _terapkanHasil(HasilAksara hasil) async {
    if (!mounted) return;

    final latin = AksaraKeLatin.bacaUtama(hasil.aksara);
    final kandidat = AksaraKeLatin.kandidat(hasil.aksara);
    final cocok =
        hasil.aksara.isNotEmpty &&
        (kandidat.any((kata) => _samaKata(kata, _target.belakang)) ||
            _samaKata(latin, _target.belakang));

    setState(() {
      _isMemproses = false;
      _benar = cocok;
      _bacaanAksara = hasil.aksara;
      _bacaanLatin = latin;
      _kandidat = kandidat;
      _keyakinan = hasil.keyakinan;
      if (cocok && !widget.modeSmartBoard) _skor += 15;
    });

    if (hasil.aksara.isEmpty) {
      _pesan(
        _isTulisLayar
            ? 'Tulisan belum terbaca. Coba tulis lebih besar dan jelas.'
            : 'Tulisan belum terlihat jelas, coba foto lebih dekat dan terang',
      );
    } else if (cocok) {
      _kirimSkor();
    }
  }

  bool _samaKata(String a, String b) {
    String normal(String teks) => teks
        .toLowerCase()
        .replaceAll('\u00E8', '\u00E9')
        .replaceAll('\u00EA', 'e')
        .replaceAll(RegExp(r'[^a-z\u00E9]'), '');
    final kiri = normal(a);
    return kiri.isNotEmpty && kiri == normal(b);
  }

  Future<void> _kirimSkor() async {
    if (widget.modeSmartBoard) return;
    try {
      final data = await JafunApi.kirimSkor(
        game: 'TULIS_AKSARA',
        score: 15,
        durationSec: 30,
      );
      if (!mounted) return;
      final total = data['totalPoin'];
      final pesan = total != null
          ? 'Benar! Total poin: $total'
          : 'Benar! Skor tersimpan.';
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(pesan),
          backgroundColor: const Color(0xFF3FA34D),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: const Color(0xFFD1604A),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Jawaban benar, tetapi skor belum tersimpan.'),
          backgroundColor: Color(0xFFD1604A),
        ),
      );
    }
  }

  void _bersihkan() {
    setState(() {
      lines.clear();
      currentLine = null;
      _fotoPath = null;
      _fotoSumber = null;
      _fotoCrop = const Rect.fromLTWH(0, 0, 1, 1);
      _benar = null;
      _bacaanAksara = null;
      _bacaanLatin = null;
      _kandidat = const [];
      _keyakinan = null;
    });
  }

  void _berikutnya() {
    setState(() {
      _index++;
      _benar = null;
      _fotoPath = null;
      _fotoSumber = null;
      _fotoCrop = const Rect.fromLTWH(0, 0, 1, 1);
      lines.clear();
      currentLine = null;
      _bacaanAksara = null;
      _bacaanLatin = null;
      _kandidat = const [];
      _keyakinan = null;
    });
  }

  void _gantiMode(bool tulisLayar) {
    setState(() {
      _isTulisLayar = tulisLayar;
      _benar = null;
      _fotoPath = null;
      _fotoSumber = null;
      _fotoCrop = const Rect.fromLTWH(0, 0, 1, 1);
      lines.clear();
      currentLine = null;
      _bacaanAksara = null;
      _bacaanLatin = null;
      _kandidat = const [];
      _keyakinan = null;
    });
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  // ---------- Menggambar ----------

  void _onPanStart(DragStartDetails details) {
    if (_isMemproses || _benar != null) return;
    setState(() {
      currentLine = DrawnLine(points: [details.localPosition]);
      lines.add(currentLine!);
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_isMemproses || _benar != null) return;
    setState(() {
      currentLine?.points.add(details.localPosition);
    });
  }

  // ---------- Tampilan ----------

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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final layarPendek = constraints.maxHeight < 620;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTopBar(context),
                    const SizedBox(height: 8),
                    _buildTargetCard(),
                    const SizedBox(height: 10),
                    Expanded(child: _buildAreaKerja()),
                    const SizedBox(height: 10),
                    _buildAksi(),
                    if (!widget.modeSmartBoard) ...[
                      const SizedBox(height: 8),
                      _buildToggleMode(),
                    ],
                    if (!layarPendek) ...[
                      const SizedBox(height: 8),
                      _buildTips(),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final judul = widget.namaSiswa != null
        ? 'Giliran ${widget.namaSiswa}'
        : 'Tulis Aksara';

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
            judul,
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFE08A00),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFD966), width: 2.5),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.star_rounded,
                color: Color(0xFFFFB400),
                size: 20,
              ),
              const SizedBox(width: 2),
              Text(
                widget.modeSmartBoard ? '+15' : '$_skor',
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

  Widget _buildTargetCard() {
    final target = _target;
    final pakaiAksara = teksAksara(target.depan);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFD36B), Color(0xFFFFA94D)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0xFFC98A00), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _isTulisLayar
                      ? 'Tulislah aksara ini di layar:'
                      : 'Tulislah aksara ini di bukumu:',
                  style: GoogleFonts.baloo2(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                '${(_index % _kartu.length) + 1}/${_kartu.length}',
                style: GoogleFonts.baloo2(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      target.depan,
                      maxLines: 1,
                      style: pakaiAksara
                          ? gayaAksara(38, const Color(0xFFE08A00))
                          : GoogleFonts.baloo2(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFFE08A00),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'dibaca: ${target.belakang}',
                    textAlign: TextAlign.right,
                    style: GoogleFonts.baloo2(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF5A4A3A),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAreaKerja() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF9CC4F0), width: 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: _isMemproses
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: Color(0xFFE08A00)),
                  const SizedBox(height: 10),
                  Text(
                    _isTulisLayar
                        ? 'Menganalisis tulisan...'
                        : 'Memproses foto...',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            )
          : _benar != null
          ? _buildHasil()
          : _isTulisLayar
          ? _buildCanvas()
          : _buildScan(),
    );
  }

  Widget _buildHasil() {
    final benar = _benar == true;
    final warna = benar ? const Color(0xFF3FA34D) : const Color(0xFFD1604A);
    final aksara = _bacaanAksara;
    final latin = _bacaanLatin;
    final keyakinan = _keyakinan;
    final kandidatLain = _kandidat
        .where((kata) => latin == null || kata != latin)
        .take(3)
        .toList();
    final adaBacaan = aksara != null && aksara.isNotEmpty;

    String judul;
    if (benar) {
      judul = 'Tulisanmu cocok!';
    } else if (adaBacaan) {
      judul = 'Belum cocok dengan soal';
    } else {
      judul = 'Belum terbaca dengan jelas';
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            benar ? Icons.verified_rounded : Icons.error_outline_rounded,
            size: 46,
            color: warna,
          ),
          const SizedBox(height: 4),
          Text(
            judul,
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: warna,
            ),
          ),
          if (adaBacaan) ...[
            const SizedBox(height: 6),
            Text(
              'Model membaca:',
              style: GoogleFonts.baloo2(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
            if (teksAksara(aksara))
              Text(
                aksara,
                textAlign: TextAlign.center,
                style: gayaAksara(26, const Color(0xFFE08A00)),
              ),
            Text(
              '"${latin ?? ''}"',
              textAlign: TextAlign.center,
              style: GoogleFonts.baloo2(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF5A4A3A),
              ),
            ),
            if (keyakinan != null)
              Text(
                'Keyakinan model ${(keyakinan * 100).round()}%'
                '${keyakinan < 0.5 ? ' (kurang yakin)' : ''}',
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 13,
                  color: keyakinan < 0.5
                      ? const Color(0xFFD1604A)
                      : Colors.grey.shade600,
                ),
              ),
            if (kandidatLain.isNotEmpty)
              Text(
                'Kemungkinan lain: ${kandidatLain.join(', ')}',
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),
          ] else if (benar) ...[
            Text(
              '${_target.depan}  •  ${_target.belakang}',
              textAlign: TextAlign.center,
              style: teksAksara(_target.depan)
                  ? gayaAksara(30, const Color(0xFFE08A00))
                  : GoogleFonts.baloo2(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFE08A00),
                    ),
            ),
          ] else
            Text(
              _isTulisLayar
                  ? 'Coba tulis lebih besar, tebal, dan di tengah papan.'
                  : 'Tulisan belum terlihat jelas. Coba foto lebih dekat, '
                        'terang, dan bingkai hanya tulisannya.',
              textAlign: TextAlign.center,
              style: GoogleFonts.baloo2(
                fontSize: 14,
                height: 1.3,
                color: const Color(0xFF5A4A3A),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCanvas() {
    return Stack(
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: (_) => currentLine = null,
              child: CustomPaint(
                painter: DrawingPainter(lines: lines),
                child: Container(color: Colors.transparent),
              ),
            ),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: _bersihkan,
            style: IconButton.styleFrom(backgroundColor: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildScan() {
    if (_fotoPath != null) {
      return Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(25),
              child: Image.file(
                File(_fotoPath!),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stack) => _placeholderScan(),
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 8,
            child: IconButton(
              tooltip: 'Potong ulang',
              icon: const Icon(
                Icons.crop_free_rounded,
                color: Color(0xFFE08A00),
              ),
              onPressed: _potongUlang,
              style: IconButton.styleFrom(backgroundColor: Colors.white),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: _bersihkan,
              style: IconButton.styleFrom(backgroundColor: Colors.white),
            ),
          ),
        ],
      );
    }
    return _placeholderScan();
  }

  Widget _placeholderScan() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.add_a_photo_rounded,
            size: 48,
            color: Color(0xFF9CC4F0),
          ),
          const SizedBox(height: 6),
          Text(
            'Foto tulisanmu muncul di sini',
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF5A4A3A),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tulis tebal di kertas putih (pensil 2B atau spidol), foto dari '
            'atas, cahaya merata, bingkai hanya tulisannya.',
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 13,
              height: 1.2,
              color: const Color(0xFF7A6A5A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAksi() {
    if (_isMemproses) return const SizedBox.shrink();

    if (_benar != null) {
      if (!_isTulisLayar) {
        final benar = _benar == true;
        if (!benar) {
          return Row(
            children: [
              Expanded(
                child: _buildTombol(
                  label: 'Potong Ulang',
                  icon: Icons.crop_free_rounded,
                  color: const Color(0xFF5AA9F0),
                  shadow: const Color(0xFF2B75B8),
                  onTap: _potongUlang,
                  rapat: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildTombol(
                  label: 'Foto Ulang',
                  icon: Icons.photo_camera_rounded,
                  color: const Color(0xFFFF8B73),
                  shadow: const Color(0xFFD1604A),
                  onTap: _pilihFoto,
                  rapat: true,
                ),
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(
              child: _buildTombol(
                label: 'Coba Lagi',
                icon: Icons.refresh_rounded,
                color: const Color(0xFF6BCB77),
                shadow: const Color(0xFF3FA34D),
                onTap: _bersihkan,
                rapat: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildTombol(
                label: 'Berikutnya',
                icon: Icons.arrow_forward_rounded,
                color: const Color(0xFF5AA9F0),
                shadow: const Color(0xFF2B75B8),
                onTap: _berikutnya,
                rapat: true,
              ),
            ),
          ],
        );
      }
      return Column(
        children: [
          _buildTombol(
            label: 'Coba Lagi',
            icon: Icons.refresh_rounded,
            color: const Color(0xFF6BCB77),
            shadow: const Color(0xFF3FA34D),
            onTap: _bersihkan,
          ),
          const SizedBox(height: 12),
          if (widget.modeSmartBoard)
            _buildTombol(
              label: 'Siswa Berikutnya',
              icon: Icons.groups_rounded,
              color: const Color(0xFF5AA9F0),
              shadow: const Color(0xFF2B75B8),
              onTap: () => Navigator.pop(context),
            )
          else
            _buildTombol(
              label: 'Aksara Berikutnya',
              icon: Icons.arrow_forward_rounded,
              color: const Color(0xFF5AA9F0),
              shadow: const Color(0xFF2B75B8),
              onTap: _berikutnya,
            ),
        ],
      );
    }

    if (_isTulisLayar) {
      return _buildTombol(
        label: 'Koreksi Tulisan',
        icon: Icons.check_circle_rounded,
        color: const Color(0xFFFF8B73),
        shadow: const Color(0xFFD1604A),
        onTap: _periksa,
      );
    }

    return Row(
      children: [
        Expanded(
          child: _buildTombol(
            label: _fotoPath == null ? 'Ambil Foto' : 'Ganti Foto',
            icon: Icons.photo_camera_rounded,
            color: const Color(0xFF5AA9F0),
            shadow: const Color(0xFF2B75B8),
            onTap: _pilihFoto,
            rapat: true,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildTombol(
            label: 'Periksa',
            icon: Icons.fact_check_rounded,
            color: const Color(0xFFFF8B73),
            shadow: const Color(0xFFD1604A),
            onTap: _periksa,
            rapat: true,
          ),
        ),
      ],
    );
  }

  Widget _buildTombol({
    required String label,
    required IconData icon,
    required Color color,
    required Color shadow,
    required VoidCallback onTap,
    bool rapat = false,
  }) {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 5))],
      ),
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: rapat ? 22 : 26),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.baloo2(
            fontSize: rapat ? 15 : 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: rapat
              ? const EdgeInsets.symmetric(horizontal: 10)
              : const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
      ),
    );
  }

  Widget _buildToggleMode() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFD966), width: 2.5),
        boxShadow: const [
          BoxShadow(color: Color(0xFFFFE3A3), offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _gantiMode(false),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: !_isTulisLayar
                      ? const Color(0xFFE08A00)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.camera_alt_rounded,
                      size: 20,
                      color: !_isTulisLayar ? Colors.white : Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Mode Scan',
                      style: GoogleFonts.baloo2(
                        fontWeight: FontWeight.bold,
                        color: !_isTulisLayar ? Colors.white : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => _gantiMode(true),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: _isTulisLayar
                      ? const Color(0xFFE08A00)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.edit_rounded,
                      size: 20,
                      color: _isTulisLayar ? Colors.white : Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Mode Tulis',
                      style: GoogleFonts.baloo2(
                        fontWeight: FontWeight.bold,
                        color: _isTulisLayar ? Colors.white : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTips() {
    String teksTips;
    if (widget.modeSmartBoard) {
      teksTips = 'Tips: tulis aksaranya di papan dengan jari atau pen, lalu tekan Koreksi Tulisan.';
    } else if (_isTulisLayar) {
      teksTips = 'Tips: gunakan jarimu untuk menggambar aksara di layar.';
    } else {
      teksTips =
          'Tulis tebal di kertas putih (pensil 2B atau spidol), foto dari '
          'atas, cahaya merata, bingkai hanya tulisannya.';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFCF8A), width: 2),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lightbulb_rounded,
            color: Color(0xFFE08A00),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              teksTips,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.baloo2(
                fontSize: 13,
                height: 1.1,
                color: const Color(0xFF5A4A3A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// KELAS UNTUK MENYIMPAN GARIS CANVAS
// ==========================================
class DrawnLine {
  final List<Offset> points;
  DrawnLine({required this.points});
}

class DrawingPainter extends CustomPainter {
  final List<DrawnLine> lines;
  DrawingPainter({required this.lines});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF5A4A3A)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8.0
      ..style = PaintingStyle.stroke;

    for (var line in lines) {
      if (line.points.length < 2) {
        if (line.points.isNotEmpty) {
          canvas.drawCircle(line.points.first, 4.0, paint);
        }
      } else {
        final path = Path();
        path.moveTo(line.points.first.dx, line.points.first.dy);
        for (int i = 1; i < line.points.length; i++) {
          path.lineTo(line.points[i].dx, line.points[i].dy);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
