import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../dashboard_guru/dashboard.dart';
import '../../../services/api_client.dart';
import '../../../services/auth_gateway.dart';
import '../../../services/google_auth.dart';
import '../lupa_password.dart';
import '../otp/otp_verifikasi.dart';
import '../register/gururegister.dart'; // sesuaikan nama file dengan punyamu
import '../tombol_masuk_google.dart';

const _kNavy = Color(0xFF1F3A5F);
const _kBlue = Color(0xFF5AA9F0);
const _kBlueDark = Color(0xFF2B75B8);

class GuruLoginScreen extends StatefulWidget {
  const GuruLoginScreen({super.key, this.auth, this.google});

  /// Opsional untuk widget test (fake tanpa jaringan).
  final AuthGateway? auth;
  final GoogleAuthGateway? google;

  @override
  State<GuruLoginScreen> createState() => _GuruLoginScreenState();
}

class _GuruLoginScreenState extends State<GuruLoginScreen> {
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  bool _loading = false;

  AuthGateway get _auth => widget.auth ?? authGatewayBawaan;

  @override
  void dispose() {
    _emailController.dispose();
    _passController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passController.text;

    if (email.isEmpty || password.isEmpty) {
      _pesan('Email dan kata sandi wajib diisi.');
      return;
    }

    setState(() => _loading = true);
    try {
      final data = await _auth.loginGuru(email, password);
      await ApiClient.saveSession(
        data['accessToken'] as String,
        (data['user'] as Map).cast<String, dynamic>(),
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardGuru()),
      );
    } on ApiException catch (error) {
      // Hanya 403 email belum diverifikasi yang membuka layar OTP guru.
      if (emailBelumTerverifikasi(error) && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OtpVerifikasiScreen(email: email, peran: 'GURU'),
          ),
        );
        return;
      }
      _pesan(error.message);
    } catch (_) {
      _pesan('Gagal masuk. Coba lagi.');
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
              left: -40,
              child: _buildBubble(140, const Color(0xFFBFE0FF)),
            ),
            Positioned(
              bottom: -50,
              right: -30,
              child: _buildBubble(160, const Color(0xFFFFD966)),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. IKON
                      Center(
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: _kBlue,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 5),
                            boxShadow: const [
                              BoxShadow(
                                color: _kBlueDark,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.school_rounded,
                            size: 56,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 2. JUDUL
                      Text(
                        'Portal Guru',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.baloo2(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                          color: _kNavy,
                        ),
                      ),
                      Text(
                        'Masuk untuk mengelola kelas dan melihat progres siswa.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.baloo2(
                          fontSize: 15,
                          height: 1.2,
                          color: _kNavy,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // 3. KARTU FORM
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
                            _buildLabel('Email / NIP'),
                            TextField(
                              controller: _emailController,
                              decoration: _buildDecoration(
                                hint: 'guru@sekolah.sch.id',
                                icon: Icons.person_rounded,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildLabel('Password'),
                            TextField(
                              controller: _passController,
                              obscureText: true,
                              decoration: _buildDecoration(
                                hint: 'Masukkan password',
                                icon: Icons.lock_rounded,
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          LupaPasswordScreen(auth: widget.auth),
                                    ),
                                  );
                                },
                                child: Text(
                                  'Lupa kata sandi?',
                                  style: GoogleFonts.baloo2(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: _kBlueDark,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // 4. TOMBOL MASUK
                      Container(
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: const [
                            BoxShadow(color: _kBlueDark, offset: Offset(0, 5)),
                          ],
                        ),
                        child: ElevatedButton.icon(
                          onPressed: _loading ? null : _login,
                          icon: _loading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.login_rounded, size: 26),
                          label: Text(
                            _loading ? 'MEMPROSES...' : 'Masuk Dashboard',
                            style: GoogleFonts.baloo2(
                              fontSize: 20,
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

                      // 4b. TOMBOL MASUK DENGAN GOOGLE (khusus guru)
                      TombolMasukGoogle(
                        auth: widget.auth,
                        google: widget.google,
                        peran: 'GURU',
                        warna: _kBlue,
                      ),
                      const SizedBox(height: 12),

                      // 5. LINK DAFTAR GURU
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Belum punya akun?',
                            style: GoogleFonts.baloo2(
                              fontSize: 15,
                              color: _kNavy,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => GuruRegisterScreen(
                                    auth: widget.auth,
                                    google: widget.google,
                                  ),
                                ),
                              );
                            },
                            child: Text(
                              'Daftar Guru',
                              style: GoogleFonts.baloo2(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: _kBlueDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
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
