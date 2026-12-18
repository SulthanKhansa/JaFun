import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../dashboard/dashboard.dart';
import '../../../services/api_client.dart';
import '../../../services/auth_gateway.dart';
import '../../../services/google_auth.dart';
import '../../../services/jafun_api.dart';
import '../lupa_password.dart';
import '../otp/otp_verifikasi.dart';
import '../register/userregister.dart';
import '../tombol_masuk_google.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kYellow = Color(0xFFFFB400);
const _kYellowDark = Color(0xFFC98A00);

class UserLoginScreen extends StatefulWidget {
  const UserLoginScreen({super.key, this.auth, this.google});

  /// Opsional untuk widget test (fake tanpa jaringan).
  final AuthGateway? auth;
  final GoogleAuthGateway? google;

  @override
  State<UserLoginScreen> createState() => _UserLoginScreenState();
}

class _UserLoginScreenState extends State<UserLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _pesan('Email dan kata sandi wajib diisi.');
      return;
    }

    setState(() => _loading = true);
    try {
      final data = await JafunApi.loginSiswa(email, password);
      await ApiClient.saveSession(
        data['accessToken'] as String,
        (data['user'] as Map).cast<String, dynamic>(),
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardSiswaScreen()),
      );
    } on ApiException catch (error) {
      // 403 = email belum diverifikasi: arahkan ke halaman kode OTP.
      if (error.statusCode == 403 && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OtpVerifikasiScreen(email: email),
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
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(teks),
        duration: const Duration(seconds: 10),
        backgroundColor: const Color(0xFFD1604A),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6), // sama dengan ujung atas gradasi
      appBar: AppBar(
        title: Text(
          'Masuk Siswa',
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
        // Stack: lingkaran dekorasi di belakang, isi halaman di depan
        child: Stack(
          children: [
            Positioned(top: -40, right: -40, child: _buildBubble(140, const Color(0xFFFFD966))),
            Positioned(bottom: -50, left: -30, child: _buildBubble(160, const Color(0xFFBFE0FF))),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. MASKOT
                    Center(
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFFE08A), _kYellow],
                          ),
                          border: Border.all(color: Colors.white, width: 5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.orange.withOpacity(0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.pets_rounded, size: 56, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 2. JUDUL
                    Text(
                      'Selamat Datang Kembali',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.baloo2(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        color: _kOrange,
                      ),
                    ),
                    Text(
                      'Masukkan email dan kata sandi untuk melanjutkan belajar.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.baloo2(fontSize: 15, height: 1.2, color: _kBrown),
                    ),
                    const SizedBox(height: 22),

                    // 3. KARTU FORM
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: const Color(0xFFFFE3A3), width: 3),
                        boxShadow: const [BoxShadow(color: Color(0xFFFFE3A3), offset: Offset(0, 6))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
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

                          _buildLabel('Kata Sandi'),
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: _buildDecoration(
                              hint: 'Masukkan kata sandi',
                              icon: Icons.lock_rounded,
                              // Tombol mata untuk lihat/sembunyikan sandi
                              suffix: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                                  color: Colors.grey,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => LupaPasswordScreen(
                                      auth: widget.auth,
                                    ),
                                  ),
                                );
                              },
                              child: Text(
                                'Lupa kata sandi?',
                                style: GoogleFonts.baloo2(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: _kOrange,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 4. TOMBOL MASUK (dibungkus Container agar punya bayangan tebal)
                    Container(
                      height: 60,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: const [BoxShadow(color: _kYellowDark, offset: Offset(0, 5))],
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
                            : const Icon(Icons.play_arrow_rounded, size: 28),
                        label: Text(
                          _loading ? 'MEMPROSES...' : 'MASUK KE KELAS',
                          style: GoogleFonts.baloo2(fontSize: 19, fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kYellow,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 4b. TOMBOL MASUK DENGAN GOOGLE (khusus siswa)
                    TombolMasukGoogle(auth: widget.auth, google: widget.google),
                    const SizedBox(height: 12),

                    // 5. LINK DAFTAR
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Belum punya akun?', style: GoogleFonts.baloo2(fontSize: 15, color: _kBrown)),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const UserRegisterScreen()),
                            );
                          },
                          child: Text(
                            'Daftar Baru',
                            style: GoogleFonts.baloo2(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _kOrange,
                            ),
                          ),
                        ),
                      ],
                    ),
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
  InputDecoration _buildDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.baloo2(fontSize: 16, color: Colors.grey),
      prefixIcon: Icon(icon, color: _kOrange),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFFFF8E8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFFFFD966), width: 2.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFFFFD966), width: 2.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: _kYellow, width: 3),
      ),
    );
  }
}