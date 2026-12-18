import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/api_client.dart';
import '../../services/auth_gateway.dart';

const _kOrange = Color(0xFFE08A00);
const _kBrown = Color(0xFF5A4A3A);
const _kYellow = Color(0xFFFFB400);
const _kYellowDark = Color(0xFFC98A00);

/// Langkah kedua reset kata sandi: kode 6 digit + kata sandi baru.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    required this.email,
    this.auth,
    this.pesanAwal,
  });

  final String email;
  final AuthGateway? auth;
  final String? pesanAwal;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _kodeController = TextEditingController();
  final _sandiController = TextEditingController();
  final _konfirmasiController = TextEditingController();
  bool _obscureSandi = true;
  bool _obscureKonfirmasi = true;
  bool _loading = false;
  bool _mengirimUlang = false;
  int _sisaDetik = 60;
  Timer? _timer;

  AuthGateway get _auth => widget.auth ?? authGatewayBawaan;

  @override
  void initState() {
    super.initState();
    _mulaiHitungMundur();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _kodeController.dispose();
    _sandiController.dispose();
    _konfirmasiController.dispose();
    super.dispose();
  }

  void _mulaiHitungMundur() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_sisaDetik <= 1) {
          _sisaDetik = 0;
          timer.cancel();
        } else {
          _sisaDetik--;
        }
      });
    });
  }

  Future<void> _kirim() async {
    if (_loading) return;
    final kode = _kodeController.text.trim();
    final sandi = _sandiController.text;
    final konfirmasi = _konfirmasiController.text;

    if (!RegExp(r'^\d{6}$').hasMatch(kode)) {
      _pesan('Kode reset harus 6 digit angka.');
      return;
    }
    if (sandi.length < 6) {
      _pesan('Kata sandi minimal 6 karakter.');
      return;
    }
    if (sandi.length > 72) {
      _pesan('Kata sandi maksimal 72 karakter.');
      return;
    }
    if (konfirmasi != sandi) {
      _pesan('Konfirmasi kata sandi tidak cocok.');
      return;
    }

    setState(() => _loading = true);
    try {
      final data = await _auth.resetPassword(
        email: widget.email,
        kode: kode,
        passwordBaru: sandi,
      );
      if (!mounted) return;
      final pesan =
          (data['message'] as String?) ??
          'Kata sandi berhasil direset. Silakan masuk dengan kata sandi baru.';
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(pesan),
          backgroundColor: const Color(0xFF3FA34D),
        ),
      );
    } on ApiException catch (error) {
      _pesan(error.message);
    } catch (_) {
      _pesan('Gagal mereset kata sandi. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _kirimUlang() async {
    if (_sisaDetik > 0 || _mengirimUlang || _loading) return;
    setState(() => _mengirimUlang = true);
    try {
      final data = await _auth.lupaPassword(widget.email);
      if (!mounted) return;
      setState(() => _sisaDetik = 60);
      _mulaiHitungMundur();
      _pesan(
        (data['message'] as String?) ??
            'Jika email terdaftar, kode reset sudah dikirim ke email kamu.',
        sukses: true,
      );
    } on ApiException catch (error) {
      _pesan(error.message);
    } catch (_) {
      _pesan('Gagal mengirim ulang kode. Coba lagi.');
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

  InputDecoration _dekorasi(String hint, IconData icon, {Widget? suffix}) {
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
    final infoNetral =
        widget.pesanAwal ??
        'Jika email terdaftar, kode reset sudah dikirim ke email kamu.';
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3D6),
      appBar: AppBar(
        title: Text(
          'Reset Kata Sandi',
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
                  'Masukkan Kode',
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
                  'Kode dikirim ke ${widget.email}',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.baloo2(fontSize: 15, color: _kBrown),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFFE3A3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, color: _kOrange),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          infoNetral,
                          style: GoogleFonts.baloo2(
                            fontSize: 14,
                            color: _kBrown,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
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
                      _label('Kode Reset (6 digit)'),
                      TextField(
                        controller: _kodeController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: _dekorasi(
                          'Contoh: 123456',
                          Icons.pin_rounded,
                        ).copyWith(counterText: ''),
                      ),
                      const SizedBox(height: 14),
                      _label('Kata Sandi Baru'),
                      TextField(
                        controller: _sandiController,
                        obscureText: _obscureSandi,
                        decoration: _dekorasi(
                          'Minimal 6 karakter',
                          Icons.lock_rounded,
                          suffix: IconButton(
                            icon: Icon(
                              _obscureSandi
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              color: Colors.grey,
                            ),
                            onPressed: () =>
                                setState(() => _obscureSandi = !_obscureSandi),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _label('Konfirmasi Kata Sandi Baru'),
                      TextField(
                        controller: _konfirmasiController,
                        obscureText: _obscureKonfirmasi,
                        decoration: _dekorasi(
                          'Ulangi kata sandi baru',
                          Icons.lock_outline_rounded,
                          suffix: IconButton(
                            icon: Icon(
                              _obscureKonfirmasi
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              color: Colors.grey,
                            ),
                            onPressed: () => setState(
                              () => _obscureKonfirmasi = !_obscureKonfirmasi,
                            ),
                          ),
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
                        : const Icon(Icons.check_circle_rounded, size: 24),
                    label: Text(
                      _loading ? 'MENYIMPAN...' : 'RESET KATA SANDI',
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
                const SizedBox(height: 10),
                Center(
                  child: TextButton.icon(
                    onPressed: (_sisaDetik > 0 || _mengirimUlang || _loading)
                        ? null
                        : _kirimUlang,
                    icon: _mengirimUlang
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded),
                    label: Text(
                      _sisaDetik > 0
                          ? 'Kirim ulang dalam $_sisaDetik dtk'
                          : 'Kirim Ulang Kode',
                      style: GoogleFonts.baloo2(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _kBrown,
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
