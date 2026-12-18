import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kSoft = Color(0xFFFFE3A3);
const _kKrem = Color(0xFFFFF3D6);

class SetEditorScreen extends StatefulWidget {
  const SetEditorScreen({
    super.key,
    this.id,
    this.judulAwal,
    this.deskripsiAwal,
    this.kartuAwal,
    this.admin = false,
    this.kelasId,
    this.kelasNama,
  });

  final String? id;
  final String? judulAwal;
  final String? deskripsiAwal;
  final List<Map<String, dynamic>>? kartuAwal;
  final bool admin;
  final String? kelasId;
  final String? kelasNama;

  @override
  State<SetEditorScreen> createState() => _SetEditorScreenState();
}

class _BarisKartu {
  _BarisKartu({String depan = '', String belakang = ''})
      : depan = TextEditingController(text: depan),
        belakang = TextEditingController(text: belakang);

  final TextEditingController depan;
  final TextEditingController belakang;

  void dispose() {
    depan.dispose();
    belakang.dispose();
  }
}

class _SetEditorScreenState extends State<SetEditorScreen> {
  late final TextEditingController _judul;
  late final TextEditingController _deskripsi;
  final List<_BarisKartu> _kartu = [];
  bool _menyimpan = false;

  bool get _modeEdit => widget.id != null;

  @override
  void initState() {
    super.initState();
    _judul = TextEditingController(text: widget.judulAwal ?? '');
    _deskripsi = TextEditingController(text: widget.deskripsiAwal ?? '');

    final awal = widget.kartuAwal ?? const [];
    for (final item in awal) {
      _kartu.add(
        _BarisKartu(
          depan: (item['depan'] as String?) ?? '',
          belakang: (item['belakang'] as String?) ?? '',
        ),
      );
    }
    if (_kartu.isEmpty) _kartu.add(_BarisKartu());
  }

  @override
  void dispose() {
    _judul.dispose();
    _deskripsi.dispose();
    for (final baris in _kartu) {
      baris.dispose();
    }
    super.dispose();
  }

  void _tambahKartu() {
    setState(() => _kartu.add(_BarisKartu()));
  }

  void _hapusKartu(int index) {
    if (_kartu.length == 1) return;
    setState(() {
      _kartu.removeAt(index).dispose();
    });
  }

  Future<void> _simpan() async {
    if (_menyimpan) return;

    final judul = _judul.text.trim();
    if (judul.isEmpty) {
      _pesan('Judul set wajib diisi.');
      return;
    }

    final kartu = <Map<String, String>>[];
    final depanTerpakai = <String>{};
    for (var i = 0; i < _kartu.length; i++) {
      final depan = _kartu[i].depan.text.trim();
      final belakang = _kartu[i].belakang.text.trim();
      if (depan.isEmpty && belakang.isEmpty) continue;
      if (depan.isEmpty || belakang.isEmpty) {
        _pesan('Kartu ${i + 1}: sisi depan dan belakang harus diisi.');
        return;
      }
      if (!depanTerpakai.add(depan)) {
        _pesan('Sisi depan "$depan" muncul lebih dari sekali.');
        return;
      }
      kartu.add({'depan': depan, 'belakang': belakang});
    }

    if (kartu.isEmpty) {
      _pesan('Tambahkan minimal satu kartu.');
      return;
    }

    setState(() => _menyimpan = true);
    try {
      if (widget.admin) {
        await JafunApi.adminSimpanSet(
          id: widget.id,
          judul: judul,
          deskripsi: _deskripsi.text.trim(),
          kartu: kartu,
        );
      } else {
        await JafunApi.simpanSet(
          id: widget.id,
          judul: judul,
          deskripsi: _deskripsi.text.trim(),
          kartu: kartu,
          kelasId: widget.kelasId,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      _pesan(error.message);
    }
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks)),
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
          _modeEdit
              ? (widget.admin ? 'Edit Set Resmi' : 'Edit Set')
              : (widget.admin
                    ? 'Buat Set Resmi'
                    : (widget.kelasId != null ? 'Buat Set Kelas' : 'Buat Set')),
          style: GoogleFonts.baloo2(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: _kBrown,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          if (widget.kelasId != null && widget.kelasNama != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF5FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF9CC4F0), width: 2),
              ),
              child: Text(
                'Untuk kelas ${widget.kelasNama}',
                style: GoogleFonts.baloo2(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1E78D0),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          _label('Judul Set'),
          const SizedBox(height: 6),
          _input(
            controller: _judul,
            hint: 'Contoh: Aksara Nglegena',
            maxLength: 100,
          ),
          const SizedBox(height: 14),
          _label('Deskripsi (opsional)'),
          const SizedBox(height: 6),
          _input(
            controller: _deskripsi,
            hint: 'Ceritakan singkat isi set ini',
            maxLength: 300,
            maxLines: 2,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _label('Kartu (${_kartu.length})'),
              ),
              TextButton.icon(
                onPressed: _menyimpan ? null : _tambahKartu,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: Text(
                  'Tambah',
                  style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
                ),
                style: TextButton.styleFrom(foregroundColor: _kOrange),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < _kartu.length; i++) ...[
            _buildBarisKartu(i),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _menyimpan ? null : _simpan,
            icon: _menyimpan
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_rounded, size: 20),
            label: Text(
              _menyimpan ? 'Menyimpan...' : 'Simpan Set',
              style: GoogleFonts.baloo2(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _kOrange,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String teks) {
    return Text(
      teks,
      style: GoogleFonts.baloo2(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: _kBrown,
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String hint,
    int maxLength = 200,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLength: maxLength,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      style: GoogleFonts.baloo2(fontSize: 15, color: _kBrown),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.baloo2(
          fontSize: 14,
          color: Colors.grey.shade500,
        ),
        counterText: '',
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _kSoft, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _kOrange, width: 2),
        ),
      ),
    );
  }

  Widget _buildBarisKartu(int index) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kSoft, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _kOrange.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${index + 1}',
                  style: GoogleFonts.baloo2(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: _kOrange,
                  ),
                ),
              ),
              const Spacer(),
              if (_kartu.length > 1)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: _menyimpan ? null : () => _hapusKartu(index),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 19,
                    color: Color(0xFFD1604A),
                  ),
                ),
            ],
          ),
          TextField(
            controller: _kartu[index].depan,
            maxLength: 200,
            style: GoogleFonts.baloo2(fontSize: 16, color: _kBrown),
            decoration: _dekorasi('Sisi depan (aksara)'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _kartu[index].belakang,
            maxLength: 200,
            style: GoogleFonts.baloo2(fontSize: 15, color: _kBrown),
            decoration: _dekorasi('Sisi belakang (cara baca)'),
          ),
        ],
      ),
    );
  }

  InputDecoration _dekorasi(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.baloo2(fontSize: 14, color: Colors.grey.shade500),
      counterText: '',
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFFDF9F2),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _kOrange, width: 2),
      ),
    );
  }
}
