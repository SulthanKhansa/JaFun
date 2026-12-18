import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/api_client.dart';
import '../../services/auth_gateway.dart';
import 'reset_password.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kYellow = Color(0xFFFFB400);
const _kYellowDark = Color(0xFFC98A00);

/// Langkah pertama reset kata sandi: memasukkan email akun.
class LupaPasswordScreen extends StatefulWidget {
  const LupaPasswordScreen({super.key, this.auth});

  final AuthGateway? auth;

  @override
  State<LupaPasswordScreen> createState() => _LupaPasswordScreenState();
}

class _LupaPasswordScreenState extends State<LupaPasswordScreen> {
  final _emailController = TextEditingController();
  bool _loading = false;

  AuthGateway get _auth => widget.auth ?? authGatewayBawaan;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (_loading) return;
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _pesan('Email wajib diisi.');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      _pesan('Alamat email belum valid.');
      return;
    }

    setState(() => _loading = true);
    try {
      final data = await _auth.lupaPassword(email);
      if (!mounted) return;
      final pesanNetral =
          (data['message'] as String?) ??
          'Jika email terdaftar, kode reset sudah dikirim ke email kamu.';
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResetPasswordScreen(
            email: email,
            auth: widget.auth,
            pesanAwal: pesanNetral,
          ),
        ),
      );
    } on ApiException catch (error) {
      _pesan(error.message);
    } catch (_) {
      _pesan('Gagal mengirim kode reset. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _pesan(String teks) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: const Color(0xFFD1604A)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6),
      appBar: AppBar(
        title: Text(
          'Lupa Kata Sandi',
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
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFFE08A), _kYellow],
                      ),
                      border: Border.all(color: Colors.white, width: 5),
                      boxShadow: const [
                        BoxShadow(color: _kYellowDark, offset: Offset(0, 5)),
                      ],
                    ),
                    child: const Icon(
                      Icons.lock_reset_rounded,
                      size: 52,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Atur Ulang Kata Sandi',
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
                  'Masukkan email akunmu. Kami akan mengirim kode 6 digit bila '
                  'email terdaftar.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.baloo2(
                    fontSize: 15,
                    height: 1.2,
                    color: _kBrown,
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: const Color(0xFFFFE3A3),
                      width: 3,
                    ),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFFFE3A3), offset: Offset(0, 6)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 6),
                        child: Text(
                          'Email',
                          style: GoogleFonts.baloo2(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: _kBrown,
                          ),
                        ),
                      ),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: InputDecoration(
                          hintText: 'nama@email.com',
                          hintStyle: GoogleFonts.baloo2(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                          prefixIcon: const Icon(
                            Icons.mail_rounded,
                            color: _kOrange,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFFFF8E8),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: const BorderSide(
                              color: Color(0xFFFFD966),
                              width: 2.5,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: const BorderSide(
                              color: Color(0xFFFFD966),
                              width: 2.5,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: const BorderSide(
                              color: _kYellow,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  height: 58,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(color: _kYellowDark, offset: Offset(0, 5)),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _kirim,
                    icon: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded, size: 24),
                    label: Text(
                      _loading ? 'MENGIRIM...' : 'KIRIM KODE',
                      style: GoogleFonts.baloo2(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kYellow,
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
