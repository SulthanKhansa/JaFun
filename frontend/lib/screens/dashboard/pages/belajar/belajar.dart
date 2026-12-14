import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import 'flashcard_tema.dart';
import 'materi_viewer.dart';
import 'set_detail.dart';
import 'set_editor.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kSoft = Color(0xFFFFE3A3);

class BelajarPage extends StatefulWidget {
  const BelajarPage({super.key});

  @override
  State<BelajarPage> createState() => _BelajarPageState();
}

class _BelajarPageState extends State<BelajarPage> {
  List<Map<String, dynamic>> _sets = const [];
  List<Map<String, dynamic>> _materi = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _error = null);
    try {
      final hasil = await Future.wait([
        JafunApi.flashcardSets(),
        JafunApi.materi(),
      ]);
      if (!mounted) return;
      setState(() {
        _sets = hasil[0]
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
        _materi = hasil[1]
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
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
    _load();
  }

  Future<void> _buatSet() async {
    final tersimpan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const SetEditorScreen()),
    );
    if (tersimpan == true) _load();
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
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildJudulPerpustakaan(),
            const SizedBox(height: 12),
            _buildPerpustakaan(),
            const SizedBox(height: 26),
            Text(
              'Modul Pembelajaran',
              style: GoogleFonts.baloo2(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _kBrown,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Materi PDF dari pengelola JaFun.',
              style: GoogleFonts.baloo2(fontSize: 13, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 12),
            _buildMateri(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ayo Belajar',
                style: GoogleFonts.baloo2(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: _kOrange,
                ),
              ),
              Text(
                'Pilih set flashcard atau baca modul.',
                style: GoogleFonts.baloo2(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _kBrown,
                ),
              ),
            ],
          ),
        ),
        const CircleAvatar(
          radius: 24,
          backgroundColor: Color(0xFFFFB400),
          child: Icon(Icons.pets_rounded, color: Colors.white, size: 26),
        ),
      ],
    );
  }

  Widget _buildJudulPerpustakaan() {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Perpustakaan Flashcard',
            style: GoogleFonts.baloo2(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _kBrown,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: _loading ? null : _buatSet,
          icon: const Icon(Icons.add_rounded, size: 20),
          label: Text(
            'Buat Set',
            style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
          ),
          style: TextButton.styleFrom(foregroundColor: _kOrange),
        ),
      ],
    );
  }

  Widget _buildPerpustakaan() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _kSoft, width: 2.5),
        ),
        child: Row(
          children: [
            const Icon(Icons.cloud_off_rounded, color: Color(0xFFD1604A)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _error!,
                style: GoogleFonts.baloo2(fontSize: 13.5, color: _kBrown),
              ),
            ),
            TextButton(onPressed: _load, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (_sets.isEmpty) {
      return _kotakKosong(
        ikon: Icons.style_rounded,
        judul: 'Belum ada set flashcard',
        pesan: 'Tekan "Buat Set" untuk membuat kumpulan kartu pertamamu.',
      );
    }

    return SizedBox(
      height: 178,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(bottom: 4),
        itemCount: _sets.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final set = _sets[index];
          return _buildKartuSet(set);
        },
      ),
    );
  }

  Widget _buildKartuSet(Map<String, dynamic> set) {
    final judul = (set['judul'] as String?) ?? 'Set';
    final tema = temaSet(judul);
    final jumlah = (set['jumlahKartu'] as num?)?.toInt() ?? 0;
    final selesai = (set['selesai'] as num?)?.toInt() ?? 0;
    final persen = (set['persen'] as num?)?.toInt() ?? 0;
    final resmi = set['resmi'] == true;

    return GestureDetector(
      onTap: () => _bukaSet(set),
      child: Container(
        width: 218,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: tema.lembut, width: 3),
          boxShadow: [BoxShadow(color: tema.lembut, offset: const Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: tema.utama.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.style_rounded, color: tema.utama, size: 22),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: resmi ? tema.lembut : const Color(0xFFFFF3D6),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    resmi ? 'Resmi' : 'Saya',
                    style: GoogleFonts.baloo2(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: resmi ? tema.gelap : _kOrange,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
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
            const Spacer(),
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
                      backgroundColor: tema.lembut,
                      color: tema.utama,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$persen%',
                  style: GoogleFonts.baloo2(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: tema.gelap,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMateri() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_materi.isEmpty) {
      return _kotakKosong(
        ikon: Icons.menu_book_rounded,
        judul: 'Belum ada modul',
        pesan: 'Modul PDF akan muncul di sini setelah diunggah admin.',
      );
    }

    return Column(
      children: [
        for (final item in _materi) ...[
          GestureDetector(
            onTap: () => _bukaMateri(item),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _kSoft, width: 2.5),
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
                          (item['judul'] as String?) ?? 'Modul',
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
                            if ((item['deskripsi'] as String?)?.isNotEmpty ?? false)
                              item['deskripsi'] as String,
                            formatUkuran((item['ukuran'] as num?)?.toInt() ?? 0),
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
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _kotakKosong({
    required IconData ikon,
    required String judul,
    required String pesan,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kSoft, width: 2.5),
      ),
      child: Row(
        children: [
          Icon(ikon, color: _kOrange, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: GoogleFonts.baloo2(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _kBrown,
                  ),
                ),
                Text(
                  pesan,
                  style: GoogleFonts.baloo2(
                    fontSize: 12.5,
                    color: Colors.grey.shade700,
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
