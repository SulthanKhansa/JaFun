import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../services/api_client.dart';
import '../../../services/auth_gateway.dart';
import '../../../services/google_auth.dart';
import '../../../services/jafun_api.dart';
import '../otp/otp_verifikasi.dart';
import '../tombol_masuk_google.dart';

const _kBrown = Color(0xFF5A4A3A);
const _kOrange = Color(0xFFE08A00);
const _kCoral = Color(0xFFFF8B73);
const _kCoralDark = Color(0xFFD1604A);

class UserRegisterScreen extends StatefulWidget {
  const UserRegisterScreen({super.key, this.auth, this.google});

  /// Opsional untuk widget test (fake tanpa jaringan).
  final AuthGateway? auth;
  final GoogleAuthGateway? google;

  @override
  State<UserRegisterScreen> createState() => _UserRegisterScreenState();
}

class _UserRegisterScreenState extends State<UserRegisterScreen> {
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _nisnController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedKelas = 'Kelas 4 SD';
  bool _loading = false;

  final List<String> _kelasList = [
    'Kelas 1 SD',
    'Kelas 2 SD',
    'Kelas 3 SD',
    'Kelas 4 SD',
    'Kelas 5 SD',
    'Kelas 6 SD',
    'Umum / Pemula',
  ];

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _nisnController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    final nama = _namaController.text.trim();
    final email = _emailController.text.trim();
    final nisn = _nisnController.text.trim();
    final password = _passwordController.text;

    if (nama.isEmpty || email.isEmpty || nisn.isEmpty || password.isEmpty) {
      _pesan('Nama, email, NISN, dan kata sandi wajib diisi.');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      _pesan('Alamat email belum valid.');
      return;
    }
    if (password.length < 6) {
      _pesan('Kata sandi minimal 6 karakter.');
      return;
    }

    setState(() => _loading = true);
    try {
      await JafunApi.registerSiswa(
        nama: nama,
        email: email,
        nisn: nisn,
        kelas: _selectedKelas,
        password: password,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kode verifikasi dikirim ke $email'),
          backgroundColor: const Color(0xFF3FA34D),
        ),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OtpVerifikasiScreen(email: email),
        ),
      );
    } on ApiException catch (error) {
      _pesan(error.message);
    } catch (_) {
      _pesan('Gagal mendaftar. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: const Color(0xFFD1604A)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6), // sama dengan ujung atas gradasi
      appBar: AppBar(
        title: Text(
          'Daftar Akun Siswa',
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
        child: Stack(
          children: [
            Positioned(top: -40, left: -40, child: _buildBubble(140, const Color(0xFFFFB5A0))),
            Positioned(bottom: -50, right: -30, child: _buildBubble(160, const Color(0xFFC8F0C0))),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. JUDUL
                    Text(
                      'Daftar Akun Baru',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.baloo2(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        color: _kOrange,
                      ),
                    ),
                    Text(
                      'Daftarkan akunmu untuk mulai belajar aksara Jawa.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.baloo2(fontSize: 15, height: 1.2, color: _kBrown),
                    ),
                    const SizedBox(height: 20),

                    // 2. KARTU FORM
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: const Color(0xFFFFD0C4), width: 3),
                        boxShadow: const [BoxShadow(color: Color(0xFFFFD0C4), offset: Offset(0, 6))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Nama lengkap
                          _buildLabel('Nama Lengkap'),
                          TextField(
                            controller: _namaController,
                            decoration: _buildDecoration(
                              hint: 'Contoh: Bima Sena',
                              icon: Icons.person_rounded,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Email (dipakai untuk login dan verifikasi)
                          _buildLabel('Email'),
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            decoration: _buildDecoration(
                              hint: 'nama@email.com',
                              icon: Icons.mail_rounded,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Tingkat / kelas (DropdownButton - Modul 5.2.4)
                          _buildLabel('Tingkat / Kelas'),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF4F1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFFFB5A0), width: 2.5),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedKelas,
                                isExpanded: true,
                                icon: const Icon(Icons.arrow_drop_down_rounded, color: _kCoral, size: 32),
                                style: GoogleFonts.baloo2(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: _kBrown,
                                ),
                                items: _kelasList.map((String kelas) {
                                  return DropdownMenuItem<String>(
                                    value: kelas,
                                    child: Text(kelas),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() {
                                      _selectedKelas = value;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // NISN
                          _buildLabel('Nomor Induk Siswa (NISN)'),
                          TextField(
                            controller: _nisnController,
                            keyboardType: TextInputType.number,
                            decoration: _buildDecoration(
                              hint: '0012345678',
                              icon: Icons.badge_rounded,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Kata sandi
                          _buildLabel('Buat Kata Sandi'),
                          TextField(
                            controller: _passwordController,
                            obscureText: true,
                            decoration: _buildDecoration(
                              hint: 'Minimal 6 karakter',
                              icon: Icons.lock_rounded,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 3. TOMBOL DAFTAR
                    Container(
                      height: 60,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: const [BoxShadow(color: _kCoralDark, offset: Offset(0, 5))],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: _loading ? null : _daftar,
                        icon: _loading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.person_add_rounded, size: 26),
                        label: Text(
                          _loading ? 'MENDAFTAR...' : 'DAFTAR SEKARANG',
                          style: GoogleFonts.baloo2(fontSize: 19, fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kCoral,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 4. TOMBOL MASUK DENGAN GOOGLE (khusus siswa)
                    TombolMasukGoogle(auth: widget.auth, google: widget.google),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Lingkaran dekorasi
  Widget _buildBubble(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withOpacity(0.4), shape: BoxShape.circle),
    );
  }

  // Label di atas kolom isian
  Widget _buildLabel(String teks) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(
        teks,
        style: GoogleFonts.baloo2(fontSize: 17, fontWeight: FontWeight.w800, color: _kBrown),
      ),
    );
  }

  // Tampilan kolom isian (dipakai untuk semua TextField di halaman ini)
  InputDecoration _buildDecoration({required String hint, required IconData icon}) {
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
}