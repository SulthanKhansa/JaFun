import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/api_client.dart';
import '../../services/auth_gateway.dart';
import '../../services/google_auth.dart';
import '../dashboard/dashboard.dart';
import '../dashboard_guru/dashboard.dart';
import 'lengkapi_profil.dart';

const _kOrange = Color(0xFFE08A00);

/// Tombol "Masuk dengan Google" untuk siswa (`peran: 'SISWA'`) dan guru
/// (`peran: 'GURU'`).
///
/// Alur: minta ID token Google -> tukar ke backend `/auth/google` dengan
/// `peran` -> simpan sesi -> buka LengkapiProfilScreen bila profil belum
/// lengkap, atau langsung dashboard sesuai peran. Batal memilih akun bukan
/// error.
class TombolMasukGoogle extends StatefulWidget {
  const TombolMasukGoogle({
    super.key,
    this.auth,
    this.google,
    this.peran = 'SISWA',
    this.warna,
  });

  final AuthGateway? auth;
  final GoogleAuthGateway? google;
  final String peran;

  /// Warna aksen tombol; default oranye untuk siswa, biru untuk guru.
  final Color? warna;

  @override
  State<TombolMasukGoogle> createState() => _TombolMasukGoogleState();
}

class _TombolMasukGoogleState extends State<TombolMasukGoogle> {
  bool _loading = false;

  AuthGateway get _auth => widget.auth ?? authGatewayBawaan;
  GoogleAuthGateway get _google => widget.google ?? googleAuthBawaan;

  Color get _warna =>
      widget.warna ??
      (widget.peran == 'GURU' ? const Color(0xFF5AA9F0) : _kOrange);

  bool get _guru => widget.peran == 'GURU';

  Future<void> _masuk() async {
    if (_loading) return;
    if (!_google.terkonfigurasi) {
      _pesan('Masuk Google belum dikonfigurasi');
      return;
    }

    setState(() => _loading = true);
    try {
      final idToken = await _google.ambilIdToken();
      if (idToken == null) return; // dibatalkan pengguna

      final data = await _auth.masukDenganGoogle(idToken, peran: widget.peran);
      final token = data['accessToken'] as String;
      final user = (data['user'] as Map).cast<String, dynamic>();
      await ApiClient.saveSession(token, user);
      if (!mounted) return;

      final profilLengkap = data['profilLengkap'] == true;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => profilLengkap
              ? (_guru ? const DashboardGuru() : const DashboardSiswaScreen())
              : LengkapiProfilScreen(
                  user: user,
                  peran: widget.peran,
                  auth: widget.auth,
                ),
        ),
        (route) => false,
      );
    } on GoogleAuthBelumDikonfigurasi {
      _pesan('Masuk Google belum dikonfigurasi');
    } on GoogleAuthGagal catch (error) {
      _pesan(error.pesan);
    } on ApiException catch (error) {
      if (error.statusCode == 403 &&
          error.kode == kodePeranTidakCocok) {
        await _tampilkanPesanPeran(error.message);
        return;
      }
      _pesan(error.message);
    } catch (_) {
      _pesan('Gagal masuk dengan Google. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _tampilkanPesanPeran(String pesan) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: Text(
          'Peran Akun Tidak Cocok',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.w800),
        ),
        content: Text(
          pesan,
          style: GoogleFonts.baloo2(fontSize: 15),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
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
    return SizedBox(
      height: 54,
      child: OutlinedButton.icon(
        onPressed: _loading ? null : _masuk,
        icon: _loading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: _warna,
                ),
              )
            : Icon(Icons.login_rounded, size: 22, color: _warna),
        label: Text(
          _loading ? 'MEMPROSES...' : 'Masuk dengan Google',
          style: GoogleFonts.baloo2(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: _warna,
          backgroundColor: Colors.white,
          side: BorderSide(color: _warna, width: 2.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }
}
