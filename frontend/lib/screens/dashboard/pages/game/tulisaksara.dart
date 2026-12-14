import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import 'game_data.dart';

class TulisAksaraPage extends StatefulWidget {
  // Jika true, halaman dipakai dari Smart Board: hanya mode tulis di layar
  // (tidak ada kamera, galeri, ataupun pilihan mode).
  final bool modeSmartBoard;

  // Nama siswa yang sedang mendapat giliran (opsional, dari Smart Board)
  final String? namaSiswa;

  // Set flashcard yang dipakai sebagai soal. Jika null, memakai contoh aksara.
  final SetGame? set;

  const TulisAksaraPage({
    super.key,
    this.modeSmartBoard = false,
    this.namaSiswa,
    this.set,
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
  int _akurasi = 0;
  int _index = 0;
  int _skor = 0;

  String? _fotoPath;
  List<DrawnLine> lines = [];
  DrawnLine? currentLine;

  KartuGame get _target => _kartu[_index % _kartu.length];

  @override
  void initState() {
    super.initState();
    _kartu = List<KartuGame>.from(widget.set?.kartu ?? _contoh)..shuffle(_acak);
    _isTulisLayar = widget.modeSmartBoard;
  }

  // ---------- Aksi ----------

  Future<void> _pilihFoto() async {
    try {
      final hasil = await FilePicker.pickFiles(
        type: FileType.image,
      );
      if (!mounted || hasil.isEmpty) return;
      final path = hasil.first.path;
      if (path == null) return;
      setState(() {
        _fotoPath = path;
        _benar = null;
      });
    } catch (_) {
      if (!mounted) return;
      _pesan('Gagal membuka foto. Coba lagi ya.');
    }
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

    // Simulasi penilaian AI. Model asli belum tersedia, jadi hasilnya dummy:
    // tulisan dianggap terbaca jika goresannya cukup banyak.
    await Future.delayed(const Duration(milliseconds: 1600));
    if (!mounted) return;

    final totalTitik = lines.fold<int>(
      0,
      (total, garis) => total + garis.points.length,
    );
    final benar = _isTulisLayar
        ? totalTitik >= 25
        : _fotoPath != null;

    setState(() {
      _isMemproses = false;
      _benar = benar;
      _akurasi = benar ? 86 + _acak.nextInt(12) : 38 + _acak.nextInt(22);
      if (benar && !widget.modeSmartBoard) _skor += 15;
    });

    if (benar) {
      _kirimSkor();
    }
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Benar! +15 poin. Total poin: $total'),
          backgroundColor: const Color(0xFF3FA34D),
        ),
      );
    } on ApiException {
      // Penilaian tetap tampil walau skor gagal disimpan.
    }
  }

  void _bersihkan() {
    setState(() {
      lines.clear();
      currentLine = null;
      _fotoPath = null;
      _benar = null;
      _akurasi = 0;
    });
  }

  void _berikutnya() {
    setState(() {
      _index++;
      _benar = null;
      _akurasi = 0;
      _fotoPath = null;
      lines.clear();
      currentLine = null;
    });
  }

  void _gantiMode(bool tulisLayar) {
    setState(() {
      _isTulisLayar = tulisLayar;
      _benar = null;
      _akurasi = 0;
      _fotoPath = null;
      lines.clear();
      currentLine = null;
    });
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks)),
    );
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(context),
                const SizedBox(height: 16),
                _buildTargetCard(),
                const SizedBox(height: 16),
                if (!_isTulisLayar && _benar == null) ...[
                  _buildLangkah(),
                  const SizedBox(height: 16),
                ],
                _buildAreaKerja(),
                const SizedBox(height: 16),
                _buildAksi(),
                const SizedBox(height: 18),
                if (!widget.modeSmartBoard) ...[
                  _buildToggleMode(),
                  const SizedBox(height: 16),
                ],
                _buildTips(),
                const SizedBox(height: 12),
              ],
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFD36B), Color(0xFFFFA94D)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0xFFC98A00), offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Text(
            _isTulisLayar
                ? 'Tulislah aksara ini di layar:'
                : 'Tulislah aksara ini di bukumu:',
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    target.depan,
                    style: pakaiAksara
                        ? gayaAksara(58, const Color(0xFFE08A00))
                        : GoogleFonts.baloo2(
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFFE08A00),
                          ),
                  ),
                ),
                Text(
                  'dibaca: ${target.belakang}',
                  style: GoogleFonts.baloo2(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF5A4A3A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Aksara ${(_index % _kartu.length) + 1} dari ${_kartu.length}',
            style: GoogleFonts.baloo2(
              fontSize: 13,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLangkah() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFE3A3), width: 2.5),
        boxShadow: const [
          BoxShadow(color: Color(0xFFFFE3A3), offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        children: [
          _langkah('1', 'Tulis di buku dengan pensil yang tebal', const Color(0xFFFF8B73)),
          _langkah('2', 'Foto tulisanmu sampai terlihat jelas', const Color(0xFF5AA9F0)),
          _langkah('3', 'Periksa dan lihat hasil penilaiannya', const Color(0xFF6BCB77)),
        ],
      ),
    );
  }

  Widget _langkah(String nomor, String teks, Color warna) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
            child: Text(
              nomor,
              style: GoogleFonts.baloo2(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              teks,
              style: GoogleFonts.baloo2(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.1,
                color: const Color(0xFF5A4A3A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAreaKerja() {
    return Container(
      height: widget.modeSmartBoard ? 340 : 240,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF9CC4F0), width: 3),
      ),
      child: _isMemproses
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFFE08A00)),
                  SizedBox(height: 10),
                  Text(
                    'Menganalisis tulisan...',
                    style: TextStyle(fontWeight: FontWeight.bold),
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

    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            benar ? Icons.verified_rounded : Icons.error_outline_rounded,
            size: 52,
            color: warna,
          ),
          const SizedBox(height: 6),
          Text(
            benar ? 'Tulisanmu dikenali!' : 'Belum terbaca dengan jelas',
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: warna,
            ),
          ),
          const SizedBox(height: 4),
          if (benar) ...[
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
            Text(
              'Kecocokan $_akurasi%',
              style: GoogleFonts.baloo2(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ] else
            Text(
              'Coba tulis lebih besar, tebal, dan di tengah papan.',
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
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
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
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.add_a_photo_rounded,
          size: 60,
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
      ],
    );
  }

  Widget _buildAksi() {
    if (_isMemproses) return const SizedBox.shrink();

    if (_benar != null) {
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

    return Column(
      children: [
        _buildTombol(
          label: _fotoPath == null ? 'Ambil / Pilih Foto' : 'Ganti Foto',
          icon: Icons.photo_camera_rounded,
          color: const Color(0xFF5AA9F0),
          shadow: const Color(0xFF2B75B8),
          onTap: _pilihFoto,
        ),
        const SizedBox(height: 12),
        _buildTombol(
          label: 'Periksa Foto',
          icon: Icons.fact_check_rounded,
          color: const Color(0xFFFF8B73),
          shadow: const Color(0xFFD1604A),
          onTap: _periksa,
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
  }) {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 5))],
      ),
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 26),
        label: Text(
          label,
          style: GoogleFonts.baloo2(
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
      ),
    );
  }

  Widget _buildToggleMode() {
    return Container(
      padding: const EdgeInsets.all(6),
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
                padding: const EdgeInsets.symmetric(vertical: 12),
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
                      color: !_isTulisLayar ? Colors.white : Colors.grey,
                    ),
                    const SizedBox(width: 8),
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
                padding: const EdgeInsets.symmetric(vertical: 12),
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
                      color: _isTulisLayar ? Colors.white : Colors.grey,
                    ),
                    const SizedBox(width: 8),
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
      teksTips =
          'Tips: tulis aksaranya di papan dengan jari atau pen, lalu tekan Koreksi Tulisan.';
    } else if (_isTulisLayar) {
      teksTips = 'Tips: gunakan jarimu untuk menggambar aksara di layar.';
    } else {
      teksTips =
          'Tips: taruh bukumu di tempat yang terang supaya fotonya jelas!';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFCF8A), width: 2.5),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lightbulb_rounded,
            color: Color(0xFFE08A00),
            size: 28,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              teksTips,
              style: GoogleFonts.baloo2(
                fontSize: 15,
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
