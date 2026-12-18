import 'jafun_api.dart';

/// Seam tipis untuk endpoint autentikasi baru supaya widget test bisa memakai
/// fake tanpa jaringan nyata (pola sama seperti `PembacaAksara`).
abstract class AuthGateway {
  Future<Map<String, dynamic>> lupaPassword(String email);

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String kode,
    required String passwordBaru,
  });

  Future<Map<String, dynamic>> masukDenganGoogle(String idToken);

  Future<Map<String, dynamic>> perbaruiProfil({
    required String nama,
    required String sekolah,
    required String kelas,
    required String nisn,
  });
}

class JafunAuthGateway implements AuthGateway {
  const JafunAuthGateway();

  @override
  Future<Map<String, dynamic>> lupaPassword(String email) =>
      JafunApi.lupaPassword(email);

  @override
  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String kode,
    required String passwordBaru,
  }) => JafunApi.resetPassword(
    email: email,
    kode: kode,
    passwordBaru: passwordBaru,
  );

  @override
  Future<Map<String, dynamic>> masukDenganGoogle(String idToken) =>
      JafunApi.masukDenganGoogle(idToken);

  @override
  Future<Map<String, dynamic>> perbaruiProfil({
    required String nama,
    required String sekolah,
    required String kelas,
    required String nisn,
  }) => JafunApi.perbaruiProfil(
    nama: nama,
    sekolah: sekolah,
    kelas: kelas,
    nisn: nisn,
  );
}

const AuthGateway authGatewayBawaan = JafunAuthGateway();
