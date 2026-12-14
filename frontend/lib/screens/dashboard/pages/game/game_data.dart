import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';
import '../belajar/flashcard_tema.dart';

/// Satu kartu flashcard yang dipakai sebagai bahan permainan.
class KartuGame {
  const KartuGame({required this.depan, required this.belakang});

  final String depan;
  final String belakang;
}

/// Set flashcard yang sudah siap dimainkan.
class SetGame {
  const SetGame({required this.id, required this.judul, required this.kartu});

  final String id;
  final String judul;
  final List<KartuGame> kartu;

  /// Ubah respons API detail set menjadi model permainan.
  /// Mengembalikan null jika set tidak punya kartu yang bisa dimainkan.
  static SetGame? dariDetail(Map<String, dynamic> detail) {
    final kartu = (detail['kartu'] as List<dynamic>? ?? const [])
        .map((item) => (item as Map).cast<String, dynamic>())
        .map(
          (item) => KartuGame(
            depan: (item['depan'] as String? ?? '').trim(),
            belakang: (item['belakang'] as String? ?? '').trim(),
          ),
        )
        .where((item) => item.depan.isNotEmpty && item.belakang.isNotEmpty)
        .toList();

    if (kartu.isEmpty) return null;

    return SetGame(
      id: (detail['id'] as String?) ?? '',
      judul: (detail['judul'] as String?) ?? 'Set Flashcard',
      kartu: kartu,
    );
  }
}

/// Apakah teks mengandung aksara Jawa?
bool teksAksara(String teks) {
  for (final kode in teks.codeUnits) {
    if (kode >= 0xA980 && kode <= 0xA9DF) return true;
  }
  return false;
}

/// Font yang otomatis memakai aksara Jawa bila perlu.
TextStyle gayaAksara(
  double ukuran,
  Color warna, {
  FontWeight berat = FontWeight.w700,
  double tinggi = 1.1,
}) {
  return GoogleFonts.notoSansJavanese(
    fontSize: ukuran,
    color: warna,
    fontWeight: berat,
    height: tinggi,
  );
}

/// Buka halaman pilih set flashcard sebelum bermain.
Future<SetGame?> pilihSetGame(
  BuildContext context, {
  required String namaGame,
}) {
  return Navigator.push<SetGame>(
    context,
    MaterialPageRoute(
      builder: (context) => PilihSetGamePage(namaGame: namaGame),
    ),
  );
}

/// Halaman daftar set flashcard untuk dipilih sebelum memulai permainan.
class PilihSetGamePage extends StatefulWidget {
  const PilihSetGamePage({super.key, required this.namaGame});

  final String namaGame;

  @override
  State<PilihSetGamePage> createState() => _PilihSetGamePageState();
}

class _PilihSetGamePageState extends State<PilihSetGamePage> {
  List<Map<String, dynamic>> _sets = [];
  bool _memuat = true;
  String? _error;
  String? _memuatId;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _error = null;
    });
    try {
      final data = await JafunApi.flashcardSets();
      if (!mounted) return;
      setState(() {
        _sets = data
            .map((item) => (item as Map).cast<String, dynamic>())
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

  Future<void> _pilih(Map<String, dynamic> set) async {
    if (_memuatId != null) return;
    final id = set['id'] as String?;
    if (id == null) return;

    setState(() => _memuatId = id);
    try {
      final detail = await JafunApi.flashcardSetDetail(id);
      if (!mounted) return;
      final hasil = SetGame.dariDetail(detail);
      if (hasil == null) {
        setState(() => _memuatId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Set ini belum punya kartu untuk dimainkan.'),
            backgroundColor: Color(0xFFD1604A),
          ),
        );
        return;
      }
      Navigator.pop(context, hasil);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _memuatId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: const Color(0xFFD1604A),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFFFD966),
                        width: 2.5,
                      ),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Color(0xFFE08A00),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pilih Set Flashcard',
                          style: GoogleFonts.baloo2(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFFE08A00),
                          ),
                        ),
                        Text(
                          'Bahan untuk bermain ${widget.namaGame}',
                          style: GoogleFonts.baloo2(
                            fontSize: 13,
                            color: const Color(0xFF5A4A3A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildIsi()),
          ],
        ),
      ),
    );
  }

  Widget _buildIsi() {
    if (_memuat) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFE08A00)),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(color: const Color(0xFF5A4A3A)),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _muat,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE08A00),
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  'Coba Lagi',
                  style: GoogleFonts.baloo2(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_sets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Belum ada set flashcard.\nBuat set dulu di menu Belajar.',
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 16,
              height: 1.4,
              color: const Color(0xFF5A4A3A),
            ),
          ),
        ),
      );
    }

    final resmi = _sets.where((set) => set['resmi'] == true).toList();
    final pribadi = _sets.where((set) => set['resmi'] != true).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (resmi.isNotEmpty)
          _bagianSet(
            judul: 'Set Resmi',
            keterangan: 'Pilihan pengelola JaFun',
            ikon: Icons.verified_rounded,
            daftar: resmi,
            awalBuka: true,
          ),
        if (pribadi.isNotEmpty) ...[
          const SizedBox(height: 12),
          _bagianSet(
            judul: 'Set Pribadi',
            keterangan: 'Kartu milikmu sendiri',
            ikon: Icons.person_rounded,
            daftar: pribadi,
            awalBuka: resmi.isEmpty,
          ),
        ],
      ],
    );
  }

  Widget _bagianSet({
    required String judul,
    required String keterangan,
    required IconData ikon,
    required List<Map<String, dynamic>> daftar,
    required bool awalBuka,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFFD966), width: 2.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: awalBuka,
        iconColor: const Color(0xFFE08A00),
        collapsedIconColor: const Color(0xFFE08A00),
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3D6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(ikon, color: const Color(0xFFE08A00), size: 22),
        ),
        title: Text(
          '$judul (${daftar.length})',
          style: GoogleFonts.baloo2(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF5A4A3A),
          ),
        ),
        subtitle: Text(
          keterangan,
          style: GoogleFonts.baloo2(fontSize: 12, color: Colors.grey.shade600),
        ),
        children: [
          for (var i = 0; i < daftar.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildKartu(daftar[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildKartu(Map<String, dynamic> set) {
    final judul = (set['judul'] as String?) ?? 'Set Flashcard';
    final tema = temaSet(judul);
    final jumlah = (set['jumlahKartu'] as int?) ?? 0;
    final resmi = (set['resmi'] as bool?) ?? false;
    final memuat = _memuatId == set['id'];

    return GestureDetector(
      onTap: () => _pilih(set),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBF2),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: tema.lembut, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: tema.utama.withOpacity(0.12),
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: tema.lembut,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(Icons.layers_rounded, color: tema.utama, size: 26),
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
                      color: const Color(0xFF5A4A3A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$jumlah kartu • ${resmi ? "Resmi" : "Pribadi"}',
                    style: GoogleFonts.baloo2(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            if (memuat)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Color(0xFFE08A00),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: tema.utama,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
