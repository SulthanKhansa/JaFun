import 'package:google_sign_in/google_sign_in.dart';

/// Client ID Web dari Google Cloud. Diisi saat build/run:
/// `--dart-define=GOOGLE_SERVER_CLIENT_ID=<client id web>`.
/// Tidak pernah ditulis keras di kode.
const String googleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
);

/// Dilempar bila `GOOGLE_SERVER_CLIENT_ID` belum diisi.
class GoogleAuthBelumDikonfigurasi implements Exception {
  const GoogleAuthBelumDikonfigurasi();
}

/// Kegagalan lain saat meminta ID token Google (pesan aman untuk ditampilkan).
class GoogleAuthGagal implements Exception {
  const GoogleAuthGagal(this.pesan);

  final String pesan;

  @override
  String toString() => pesan;
}

/// Seam untuk alur Google Sign-In agar bisa diganti fake di widget test.
abstract class GoogleAuthGateway {
  /// False bila `GOOGLE_SERVER_CLIENT_ID` kosong.
  bool get terkonfigurasi;

  /// Mengembalikan ID token, atau null bila pengguna membatalkan.
  Future<String?> ambilIdToken();

  /// Upaya terbaik keluar dari akun Google (dipanggil setelah logout JaFun).
  Future<void> keluar();
}

class GoogleAuthSungguhan implements GoogleAuthGateway {
  Future<void>? _inisialisasi;

  @override
  bool get terkonfigurasi => googleServerClientId.trim().isNotEmpty;

  Future<void> _siap() async {
    if (!terkonfigurasi) {
      throw const GoogleAuthBelumDikonfigurasi();
    }
    final future = _inisialisasi ??= _inisialisasiAsync();
    try {
      await future;
    } catch (_) {
      // Biarkan percobaan berikutnya menginisialisasi ulang, bukan memakai
      // Future yang sudah gagal.
      if (identical(_inisialisasi, future)) _inisialisasi = null;
      rethrow;
    }
  }

  Future<void> _inisialisasiAsync() async {
    try {
      await GoogleSignIn.instance.initialize(
        serverClientId: googleServerClientId.trim(),
      );
    } catch (_) {
      throw const GoogleAuthGagal(
        'Masuk dengan Google gagal disiapkan di perangkat ini.',
      );
    }
  }

  @override
  Future<String?> ambilIdToken() async {
    if (!terkonfigurasi) {
      throw const GoogleAuthBelumDikonfigurasi();
    }
    await _siap();

    try {
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const GoogleAuthGagal(
          'Masuk dengan Google tidak didukung di perangkat ini.',
        );
      }
      final akun = await GoogleSignIn.instance.authenticate();
      final idToken = akun.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const GoogleAuthGagal(
          'ID token Google tidak tersedia. Coba lagi.',
        );
      }
      return idToken;
    } on GoogleSignInException catch (error) {
      // Batal memilih akun bukan error.
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw const GoogleAuthGagal('Gagal masuk dengan Google. Coba lagi.');
    }
  }

  @override
  Future<void> keluar() async {
    if (!terkonfigurasi) return;
    try {
      await _siap();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Pembersihan akun Google bersifat upaya terbaik; logout JaFun tetap jalan.
    }
  }
}

final GoogleAuthGateway googleAuthBawaan = GoogleAuthSungguhan();
