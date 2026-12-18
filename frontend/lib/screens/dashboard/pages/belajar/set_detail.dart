import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import 'flashcard_mode.dart';
import 'flashcard_tema.dart';
import 'quiz_mode.dart';
import 'set_editor.dart';
import 'study_mode.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kSoft = Color(0xFFFFE3A3);
const _kKrem = Color(0xFFFFF3D6);

class SetDetailScreen extends StatefulWidget {
  const SetDetailScreen({
    super.key,
    required this.setId,
    required this.judul,
  });

  final String setId;
  final String judul;

  @override
  State<SetDetailScreen> createState() => _SetDetailScreenState();
}

class _SetDetailScreenState extends State<SetDetailScreen> {
  Map<String, dynamic>? _set;
  List<Map<String, dynamic>> _kartu = const [];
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
      final data = await JafunApi.flashcardSetDetail(widget.setId);
      if (!mounted) return;
      setState(() {
        _set = data;
        _kartu = (data['kartu'] as List<dynamic>? ?? const [])
            .map((item) => (item as Map).cast<String, dynamic>())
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

  String get _judul => (_set?['judul'] as String?) ?? widget.judul;

  Future<void> _bukaMode(Widget halaman) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => halaman),
    );
    _load();
  }

  Future<void> _ubah() async {
    final tersimpan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SetEditorScreen(
          id: widget.setId,
          judulAwal: _judul,
          deskripsiAwal: (_set?['deskripsi'] as String?) ?? '',
          kartuAwal: _kartu,
        ),
      ),
    );
    if (tersimpan == true) _load();
  }

  Future<void> _hapus() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Hapus set?',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Set "$_judul" beserta semua kartunya akan dihapus permanen.',
          style: GoogleFonts.baloo2(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD1604A),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    try {
      await JafunApi.hapusSet(widget.setId);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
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
          _judul,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.baloo2(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: _kBrown,
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 42, color: _kOrange),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(fontSize: 14, color: _kBrown),
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }

    final set = _set!;
    final tema = temaSet(_judul);
    final jumlah = (set['jumlahKartu'] as num?)?.toInt() ?? _kartu.length;
    final selesai = (set['selesai'] as num?)?.toInt() ?? 0;
    final persen = (set['persen'] as num?)?.toInt() ?? 0;
    final resmi = set['resmi'] == true;
    final milikSaya = set['milikSaya'] == true;
    final kosong = _kartu.isEmpty;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [tema.utama, tema.gelap],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: tema.utama.withOpacity(0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.24),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        resmi
                            ? 'Set Resmi'
                            : (set['kelasId'] != null
                                  ? 'Set Kelas ${set['kelasNama'] ?? ''}'.trim()
                                  : 'Set Pribadi'),
                        style: GoogleFonts.baloo2(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.person_rounded,
                      size: 15,
                      color: Colors.white.withOpacity(0.9),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      (set['pemilik'] as String?) ?? 'JaFun',
                      style: GoogleFonts.baloo2(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _judul,
                  style: GoogleFonts.baloo2(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: Colors.white,
                  ),
                ),
                if (((set['deskripsi'] as String?) ?? '').isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    set['deskripsi'] as String,
                    style: GoogleFonts.baloo2(
                      fontSize: 13.5,
                      color: Colors.white.withOpacity(0.92),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: persen / 100,
                          minHeight: 10,
                          backgroundColor: Colors.white.withOpacity(0.3),
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$selesai / $jumlah dikuasai',
                      style: GoogleFonts.baloo2(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (milikSaya) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _ubah,
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: const Text('Edit Set'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _kBrown,
                      side: const BorderSide(color: _kSoft, width: 2),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _hapus,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Hapus'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFD1604A),
                      side: const BorderSide(
                        color: Color(0xFFFFC9BC),
                        width: 2,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Text(
            'Pilih Mode Belajar',
            style: GoogleFonts.baloo2(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _kBrown,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ModeTile(
                  judul: 'Flashcards',
                  ikon: Icons.style_rounded,
                  warna: const Color(0xFF5AA9F0),
                  aktif: !kosong,
                  onTap: () => _bukaMode(
                    FlashcardModeScreen(judul: _judul, kartu: _kartu),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ModeTile(
                  judul: 'Study',
                  ikon: Icons.school_rounded,
                  warna: const Color(0xFF6BCB77),
                  aktif: !kosong,
                  onTap: () => _bukaMode(
                    StudyModeScreen(judul: _judul, kartu: _kartu),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ModeTile(
                  judul: 'Quiz',
                  ikon: Icons.quiz_rounded,
                  warna: _kOrange,
                  aktif: !kosong,
                  onTap: () => _bukaMode(
                    QuizModeScreen(judul: _judul, kartu: _kartu),
                  ),
                ),
              ),
            ],
          ),
          if (kosong) ...[
            const SizedBox(height: 10),
            Text(
              'Set ini belum punya kartu. Tambahkan kartu dulu untuk mulai belajar.',
              style: GoogleFonts.baloo2(
                fontSize: 12.5,
                color: Colors.grey.shade700,
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pratinjau Kartu',
                  style: GoogleFonts.baloo2(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _kBrown,
                  ),
                ),
              ),
              Text(
                '${_kartu.length} kartu',
                style: GoogleFonts.baloo2(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (kosong)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _kSoft, width: 2.5),
              ),
              child: Row(
                children: [
                  Icon(Icons.style_rounded, color: tema.utama, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Belum ada kartu di set ini.',
                      style: GoogleFonts.baloo2(color: _kBrown),
                    ),
                  ),
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _kartu.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (context, index) {
                final kartu = _kartu[index];
                final selesaiKartu = kartu['completed'] == true;
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selesaiKartu ? const Color(0xFF9EE0A6) : tema.lembut,
                      width: 2.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${index + 1}',
                            style: GoogleFonts.baloo2(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.grey.shade500,
                            ),
                          ),
                          const Spacer(),
                          if (selesaiKartu)
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 15,
                              color: Color(0xFF3FA34D),
                            ),
                        ],
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            (kartu['depan'] as String?) ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.baloo2(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: tema.gelap,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        (kartu['belakang'] as String?) ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.baloo2(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: _kBrown,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.judul,
    required this.ikon,
    required this.warna,
    required this.aktif,
    required this.onTap,
  });

  final String judul;
  final IconData ikon;
  final Color warna;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: aktif ? 1 : 0.45,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: aktif ? onTap : null,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: warna.withOpacity(0.28),
                width: 2.5,
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: warna.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(ikon, color: warna, size: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  judul,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.baloo2(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: _kBrown,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
