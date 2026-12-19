import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../services/api_client.dart';
import '../../../services/jafun_api.dart';
import '../../dashboard/dashboard.dart';
import '../../dashboard_guru/dashboard.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kYellow = Color(0xFFFFB400);
const _kYellowDark = Color(0xFFC98A00);

/// Halaman verifikasi email: memasukkan 6 angka yang dikirim lewat email.
/// [peran] menentukan dashboard tujuan setelah verifikasi berhasil.
class OtpVerifikasiScreen extends StatefulWidget {
  const OtpVerifikasiScreen({
    super.key,
    required this.email,
    this.peran = 'SISWA',
  });

  final String email;
  final String peran;

  @override
  State<OtpVerifikasiScreen> createState() => _OtpVerifikasiScreenState();
}

class _OtpVerifikasiScreenState extends State<OtpVerifikasiScreen> {
  final _kodeController = TextEditingController();
  bool _loading = false;
  bool _mengirimUlang = false;
  int _sisaDetik = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _kodeController.dispose();
    super.dispose();
  }

  void _mulaiHitungMundur() {
    _timer?.cancel();
    setState(() => _sisaDetik = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _sisaDetik--);
      if (_sisaDetik <= 0) timer.cancel();
    });
  }

  Future<void> _verifikasi() async {
    final kode = _kodeController.text.trim();
    if (kode.length != 6) {
      _pesan('Kode verifikasi terdiri dari 6 angka.');
      return;
    }

    setState(() => _loading = true);
    try {
      final data = await JafunApi.verifikasiOtp(
        email: widget.email,
        kode: kode,
      );
      await ApiClient.saveSession(
        data['accessToken'] as String,
        (data['user'] as Map).cast<String, dynamic>(),
      );
      if (!mounted) return;
      final guru = widget.peran == 'GURU';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            guru
                ? 'Email terverifikasi. Selamat mengajar!'
                : 'Email terverifikasi. Selamat belajar!',
          ),
          backgroundColor: const Color(0xFF3FA34D),
        ),
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) =>
              guru ? const DashboardGuru() : const DashboardSiswaScreen(),
        ),
        (route) => false,
      );
    } on ApiException catch (error) {
      _pesan(error.message);
    } catch (_) {
      _pesan('Gagal memverifikasi. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _kirimUlang() async {
    setState(() => _mengirimUlang = true);
    try {
      final data = await JafunApi.kirimUlangOtp(widget.email);
      _pesan(
        (data['pesan'] as String?) ?? 'Kode baru sudah dikirim.',
        sukses: true,
      );
      _mulaiHitungMundur();
    } on ApiException catch (error) {
      _pesan(error.message);
    } catch (_) {
      _pesan('Gagal mengirim ulang kode.');
    } finally {
      if (mounted) setState(() => _mengirimUlang = false);
    }
  }

  void _pesan(String teks, {bool sukses = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(teks),
        backgroundColor: sukses
            ? const Color(0xFF3FA34D)
            : const Color(0xFFD1604A),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6),
      appBar: AppBar(
        title: Text(
          'Verifikasi Email',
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
            Positioned(
              top: -40,
              right: -40,
              child: _buildBubble(140, const Color(0xFFFFD966)),
            ),
            Positioned(
              bottom: -50,
              left: -30,
              child: _buildBubble(160, const Color(0xFFBFE0FF)),
            ),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                        child: const Icon(
                          Icons.mark_email_read_rounded,
                          size: 52,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Cek Email Kamu',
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
                      'Masukkan 6 angka yang kami kirim ke\n${widget.email}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.baloo2(
                        fontSize: 15,
                        height: 1.3,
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
                          BoxShadow(
                            color: Color(0xFFFFE3A3),
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _kodeController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.baloo2(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 12,
                          color: _kBrown,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: '------',
                          hintStyle: GoogleFonts.baloo2(
                            fontSize: 32,
                            letterSpacing: 12,
                            color: Colors.grey.shade400,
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
                    ),
                    const SizedBox(height: 24),
                    Container(
                      height: 60,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: const [
                          BoxShadow(color: _kYellowDark, offset: Offset(0, 5)),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: _loading ? null : _verifikasi,
                        icon: _loading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.verified_rounded, size: 26),
                        label: Text(
                          _loading ? 'MEMERIKSA...' : 'VERIFIKASI',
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
                    const SizedBox(height: 12),
                    Center(
                      child: _sisaDetik > 0
                          ? Text(
                              'Kirim ulang dalam $_sisaDetik detik',
                              style: GoogleFonts.baloo2(
                                fontSize: 15,
                                color: _kBrown.withOpacity(0.7),
                              ),
                            )
                          : TextButton(
                              onPressed: _mengirimUlang ? null : _kirimUlang,
                              child: Text(
                                _mengirimUlang
                                    ? 'MENGIRIM...'
                                    : 'Kirim Ulang Kode',
                                style: GoogleFonts.baloo2(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: _kOrange,
                                ),
                              ),
                            ),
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
}
