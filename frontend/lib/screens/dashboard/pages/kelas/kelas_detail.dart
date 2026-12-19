import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import '../belajar/flashcard_tema.dart';
import '../belajar/materi_viewer.dart';
import '../belajar/set_detail.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kBlue = Color(0xFF1E78D0);
const _kBlueSoft = Color(0xFFEAF5FF);
const _kCoral = Color(0xFFFF8B73);

/// Isi satu kelas guru yang diikuti siswa: set flashcard dan modul PDF.
class KelasDetailScreen extends StatefulWidget {
  const KelasDetailScreen({
    super.key,
    required this.kelasId,
    required this.namaKelas,
    this.namaGuru,
    this.kode,
  });

  final String kelasId;
  final String namaKelas;
  final String? namaGuru;
  final String? kode;

  @override
  State<KelasDetailScreen> createState() => _KelasDetailScreenState();
}

class _KelasDetailScreenState extends State<KelasDetailScreen> {
  List<Map<String, dynamic>> _sets = const [];
  List<Map<String, dynamic>> _materi = const [];
  bool _memuat = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _memuat = true;
        _error = null;
      });
    }
    try {
      final hasil = await Future.wait([
        JafunApi.flashcardSets(),
        JafunApi.materi(),
      ]);
      if (!mounted) return;
      setState(() {
        _sets = hasil[0]
            .whereType<Map>()
            .map((item) => item.cast<String, dynamic>())
            .where((item) => item['kelasId'] == widget.kelasId)
            .toList();
        _materi = hasil[1]
            .whereType<Map>()
            .map((item) => item.cast<String, dynamic>())
            .where((item) => item['kelasId'] == widget.kelasId)
            .toList();
        _memuat = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _memuat = false;
      });
    }
  }

  Future<void> _bukaSet(Map<String, dynamic> set) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SetDetailScreen(
          setId: set['id'] as String,
          judul: (set['judul'] as String?) ?? 'Set Flashcard',
        ),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _bukaMateri(Map<String, dynamic> materi) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MateriViewerScreen(
          id: (materi['id'] as num).toInt(),
          judul: (materi['judul'] as String?) ?? 'Modul',
        ),
      ),
    );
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
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                _buildHeader(context),
                const SizedBox(height: 18),
                _buildInfoKelas(),
                const SizedBox(height: 22),
                if (_memuat)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: CircularProgressIndicator(color: _kOrange),
                    ),
                  )
                else if (_error != null)
                  _buildKotakPesan(
                    ikon: Icons.cloud_off_rounded,
                    judul: 'Gagal memuat kelas',
                    pesan: '$_error\nTarik ke bawah untuk mencoba lagi.',
                    warna: const Color(0xFFD1604A),
                  )
                else ...[
                  _buildJudulBagian(
                    'Flashcard',
                    'Kartu belajar dari guru kelasmu',
                    Icons.style_rounded,
                  ),
                  const SizedBox(height: 10),
                  if (_sets.isEmpty)
                    _buildKotakPesan(
                      ikon: Icons.style_rounded,
                      judul: 'Belum ada flashcard',
                      pesan:
                          'Guru belum menambahkan flashcard untuk kelas ini. '
                          'Coba cek lagi nanti.',
                      warna: _kBlue,
                    )
                  else
                    ..._sets.map(_buildKartuSet),
                  const SizedBox(height: 22),
                  _buildJudulBagian(
                    'Modul',
                    'Materi PDF dari guru kelasmu',
                    Icons.menu_book_rounded,
                  ),
                  const SizedBox(height: 10),
                  if (_materi.isEmpty)
                    _buildKotakPesan(
                      ikon: Icons.menu_book_rounded,
                      judul: 'Belum ada modul',
                      pesan:
                          'Guru belum mengunggah modul untuk kelas ini. '
                          'Coba cek lagi nanti.',
                      warna: _kCoral,
                    )
                  else
                    ..._materi.map(_buildKartuMateri),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Material(
          color: Colors.white,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: () => Navigator.pop(context),
            customBorder: const CircleBorder(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFFE3A3), width: 2.5),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: _kOrange,
                size: 24,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kelas ${widget.namaKelas}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.baloo2(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  color: _kOrange,
                ),
              ),
              Text(
                'Flashcard dan modul dari gurumu',
                style: GoogleFonts.baloo2(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _kBrown,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoKelas() {
    final guru = widget.namaGuru;
    final kode = widget.kode;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kBlueSoft,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF9CC4F0), width: 3),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.school_rounded, color: _kBlue, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  guru == null || guru.isEmpty ? 'Kelas guru' : 'Guru $guru',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.baloo2(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _kBrown,
                  ),
                ),
                if (kode != null && kode.isNotEmpty)
                  Text(
                    'Kode kelas: $kode',
                    style: GoogleFonts.baloo2(
                      fontSize: 12.5,
                      color: Colors.black54,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJudulBagian(String judul, String keterangan, IconData ikon) {
    return Row(
      children: [
        Icon(ikon, size: 20, color: _kOrange),
        const SizedBox(width: 6),
        Text(
          judul,
          style: GoogleFonts.baloo2(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: _kBrown,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            keterangan,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.baloo2(
              fontSize: 12,
              color: Colors.grey.shade700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKartuSet(Map<String, dynamic> set) {
    final judul = (set['judul'] as String?) ?? 'Set Flashcard';
    final jumlah = (set['jumlahKartu'] as num?)?.toInt() ?? 0;
    final selesai = (set['selesai'] as num?)?.toInt() ?? 0;
    final persen = (set['persen'] as num?)?.toInt() ?? 0;

    return GestureDetector(
      onTap: () => _bukaSet(set),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF9CC4F0), width: 3),
          boxShadow: const [
            BoxShadow(color: Color(0xFFBFE0FF), offset: Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _kBlueSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.style_rounded,
                    color: _kBlue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    judul,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.baloo2(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                      color: _kBrown,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF9CC4F0),
                  size: 26,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '$jumlah kartu • $selesai dikuasai',
              style: GoogleFonts.baloo2(
                fontSize: 12,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: persen / 100,
                      minHeight: 8,
                      backgroundColor: _kBlueSoft,
                      color: _kBlue,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$persen%',
                  style: GoogleFonts.baloo2(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: _kBlue,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKartuMateri(Map<String, dynamic> materi) {
    final judul = (materi['judul'] as String?) ?? 'Modul';
    final deskripsi = (materi['deskripsi'] as String?) ?? '';
    final ukuran = (materi['ukuran'] as num?)?.toInt() ?? 0;

    return GestureDetector(
      onTap: () => _bukaMateri(materi),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFFD0C4), width: 2.5),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFFFE4DD),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.picture_as_pdf_rounded,
                color: Color(0xFFD1604A),
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.baloo2(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _kBrown,
                    ),
                  ),
                  Text(
                    [
                      if (deskripsi.isNotEmpty) deskripsi,
                      formatUkuran(ukuran),
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.baloo2(
                      fontSize: 12.5,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 18,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKotakPesan({
    required IconData ikon,
    required String judul,
    required String pesan,
    required Color warna,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: warna.withValues(alpha: 0.4), width: 2.5),
      ),
      child: Row(
        children: [
          Icon(ikon, color: warna, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: GoogleFonts.baloo2(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _kBrown,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  pesan,
                  style: GoogleFonts.baloo2(
                    fontSize: 13,
                    height: 1.3,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
