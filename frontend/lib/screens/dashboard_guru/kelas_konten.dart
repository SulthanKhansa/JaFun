import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/api_client.dart';
import '../../services/jafun_api.dart';
import '../dashboard/pages/belajar/flashcard_tema.dart';
import '../dashboard/pages/belajar/materi_viewer.dart';
import '../dashboard/pages/belajar/set_detail.dart';
import '../dashboard/pages/belajar/set_editor.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kSoft = Color(0xFFFFE3A3);
const _kKrem = Color(0xFFFFF3D6);
const _kRed = Color(0xFFD1604A);

/// Daftar flashcard set yang dibuat guru untuk satu kelas.
class KelolaFlashcardKelasScreen extends StatefulWidget {
  const KelolaFlashcardKelasScreen({
    super.key,
    required this.kelasId,
    required this.kelasNama,
  });

  final String kelasId;
  final String kelasNama;

  @override
  State<KelolaFlashcardKelasScreen> createState() =>
      _KelolaFlashcardKelasScreenState();
}

class _KelolaFlashcardKelasScreenState
    extends State<KelolaFlashcardKelasScreen> {
  List<Map<String, dynamic>> _sets = const [];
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
      final data = await JafunApi.flashcardSets();
      if (!mounted) return;
      setState(() {
        _sets = data
            .map((item) => (item as Map).cast<String, dynamic>())
            .where((item) => item['kelasId'] == widget.kelasId)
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

  Future<void> _buatSet() async {
    final tersimpan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SetEditorScreen(
          kelasId: widget.kelasId,
          kelasNama: widget.kelasNama,
        ),
      ),
    );
    if (tersimpan == true) _load();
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
          'Flashcard ${widget.kelasNama}',
          style: GoogleFonts.baloo2(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: _kBrown,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _buatSet,
        backgroundColor: _kOrange,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          'Buat Set',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
          children: [
            Text(
              'Set flashcard ini hanya bisa dilihat oleh siswa yang bergabung '
              'di kelas ${widget.kelasNama}.',
              style: GoogleFonts.baloo2(
                fontSize: 13.5,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _kotakInfo(_error!)
            else if (_sets.isEmpty)
              _kotakInfo(
                'Belum ada set flashcard untuk kelas ini. Tekan "Buat Set" '
                'untuk membuat kartu pertama.',
              )
            else
              ..._sets.map(_buildSetCard),
          ],
        ),
      ),
    );
  }

  Widget _buildSetCard(Map<String, dynamic> set) {
    final judul = (set['judul'] as String?) ?? 'Set';
    final tema = temaSet(judul);
    final jumlah = (set['jumlahKartu'] as num?)?.toInt() ?? 0;
    final deskripsi = (set['deskripsi'] as String?) ?? '';

    return GestureDetector(
      onTap: () => _bukaSet(set),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: tema.lembut, width: 2.5),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: tema.utama.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.style_rounded, color: tema.utama, size: 26),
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
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _kBrown,
                    ),
                  ),
                  Text(
                    deskripsi.isEmpty
                        ? '$jumlah kartu'
                        : '$jumlah kartu • $deskripsi',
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
}

/// Daftar modul PDF milik satu kelas guru.
class KelolaModulKelasScreen extends StatefulWidget {
  const KelolaModulKelasScreen({
    super.key,
    required this.kelasId,
    required this.kelasNama,
  });

  final String kelasId;
  final String kelasNama;

  @override
  State<KelolaModulKelasScreen> createState() => _KelolaModulKelasScreenState();
}

