import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/api_client.dart';
import '../../services/auth_gateway.dart';
import '../dashboard/dashboard.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kCoral = Color(0xFFFF8B73);
const _kCoralDark = Color(0xFFD1604A);

/// Melengkapi data siswa setelah masuk dengan Google (belum punya
/// sekolah/kelas/NISN).
class LengkapiProfilScreen extends StatefulWidget {
  const LengkapiProfilScreen({super.key, required this.user, this.auth});

  final Map<String, dynamic> user;
  final AuthGateway? auth;

  @override
  State<LengkapiProfilScreen> createState() => _LengkapiProfilScreenState();
}

class _LengkapiProfilScreenState extends State<LengkapiProfilScreen> {
  static const _kelasDasar = [
    'Kelas 1 SD',
    'Kelas 2 SD',
    'Kelas 3 SD',
    'Kelas 4 SD',
    'Kelas 5 SD',
    'Kelas 6 SD',
    'Umum / Pemula',
  ];

  final _namaController = TextEditingController();
  final _sekolahController = TextEditingController();
  final _nisnController = TextEditingController();
  late final List<String> _kelasList;
  late String _selectedKelas;
  bool _loading = false;

  AuthGateway get _auth => widget.auth ?? authGatewayBawaan;

  @override
  void initState() {
    super.initState();
    _namaController.text = (widget.user['nama'] as String?) ?? '';
    _sekolahController.text = (widget.user['sekolah'] as String?) ?? '';
    _nisnController.text = (widget.user['nisn'] as String?) ?? '';
    final kelasAwal = (widget.user['kelas'] as String?)?.trim() ?? '';
    _kelasList = [
      ..._kelasDasar,
      if (kelasAwal.isNotEmpty && !_kelasDasar.contains(kelasAwal)) kelasAwal,
    ];
    _selectedKelas = _kelasList.contains(kelasAwal)
        ? kelasAwal
        : _kelasDasar[3];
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
    if (nama.isEmpty ||
        sekolah.isEmpty ||
        _selectedKelas.isEmpty ||
        nisn.isEmpty) {
      _pesan('Nama, sekolah, kelas, dan NISN wajib diisi.');
      return;
    }

    setState(() => _loading = true);
    try {
      final data = await _auth.perbaruiProfil(
        nama: nama,
        sekolah: sekolah,
        kelas: _selectedKelas,
        nisn: nisn,
      );
      final userBaru = data['user'] is Map
          ? (data['user'] as Map).cast<String, dynamic>()
          : <String, dynamic>{
              ...widget.user,
              'nama': nama,
              'sekolah': sekolah,
              'kelas': _selectedKelas,
              'nisn': nisn,
            };
      await ApiClient.updateUser(userBaru);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DashboardSiswaScreen()),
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
                  'Lengkapi Data Siswa',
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
                      ? 'Lengkapi data sekolah dan kelasmu untuk mulai belajar.'
                      : 'Akun Google: $email\nLengkapi data sekolah dan kelasmu untuk mulai belajar.',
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
                      _label('Tingkat / Kelas'),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4F1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFFFB5A0),
                            width: 2.5,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedKelas,
                            isExpanded: true,
                            icon: const Icon(
                              Icons.arrow_drop_down_rounded,
                              color: _kCoral,
                              size: 32,
                            ),
                            style: GoogleFonts.baloo2(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: _kBrown,
                            ),
                            items: _kelasList
                                .map(
                                  (kelas) => DropdownMenuItem<String>(
                                    value: kelas,
                                    child: Text(kelas),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedKelas = value);
                              }
                            },
                          ),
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
