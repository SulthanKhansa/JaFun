import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/api_client.dart';
import '../../services/auth_gateway.dart';
import '../dashboard/dashboard.dart';
import '../dashboard_guru/dashboard.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kCoral = Color(0xFFFF8B73);
const _kCoralDark = Color(0xFFD1604A);

/// Melengkapi data setelah masuk dengan Google (SISWA atau GURU).
///
/// Siswa: nama, sekolah, NISN (kelas bukan lagi dipilih siswa).
/// Guru: hanya nama dan sekolah.
class LengkapiProfilScreen extends StatefulWidget {
  const LengkapiProfilScreen({
    super.key,
    required this.user,
    this.peran,
    this.auth,
  });

  final Map<String, dynamic> user;

  /// `SISWA` (default) atau `GURU`. Bila null diambil dari `user['role']`.
  final String? peran;
  final AuthGateway? auth;

  @override
  State<LengkapiProfilScreen> createState() => _LengkapiProfilScreenState();
}

class _LengkapiProfilScreenState extends State<LengkapiProfilScreen> {
  final _namaController = TextEditingController();
  final _sekolahController = TextEditingController();
  final _nisnController = TextEditingController();
  late final String _kelas;
  bool _loading = false;

  AuthGateway get _auth => widget.auth ?? authGatewayBawaan;

  String get _peran =>
      widget.peran ?? (widget.user['role'] as String?) ?? 'SISWA';

  bool get _guru => _peran == 'GURU';

  @override
  void initState() {
    super.initState();
    _namaController.text = (widget.user['nama'] as String?) ?? '';
    _sekolahController.text = (widget.user['sekolah'] as String?) ?? '';
    _nisnController.text = (widget.user['nisn'] as String?) ?? '';
    final kelasAwal = (widget.user['kelas'] as String?)?.trim() ?? '';
    _kelas = kelasAwal.isEmpty ? 'Umum' : kelasAwal;
  }

  @override
  void dispose() {
    _namaController.dispose();
    _sekolahController.dispose();
    _nisnController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_loading) return;
    final nama = _namaController.text.trim();
    final sekolah = _sekolahController.text.trim();
    final nisn = _nisnController.text.trim();
    if (_guru) {
      if (nama.isEmpty || sekolah.isEmpty) {
        _pesan('Nama dan sekolah wajib diisi.');
        return;
      }
    } else if (nama.isEmpty || sekolah.isEmpty || nisn.isEmpty) {
      _pesan('Nama, sekolah, dan NISN wajib diisi.');
      return;
    }

    setState(() => _loading = true);
    try {
      final data = await _auth.perbaruiProfil(
        nama: nama,
        sekolah: sekolah,
        kelas: _guru ? null : _kelas,
        nisn: _guru ? null : nisn,
      );
      final userBaru = data['user'] is Map
          ? (data['user'] as Map).cast<String, dynamic>()
          : <String, dynamic>{
              ...widget.user,
              'nama': nama,
              'sekolah': sekolah,
              if (!_guru) 'kelas': _kelas,
              if (!_guru) 'nisn': nisn,
            };
      await ApiClient.updateUser(userBaru);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) =>
              _guru ? const DashboardGuru() : const DashboardSiswaScreen(),
        ),
        (route) => false,
      );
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
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: _kBrown,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.user['email'] as String?;
    final judul = _guru ? 'Lengkapi Data Guru' : 'Lengkapi Data Siswa';
    final ajakan = _guru
        ? 'Lengkapi data sekolahmu untuk mulai mengajar.'
        : 'Lengkapi data sekolahmu untuk mulai belajar.';
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6),
      appBar: AppBar(
        title: Text(
          'Lengkapi Profil',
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
                Text(
                  judul,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.baloo2(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: _kOrange,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  email == null || email.isEmpty
                      ? ajakan
                      : 'Akun Google: $email\n$ajakan',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.baloo2(
                    fontSize: 15,
                    height: 1.3,
                    color: _kBrown,
                  ),
                ),
                const SizedBox(height: 20),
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
                          _guru
                              ? 'Contoh: Siti Rahayu, S.Pd.'
                              : 'Contoh: Bima Sena',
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
                      if (!_guru) ...[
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
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  height: 58,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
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
                        : const Icon(Icons.save_rounded, size: 24),
                    label: Text(
                      _loading ? 'MENYIMPAN...' : 'SIMPAN PROFIL',
                      style: GoogleFonts.baloo2(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kCoral,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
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