class _KelolaModulKelasScreenState extends State<KelolaModulKelasScreen> {
  List<Map<String, dynamic>> _materi = const [];
  bool _loading = true;
  bool _mengunggah = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _error = null);
    try {
      final data = await JafunApi.materi();
      if (!mounted) return;
      setState(() {
        _materi = data
            .map((item) => (item as Map).cast<String, dynamic>())
            .where((item) => item['kelasId'] == widget.kelasId)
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

  Future<void> _unggah() async {
    if (_mengunggah) return;
    final hasil = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (hasil.isEmpty) return;
    final berkas = hasil.first;
    final path = berkas.path;
    if (path == null || !mounted) return;

    final namaAsli = berkas.name;
    final judulAwal = namaAsli.toLowerCase().endsWith('.pdf')
        ? namaAsli.substring(0, namaAsli.length - 4)
        : namaAsli;
    final judul = TextEditingController(text: judulAwal);
    final deskripsi = TextEditingController();

    final lanjut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Unggah Modul ${widget.kelasNama}',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: judul,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Judul modul',
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: deskripsi,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Deskripsi (opsional)',
                counterText: '',
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                namaAsli,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.baloo2(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Unggah'),
          ),
        ],
      ),
    );

    if (lanjut != true) {
      judul.dispose();
      deskripsi.dispose();
      return;
    }

    setState(() => _mengunggah = true);
    try {
      await JafunApi.guruUnggahMateri(
        kelasId: widget.kelasId,
        judul: judul.text.trim().isEmpty ? judulAwal : judul.text.trim(),
        deskripsi: deskripsi.text.trim(),
        filePath: path,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Modul PDF berhasil diunggah.')),
      );
      await _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      judul.dispose();
      deskripsi.dispose();
      if (mounted) setState(() => _mengunggah = false);
    }
  }

  Future<void> _hapus(Map<String, dynamic> item) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Hapus modul?',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Modul "${item['judul']}" akan dihapus permanen.',
          style: GoogleFonts.baloo2(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _kRed),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    try {
      await JafunApi.guruHapusMateri((item['id'] as num).toInt());
      if (!mounted) return;
      await _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _buka(Map<String, dynamic> item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MateriViewerScreen(
          id: (item['id'] as num).toInt(),
          judul: (item['judul'] as String?) ?? 'Modul',
        ),
      ),
    );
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
          'Modul ${widget.kelasNama}',
          style: GoogleFonts.baloo2(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: _kBrown,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _mengunggah ? null : _unggah,
        backgroundColor: _kOrange,
        foregroundColor: Colors.white,
        icon: _mengunggah
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.upload_file_rounded),
        label: Text(
          _mengunggah ? 'Mengunggah...' : 'Unggah PDF',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
          children: [
            Text(
              'Modul PDF ini hanya bisa dibaca oleh siswa yang bergabung '
              'di kelas ${widget.kelasNama}.',
              style: GoogleFonts.baloo2(
                fontSize: 13.5,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _kotakInfo(_error!)
            else if (_materi.isEmpty)
              _kotakInfo(
                'Belum ada modul untuk kelas ini. Tekan "Unggah PDF" untuk '
                'menambahkan materi.',
              )
            else
              ..._materi.map(_buildMateriCard),
          ],
        ),
      ),
    );
  }

  Widget _buildMateriCard(Map<String, dynamic> item) {
    final judul = (item['judul'] as String?) ?? 'Modul';
    final deskripsi = (item['deskripsi'] as String?) ?? '';
    final ukuran = (item['ukuran'] as num?)?.toInt() ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kSoft, width: 2.5),
      ),
      child: ListTile(
        onTap: () => _buka(item),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFFFE4DD),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.picture_as_pdf_rounded,
            color: _kRed,
            size: 24,
          ),
        ),
        title: Text(
          judul,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.baloo2(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color: _kBrown,
          ),
        ),
        subtitle: Text(
          [if (deskripsi.isNotEmpty) deskripsi, formatUkuran(ukuran)].join(
            ' • ',
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.baloo2(fontSize: 12, color: Colors.grey.shade700),
        ),
        trailing: IconButton(
          tooltip: 'Hapus modul',
          onPressed: () => _hapus(item),
          icon: const Icon(Icons.delete_outline_rounded, color: _kRed),
        ),
      ),
    );
  }
}

Widget _kotakInfo(String teks) {
  return Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _kSoft, width: 2.5),
    ),
    child: Text(
      teks,
      textAlign: TextAlign.center,
      style: GoogleFonts.baloo2(fontSize: 14, color: _kBrown),
    ),
  );
}
