import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../services/api_client.dart';
import '../../../services/auth_gateway.dart';
import '../../../services/google_auth.dart';
import '../otp/otp_verifikasi.dart';
import '../tombol_masuk_google.dart';

const _kNavy = Color(0xFF1F3A5F);
const _kBlue = Color(0xFF5AA9F0);
const _kBlueDark = Color(0xFF2B75B8);

class GuruRegisterScreen extends StatefulWidget {
  const GuruRegisterScreen({super.key, this.auth, this.google});

  /// Opsional untuk widget test (fake tanpa jaringan).
  final AuthGateway? auth;
  final GoogleAuthGateway? google;

  @override
  State<GuruRegisterScreen> createState() => _GuruRegisterScreenState();
}

class _GuruRegisterScreenState extends State<GuruRegisterScreen> {
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _sekolahController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;

  AuthGateway get _auth => widget.auth ?? authGatewayBawaan;

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _sekolahController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    final nama = _namaController.text.trim();
    final email = _emailController.text.trim();
    final sekolah = _sekolahController.text.trim();
    final password = _passwordController.text;

    if (nama.isEmpty || email.isEmpty || sekolah.isEmpty || password.isEmpty) {
      _pesan('Semua kolom wajib diisi.');
      return;
    }
    if (password.length < 8) {
      _pesan('Kata sandi guru minimal 8 karakter.');
      return;
    }

    setState(() => _loading = true);
    try {
      final data = await _auth.registerGuru(
        nama: nama,
        email: email,
        sekolah: sekolah,
        password: password,
      );
      if (!mounted) return;
      final emailTerkirim = (data['email'] as String?) ?? email;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kode verifikasi dikirim ke $emailTerkirim'),
          backgroundColor: const Color(0xFF2B75B8),
        ),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              OtpVerifikasiScreen(email: emailTerkirim, peran: 'GURU'),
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
      backgroundColor: const Color(0xFFFFF3D6),
      appBar: AppBar(
        title: Text(
          'Daftar Akun Guru',
          style: GoogleFonts.baloo2(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: _kNavy,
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
            Positioned(
              top: -40,
              right: -40,
              child: _buildBubble(140, const Color(0xFFBFE0FF)),
            ),
            Positioned(
              bottom: -50,
              left: -30,
              child: _buildBubble(160, const Color(0xFFFFD966)),
            ),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. JUDUL
                    Text(
                      'Registrasi Pendidik',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.baloo2(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        color: _kNavy,
                      ),
                    ),
                    Text(
                      'Kelola kelas dan pantau capaian belajar siswa aksara Jawa dengan mudah.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.baloo2(
                        fontSize: 15,
                        height: 1.2,
                        color: _kNavy,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 2. KARTU FORM
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: const Color(0xFFBBD8F5),
                          width: 3,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFBBD8F5),
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildLabel('Nama Lengkap & Gelar'),
                          TextField(
                            controller: _namaController,
                            decoration: _buildDecoration(
                              hint: 'Contoh: Siti Rahayu, S.Pd.',
                              icon: Icons.person_rounded,
                            ),
                          ),
                          const SizedBox(height: 16),

                          _buildLabel('Asal Sekolah / Institusi'),
                          TextField(
                            controller: _sekolahController,
                            decoration: _buildDecoration(
                              hint: 'SD Negeri 1',
                              icon: Icons.school_rounded,
                            ),
                          ),
                          const SizedBox(height: 16),

                          _buildLabel('Email Sekolah / Pribadi'),
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: _buildDecoration(
                              hint: 'guru@sekolah.sch.id',
                              icon: Icons.email_rounded,
                            ),
                          ),
                          const SizedBox(height: 16),

                          _buildLabel('Kata Sandi'),
                          TextField(
                            controller: _passwordController,
                            obscureText: true,
                            decoration: _buildDecoration(
                              hint: 'Minimal 8 karakter',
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
                        boxShadow: const [
                          BoxShadow(color: _kBlueDark, offset: Offset(0, 5)),
                        ],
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
                            : const Icon(Icons.how_to_reg_rounded, size: 26),
                        label: Text(
                          _loading ? 'MENDAFTAR...' : 'DAFTAR AKUN GURU',
                          style: GoogleFonts.baloo2(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 4. ALTERNATIF: MASUK/Daftar DENGAN GOOGLE GURU
                    TombolMasukGoogle(
                      auth: widget.auth,
                      google: widget.google,
                      peran: 'GURU',
                      warna: _kBlue,
                    ),
                    const SizedBox(height: 12),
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
      decoration: BoxDecoration(
        color: color.withOpacity(0.4),
        shape: BoxShape.circle,
      ),
    );
  }

  // Label di atas kolom isian
  Widget _buildLabel(String teks) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(
        teks,
        style: GoogleFonts.baloo2(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: _kNavy,
        ),
      ),
    );
  }

  // Tampilan kolom isian (dipakai untuk semua TextField di halaman ini)
  InputDecoration _buildDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.baloo2(fontSize: 16, color: Colors.grey),
      prefixIcon: Icon(icon, color: _kBlue),
      filled: true,
      fillColor: const Color(0xFFF1F7FD),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFF9CC4F0), width: 2.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFF9CC4F0), width: 2.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: _kBlue, width: 3),
      ),
    );
  }
}
