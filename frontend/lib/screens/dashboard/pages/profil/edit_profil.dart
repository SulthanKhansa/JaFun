import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../services/api_client.dart';
import '../../../../services/jafun_api.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kCoral = Color(0xFFFF8B73);
const _kCoralDark = Color(0xFFD1604A);

/// Mengubah data profil siswa (nama, sekolah, NISN). Kelas bukan lagi data
/// yang dipilih siswa; kelas hanya dipakai untuk kelas guru.
class EditProfilScreen extends StatefulWidget {
  const EditProfilScreen({super.key, required this.profil});

  final Map<String, dynamic> profil;

  @override
  State<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends State<EditProfilScreen> {
  final _namaController = TextEditingController();
  final _sekolahController = TextEditingController();
  final _nisnController = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _namaController.text = (widget.profil['nama'] as String?) ?? '';
    _sekolahController.text = (widget.profil['sekolah'] as String?) ?? '';
    _nisnController.text = (widget.profil['nisn'] as String?) ?? '';
  }

  @override
  void dispose() {
    _namaController.dispose();
    _sekolahController.dispose();
    _nisnController.dispose();
    super.dispose();
  }

  String get _kelas {
    final kelas = (widget.profil['kelas'] as String?)?.trim() ?? '';
    return kelas.isEmpty ? 'Umum' : kelas;
  }

  Future<void> _simpan() async {
    if (_loading) return;
    final nama = _namaController.text.trim();
    final sekolah = _sekolahController.text.trim();
    final nisn = _nisnController.text.trim();
    if (nama.isEmpty || sekolah.isEmpty || nisn.isEmpty) {
      _pesan('Nama, sekolah, dan NISN wajib diisi.');
      return;
    }

    setState(() => _loading = true);
    try {
      final data = await JafunApi.perbaruiProfil(
        nama: nama,
        sekolah: sekolah,
        kelas: _kelas,
        nisn: nisn,
      );
      final user = data['user'] is Map
          ? (data['user'] as Map).cast<String, dynamic>()
          : <String, dynamic>{
              ...widget.profil,
              'nama': nama,
              'sekolah': sekolah,
              'nisn': nisn,
            };
      await ApiClient.updateUser(user);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profil berhasil diperbarui.'),
          backgroundColor: const Color(0xFF3FA34D),
        ),
      );
      Navigator.pop(context, user);
    } on ApiException catch (error) {
      _pesan(error.message);
    } catch (_) {
      _pesan('Gagal menyimpan profil. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _pesan(String teks) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: _kCoralDark),
    );
  }

  InputDecoration _dekorasi(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.baloo2(fontSize: 16, color: Colors.grey),
      prefixIcon: Icon(icon, color: _kCoral),
      filled: true,
      fillColor: const Color(0xFFFFF4F1),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFFFFB5A0), width: 2.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFFFFB5A0), width: 2.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: _kCoral, width: 3),
      ),
    );
  }

  Widget _label(String teks) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(
        teks,
        style: GoogleFonts.baloo2(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: _kBrown,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = (widget.profil['email'] as String?) ?? '';
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6),
      appBar: AppBar(
        title: Text(
          'Edit Profil',
          style: GoogleFonts.baloo2(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: _kBrown,
      ),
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
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFFFF3D6),
                    ),
                    child: const CircleAvatar(
                      radius: 42,
                      backgroundColor: Color(0xFFFFE3A3),
                      child: Icon(
                        Icons.face_rounded,
                        size: 52,
                        color: _kOrange,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: const Color(0xFFFFD0C4),
                      width: 3,
                    ),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFFFD0C4), offset: Offset(0, 6)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _label('Nama Lengkap'),
                      TextField(
                        controller: _namaController,
                        decoration: _dekorasi(
                          'Contoh: Bima Sena',
                          Icons.person_rounded,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _label('Sekolah'),
                      TextField(
                        controller: _sekolahController,
                        decoration: _dekorasi(
                          'Contoh: SD Negeri 1 Surakarta',
                          Icons.school_rounded,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _label('Nomor Induk Siswa (NISN)'),
                      TextField(
                        controller: _nisnController,
                        keyboardType: TextInputType.number,
                        decoration: _dekorasi(
                          'Contoh: 0012345678',
                          Icons.badge_rounded,
                        ),
                      ),
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _label('Email'),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F1EC),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.mail_rounded,
                                color: _kBrown,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  email,
                                  style: GoogleFonts.baloo2(
                                    fontSize: 15,
                                    color: _kBrown,
                                  ),
                                ),
                              ),
                              Text(
                                'Tidak bisa diubah',
                                style: GoogleFonts.baloo2(
                                  fontSize: 11,
                                  color: Colors.black45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(color: _kCoralDark, offset: Offset(0, 5)),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _simpan,
                    icon: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_rounded, size: 22),
                    label: Text(
                      _loading ? 'MENYIMPAN...' : 'SIMPAN PERUBAHAN',
                      style: GoogleFonts.baloo2(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kCoral,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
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
