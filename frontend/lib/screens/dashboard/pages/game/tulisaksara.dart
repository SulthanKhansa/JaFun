import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';

class TulisAksaraPage extends StatefulWidget {
  // Jika true, halaman dipakai dari Smart Board: hanya mode tulis di layar
  // (tidak ada kamera, galeri, ataupun pilihan mode).
  final bool modeSmartBoard;

  // Nama siswa yang sedang mendapat giliran (opsional, dari Smart Board)
  final String? namaSiswa;

  const TulisAksaraPage({
    super.key,
    this.modeSmartBoard = false,
    this.namaSiswa,
  });

  @override
  State<TulisAksaraPage> createState() => _TulisAksaraPageState();
}

class _TulisAksaraPageState extends State<TulisAksaraPage> {
  // State untuk Toggle Mode (false = Kamera, true = Tulis Layar)
  late bool _isTulisLayar;

  // State untuk Simulasi Proses AI
  bool _isMemproses = false;
  bool _sudahSelesai = false;

  // Data untuk Canvas (Tulis Layar)
  List<DrawnLine> lines = [];
  DrawnLine? currentLine;

  // Contoh soal: MACAN = ma + ca + na + pangkon
  static const List<List<String>> _hurufAksara = [
    ['\uA9A9', 'ma'],
    ['\uA995', 'ca'],
    ['\uA9A4', 'na'],
  ];

  static const List<Color> _warna = [
    Color(0xFFFF8B73),
    Color(0xFF5AA9F0),
    Color(0xFF6BCB77),
  ];

  @override
  void initState() {
    super.initState();
    // Dari Smart Board langsung mode tulis layar; dari HP siswa mulai dengan mode kamera
    _isTulisLayar = widget.modeSmartBoard;
  }

