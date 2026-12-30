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

  Future<Map<String, dynamic>> masukDenganGoogle(
    String idToken, {
    String peran = 'SISWA',
  });

  Future<Map<String, dynamic>> loginSiswa(String email, String password);

  Future<Map<String, dynamic>> loginAdmin(String email, String password);

  Future<Map<String, dynamic>> loginGuru(String email, String password);

  Future<Map<String, dynamic>> registerGuru({
    required String nama,
    required String email,
    required String sekolah,
    required String password,
  });

  Future<Map<String, dynamic>> perbaruiProfil({
    required String nama,
    required String sekolah,
    String? kelas,
    String? nisn,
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
  Future<Map<String, dynamic>> masukDenganGoogle(
    String idToken, {
    String peran = 'SISWA',
  }) => JafunApi.masukDenganGoogle(idToken, peran: peran);

  @override
  Future<Map<String, dynamic>> loginSiswa(String email, String password) =>
      JafunApi.loginSiswa(email, password);

  @override
  Future<Map<String, dynamic>> loginAdmin(String email, String password) =>
      JafunApi.loginAdmin(email, password);

  @override
  Future<Map<String, dynamic>> loginGuru(String email, String password) =>
      JafunApi.loginGuru(email, password);

  @override
  Future<Map<String, dynamic>> registerGuru({
    required String nama,
    required String email,
    required String sekolah,
    required String password,
  }) => JafunApi.registerGuru(
    nama: nama,
    email: email,
    sekolah: sekolah,
    password: password,
  );

  @override
  Future<Map<String, dynamic>> perbaruiProfil({
    required String nama,
    required String sekolah,
    String? kelas,
    String? nisn,
  }) => JafunApi.perbaruiProfil(
    nama: nama,
    sekolah: sekolah,
    kelas: kelas,
    nisn: nisn,
  );
}

const AuthGateway authGatewayBawaan = JafunAuthGateway();