  // Fungsi Simulasi Scan Kamera
  void _prosesScanKamera() {
    setState(() => _isMemproses = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return; // halaman sudah ditutup, jangan setState
      setState(() {
        _isMemproses = false;
        _sudahSelesai = true;
      });
      _kirimSkor();
    });
  }

  // Fungsi Simulasi Koreksi Tulis Layar
  void _prosesKoreksiLayar() {
    if (lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tulis dulu aksaranya di papan!')),
      );
      return;
    }
    setState(() => _isMemproses = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() {
        _isMemproses = false;
        _sudahSelesai = true;
      });
      _kirimSkor();
    });
  }

  // Di Smart Board guru yang memegang perangkat, jadi skor tidak dikirim.
  Future<void> _kirimSkor() async {
    if (widget.modeSmartBoard) return;
    try {
      final data = await JafunApi.kirimSkor(
        game: 'TULIS_AKSARA',
        score: 15,
        durationSec: 30,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Benar! +15 poin. Total poin: ${data['totalPoin']}'),
          backgroundColor: const Color(0xFF3FA34D),
        ),
      );
    } on ApiException {
      // Penilaian tetap tampil walau skor gagal disimpan.
    }
  }

  // Fungsi Hapus Canvas
  void _hapusCanvas() {
    setState(() {
      lines.clear();
      _sudahSelesai = false;
    });
  }

  // Ganti mode (kamera / tulis layar) sekaligus mengosongkan canvas
  void _gantiMode(bool tulisLayar) {
    setState(() {
      _isTulisLayar = tulisLayar;
      lines.clear();
      _sudahSelesai = false;
    });
  }

  // Logika Menggambar
  void _onPanStart(DragStartDetails details) {
    if (_isMemproses || _sudahSelesai) return;
    setState(() {
      currentLine = DrawnLine(points: [details.localPosition]);
      lines.add(currentLine!);
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_isMemproses || _sudahSelesai) return;
    setState(() {
      currentLine?.points.add(details.localPosition);
    });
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
            Positioned(top: -40, left: -40, child: _bubble(140, const Color(0xFFBFE0FF))),
            Positioned(bottom: -50, right: -30, child: _bubble(160, const Color(0xFFFFB5A0))),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTopBar(context),
                    const SizedBox(height: 18),
                    _buildTargetCard(),
                    const SizedBox(height: 18),

                    // Langkah-langkah hanya tampil di mode kamera
                    if (!_isTulisLayar) ...[
                      _buildLangkah(),
                      const SizedBox(height: 18),
                    ],

                    // AREA KERJA (kamera atau canvas)
                    _buildAreaKerja(),

                    const SizedBox(height: 18),

                    // TOMBOL AKSI
                    if (!_isMemproses && !_sudahSelesai) ...[
                      _buildTombol(
                        label: _isTulisLayar ? 'Koreksi Tulisan' : 'Ambil Foto',
                        icon: _isTulisLayar ? Icons.check_circle_rounded : Icons.photo_camera_rounded,
                        color: const Color(0xFFFF8B73),
                        shadow: const Color(0xFFD1604A),
                        onTap: _isTulisLayar ? _prosesKoreksiLayar : _prosesScanKamera,
                      ),
                      if (!_isTulisLayar) ...[
                        const SizedBox(height: 14),
                        _buildTombol(
                          label: 'Pilih dari Galeri',
                          icon: Icons.photo_library_rounded,
                          color: const Color(0xFF5AA9F0),
                          shadow: const Color(0xFF2B75B8),
                          onTap: _prosesScanKamera, // simulasi sama
                        ),
                      ],
                    ],

                    // TOMBOL SETELAH SELESAI
                    if (_sudahSelesai) ...[
                      _buildTombol(
                        label: 'Coba Lagi',
                        icon: Icons.refresh_rounded,
                        color: const Color(0xFF6BCB77),
                        shadow: const Color(0xFF3FA34D),
                        onTap: () {
                          setState(() {
                            _sudahSelesai = false;
                            lines.clear();
                          });
                        },
                      ),
                      // Khusus Smart Board: kembali ke daftar siswa untuk giliran berikutnya
                      if (widget.modeSmartBoard) ...[
                        const SizedBox(height: 14),
                        _buildTombol(
                          label: 'Siswa Berikutnya',
                          icon: Icons.groups_rounded,
                          color: const Color(0xFF5AA9F0),
                          shadow: const Color(0xFF2B75B8),
                          onTap: () => Navigator.pop(context),
                        ),
                      ],
                    ],

                    const SizedBox(height: 20),

                    // PILIHAN MODE: disembunyikan di Smart Board karena tidak ada kamera
                    if (!widget.modeSmartBoard) ...[
                      _buildToggleMode(),
                      const SizedBox(height: 18),
                    ],

                    _buildTips(),
                    const SizedBox(height: 20),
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
    // Di Smart Board, judul menampilkan siswa yang sedang giliran
    final String judul = widget.namaSiswa != null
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
            icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFE08A00)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        Expanded(
          child: Text(
            judul,
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 28,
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
              const Icon(Icons.star_rounded, color: Color(0xFFFFB400), size: 20),
              const SizedBox(width: 2),
              Text(
                '+15',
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

  // 2. KARTU TARGET
  Widget _buildTargetCard() {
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
            _isTulisLayar ? 'Tulislah aksara ini di layar:' : 'Tulislah aksara ini di bukumu:',
            style: GoogleFonts.baloo2(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Text(
                  '\uA9A9\uA995\uA9A4\uA9C0', // ma + ca + na + pangkon
                  style: GoogleFonts.notoSansJavanese(fontSize: 56, color: const Color(0xFFE08A00)),
                ),
                Text(
                  'dibaca: Macan',
                  style: GoogleFonts.baloo2(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF5A4A3A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_hurufAksara.length, (i) {
              return Container(
                width: 70,
                margin: const EdgeInsets.symmetric(horizontal: 5),
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: _warna[i],
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: _warna[i].withOpacity(0.5), offset: const Offset(0, 3))],
                ),
                child: Column(
                  children: [
                    Text(
                      _hurufAksara[i][0],
                      style: GoogleFonts.notoSansJavanese(fontSize: 28, color: Colors.white),
                    ),
                    Text(
                      _hurufAksara[i][1],
                      style: GoogleFonts.baloo2(
                        fontSize: 16,
                        height: 1.0,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // 3. LANGKAH-LANGKAH (hanya mode kamera)
  Widget _buildLangkah() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFE3A3), width: 2.5),
        boxShadow: const [BoxShadow(color: Color(0xFFFFE3A3), offset: Offset(0, 5))],
      ),
      child: Column(
        children: [
          _langkah('1', 'Tulis di buku dengan pensil yang tebal', const Color(0xFFFF8B73)),
          _langkah('2', 'Foto tulisanmu sampai terlihat jelas', const Color(0xFF5AA9F0)),
          _langkah('3', 'Kirim dan tunggu penilaian dari sistem', const Color(0xFF6BCB77)),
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
              style: GoogleFonts.baloo2(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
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

  // 4. AREA KERJA (berganti antara foto dan canvas)
  Widget _buildAreaKerja() {
    return Container(
      // Di Smart Board areanya dibuat lebih tinggi agar leluasa menulis
      height: widget.modeSmartBoard ? 340 : 220,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF9CC4F0), width: 3),
      ),
      child: _isMemproses
          // Tampilan loading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFFE08A00)),
                  SizedBox(height: 10),
                  Text('Menganalisis...', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            )
          : _sudahSelesai
              // Tampilan hasil
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('ꦩꦕꦤ꧀', style: GoogleFonts.notoSansJavanese(fontSize: 70, color: const Color(0xFFE08A00))),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check_circle, color: Color(0xFF6BCB77)),
                        const SizedBox(width: 6),
                        Text('Benar!', style: GoogleFonts.baloo2(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF6BCB77))),
                      ],
                    ),
                  ],
                )
              // Tampilan input (canvas atau kamera)
              : _isTulisLayar
                  ? _buildCanvas()
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add_a_photo_rounded, size: 60, color: Color(0xFF9CC4F0)),
                        const SizedBox(height: 6),
                        Text('Foto tulisanmu muncul di sini', style: GoogleFonts.baloo2(fontSize: 17, fontWeight: FontWeight.w700, color: const Color(0xFF5A4A3A))),
                      ],
                    ),
    );
  }

  // Canvas untuk menggambar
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
                child: Container(color: Colors.transparent), // agar GestureDetector mendeteksi seluruh area
              ),
            ),
          ),
        ),
        // Tombol hapus canvas
        Positioned(
          top: 10,
          right: 10,
          child: IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: _hapusCanvas,
            style: IconButton.styleFrom(backgroundColor: Colors.white),
          ),
        ),
      ],
    );
  }

  // 5. TOMBOL AKSI
  Widget _buildTombol({
    required String label,
    required IconData icon,
    required Color color,
    required Color shadow,
    required VoidCallback onTap,
  }) {
    return Container(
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

  // 6. PILIHAN MODE (hanya di HP siswa)
  Widget _buildToggleMode() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFD966), width: 2.5),
        boxShadow: const [BoxShadow(color: Color(0xFFFFE3A3), offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _gantiMode(false),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: !_isTulisLayar ? const Color(0xFFE08A00) : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.camera_alt_rounded, color: !_isTulisLayar ? Colors.white : Colors.grey),
                    const SizedBox(width: 8),
                    Text('Mode Scan', style: GoogleFonts.baloo2(fontWeight: FontWeight.bold, color: !_isTulisLayar ? Colors.white : Colors.grey)),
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
                  color: _isTulisLayar ? const Color(0xFFE08A00) : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.edit_rounded, color: _isTulisLayar ? Colors.white : Colors.grey),
                    const SizedBox(width: 8),
                    Text('Mode Tulis', style: GoogleFonts.baloo2(fontWeight: FontWeight.bold, color: _isTulisLayar ? Colors.white : Colors.grey)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 7. TIPS
  Widget _buildTips() {
    String teksTips;
    if (widget.modeSmartBoard) {
      teksTips = 'Tips: tulis aksaranya di papan dengan jari atau pen, lalu tekan Koreksi Tulisan.';
    } else if (_isTulisLayar) {
      teksTips = 'Tips: Gunakan jarimu untuk menggambar aksara di layar.';
    } else {
      teksTips = 'Tips: taruh bukumu di tempat yang terang supaya fotonya jelas!';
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
          const Icon(Icons.lightbulb_rounded, color: Color(0xFFE08A00), size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              teksTips,
              style: GoogleFonts.baloo2(fontSize: 15, height: 1.1, color: const Color(0xFF5A4A3A)),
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
      ..color = const Color(0xFF5A4A3A) // warna tinta coklat
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8.0 // ketebalan garis
      ..style = PaintingStyle.stroke;

    for (var line in lines) {
      if (line.points.length < 2) {
        if (line.points.isNotEmpty) canvas.drawCircle(line.points.first, 4.0, paint);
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