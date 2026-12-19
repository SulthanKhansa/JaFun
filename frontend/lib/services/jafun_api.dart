import 'dart:typed_data';

import 'api_client.dart';

/// Kumpulan endpoint backend JaFun dengan tipe data yang jelas.
class JafunApi {
  // ---------- Auth ----------
  static Future<Map<String, dynamic>> loginSiswa(
    String email,
    String password,
  ) async {
    final data = await ApiClient.post(
      '/auth/login/siswa',
      body: {'email': email, 'password': password},
      auth: false,
    );
    return (data as Map).cast<String, dynamic>();
  }

  /// Meminta kode reset kata sandi. Backend selalu membalas pesan netral 200.
  static Future<Map<String, dynamic>> lupaPassword(String email) async {
    final data = await ApiClient.post(
      '/auth/lupa-password',
      body: {'email': email},
      auth: false,
    );
    return (data as Map).cast<String, dynamic>();
  }

  /// Mengesahkan kode 6 digit dan mengganti kata sandi.
  static Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String kode,
    required String passwordBaru,
  }) async {
    final data = await ApiClient.post(
      '/auth/reset-password',
      body: {'email': email, 'kode': kode, 'passwordBaru': passwordBaru},
      auth: false,
    );
    return (data as Map).cast<String, dynamic>();
  }

  /// Menukar ID token Google (dari aplikasi) menjadi sesi JaFun.
  /// [peran] membedakan pintu masuk siswa (`SISWA`) dan guru (`GURU`).
  static Future<Map<String, dynamic>> masukDenganGoogle(
    String idToken, {
    String peran = 'SISWA',
  }) async {
    final data = await ApiClient.post(
      '/auth/google',
      body: {'idToken': idToken, 'peran': peran},
      auth: false,
    );
    return (data as Map).cast<String, dynamic>();
  }

  /// Melengkapi data profil yang sedang masuk (butuh JWT).
  /// Siswa mengirim nama, sekolah, kelas, NISN; guru hanya nama dan sekolah.
  static Future<Map<String, dynamic>> perbaruiProfil({
    required String nama,
    required String sekolah,
    String? kelas,
    String? nisn,
  }) async {
    final body = <String, dynamic>{'nama': nama, 'sekolah': sekolah};
    if (kelas != null) body['kelas'] = kelas;
    if (nisn != null) body['nisn'] = nisn;
    final data = await ApiClient.patch('/auth/profil', body: body);
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> registerSiswa({
    required String nama,
    required String email,
    required String nisn,
    String kelas = 'Umum',
    required String password,
  }) async {
    final data = await ApiClient.post(
      '/auth/register/siswa',
      body: {
        'nama': nama,
        'email': email,
        'nisn': nisn,
        'kelas': kelas,
        'password': password,
      },
      auth: false,
    );
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> verifikasiOtp({
    required String email,
    required String kode,
  }) async {
    final data = await ApiClient.post(
      '/auth/verify-otp',
      body: {'email': email, 'kode': kode},
      auth: false,
    );
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> kirimUlangOtp(String email) async {
    final data = await ApiClient.post(
      '/auth/otp/kirim-ulang',
      body: {'email': email},
      auth: false,
    );
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> loginGuru(
    String email,
    String password,
  ) async {
    final data = await ApiClient.post(
      '/auth/login/guru',
      body: {'email': email, 'password': password},
      auth: false,
    );
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> registerGuru({
    required String nama,
    required String email,
    required String sekolah,
    required String password,
  }) async {
    final data = await ApiClient.post(
      '/auth/register/guru',
      body: {
        'nama': nama,
        'email': email,
        'sekolah': sekolah,
        'password': password,
      },
      auth: false,
    );
    return (data as Map).cast<String, dynamic>();
  }

  // ---------- Profil siswa ----------
  static Future<Map<String, dynamic>> profil() async {
    final data = await ApiClient.get('/siswa/me');
    return (data as Map).cast<String, dynamic>();
  }

  static Future<List<dynamic>> lencana() async {
    final data = await ApiClient.get('/siswa/me/lencana');
    return data as List<dynamic>;
  }

  static Future<Map<String, dynamic>> updateProfil(
    Map<String, dynamic> body,
  ) async {
    final data = await ApiClient.patch('/siswa/me', body: body);
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> misiHarian() async {
    final data = await ApiClient.get('/siswa/me/misi-harian');
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> gabungKelas(String kode) async {
    final data = await ApiClient.post(
      '/siswa/me/gabung-kelas',
      body: {'kode': kode},
    );
    return (data as Map).cast<String, dynamic>();
  }

  // ---------- Flashcard ----------
  static Future<List<dynamic>> flashcardSets() async {
    final data = await ApiClient.get('/flashcard/sets');
    return data as List<dynamic>;
  }

  static Future<Map<String, dynamic>> flashcardSetDetail(String id) async {
    final data = await ApiClient.get('/flashcard/sets/$id');
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> simpanSet({
    String? id,
    required String judul,
    required String deskripsi,
    required List<Map<String, String>> kartu,
    String? kelasId,
  }) async {
    final body = {
      'judul': judul,
      'deskripsi': deskripsi,
      'kartu': kartu,
      if (kelasId != null) 'kelasId': kelasId,
    };
    final data = id == null
        ? await ApiClient.post('/flashcard/sets', body: body)
        : await ApiClient.patch('/flashcard/sets/$id', body: body);
    return (data as Map).cast<String, dynamic>();
  }

  static Future<void> hapusSet(String id) async {
    await ApiClient.delete('/flashcard/sets/$id');
  }

  static Future<Map<String, dynamic>> kirimProgressKartu(
    int flashcardId, {
    required bool benar,
  }) async {
    final data = await ApiClient.post(
      '/flashcard/progress',
      body: {'flashcardId': flashcardId, 'benar': benar},
    );
    return (data as Map).cast<String, dynamic>();
  }

  // ---------- Modul PDF ----------
  static Future<List<dynamic>> materi() async {
    final data = await ApiClient.get('/materi');
    return data as List<dynamic>;
  }

  static Future<Uint8List> unduhMateri(int id) async {
    return ApiClient.getBytes('/materi/$id/file');
  }

  static Future<Map<String, dynamic>> guruUnggahMateri({
    required String kelasId,
    required String judul,
    required String deskripsi,
    required String filePath,
  }) async {
    final data = await ApiClient.postMultipart(
      '/materi',
      fields: {'kelasId': kelasId, 'judul': judul, 'deskripsi': deskripsi},
      filePath: filePath,
      timeout: const Duration(seconds: 120),
    );
    return (data as Map).cast<String, dynamic>();
  }

  static Future<void> guruHapusMateri(int id) async {
    await ApiClient.delete('/materi/$id');
  }

  // ---------- Game ----------
  static Future<Map<String, dynamic>> kirimSkor({
    required String game,
    required int score,
    required int durationSec,
  }) async {
    final data = await ApiClient.post(
      '/game/score',
      body: {'game': game, 'score': score, 'durationSec': durationSec},
    );
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> riwayatGame() async {
    final data = await ApiClient.get('/game/score');
    return (data as Map).cast<String, dynamic>();
  }

  // ---------- Peringkat ----------
  static Future<Map<String, dynamic>> peringkatGlobal({int limit = 20}) async {
    final data = await ApiClient.get('/peringkat/global?limit=$limit');
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> peringkatKelas({int limit = 20}) async {
    final data = await ApiClient.get('/peringkat/kelas?limit=$limit');
    return (data as Map).cast<String, dynamic>();
  }

  // ---------- Guru ----------
  static Future<Map<String, dynamic>> guruRingkasan() async {
    final data = await ApiClient.get('/guru/ringkasan');
    return (data as Map).cast<String, dynamic>();
  }

  static Future<List<dynamic>> guruSiswa({String? kelas}) async {
    final query = kelas == null || kelas.isEmpty
        ? ''
        : '?kelas=${Uri.encodeQueryComponent(kelas)}';
    final data = await ApiClient.get('/guru/siswa$query');
    return data as List<dynamic>;
  }

  static Future<Map<String, dynamic>> guruSiswaDetail(String id) async {
    final data = await ApiClient.get('/guru/siswa/$id');
    return (data as Map).cast<String, dynamic>();
  }

  static Future<List<dynamic>> guruKelas() async {
    final data = await ApiClient.get('/guru/kelas');
    return data as List<dynamic>;
  }

  static Future<List<dynamic>> guruKelasSaya() async {
    final data = await ApiClient.get('/guru/kelas-saya');
    return data as List<dynamic>;
  }

  static Future<Map<String, dynamic>> guruBuatKelas(String nama) async {
    final data = await ApiClient.post('/guru/kelas', body: {'nama': nama});
    return (data as Map).cast<String, dynamic>();
  }

  // ---------- Chatbot ----------
  static Future<Map<String, dynamic>> tanyaChatbot(String pesan) async {
    final data = await ApiClient.post(
      '/chatbot/tanya',
      body: {'pesan': pesan},
      // Backend memberi waktu sampai 50 detik ke layanan AI eksternal.
      timeout: const Duration(seconds: 55),
    );
    return (data as Map).cast<String, dynamic>();
  }

  static Future<List<dynamic>> riwayatChatbot() async {
    final data = await ApiClient.get('/chatbot/riwayat');
    final map = (data as Map).cast<String, dynamic>();
    return (map['pesan'] as List<dynamic>?) ?? const [];
  }

  static Future<void> hapusRiwayatChatbot() async {
    await ApiClient.delete('/chatbot/riwayat');
  }

  // ---------- Admin ----------
  static Future<Map<String, dynamic>> loginAdmin(
    String email,
    String password,
  ) async {
    final data = await ApiClient.post(
      '/auth/login/admin',
      body: {'email': email, 'password': password},
      auth: false,
    );
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> adminRingkasan() async {
    final data = await ApiClient.get('/admin/ringkasan');
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> adminUsers({
    String? role,
    String? cari,
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (role != null && role.isNotEmpty) 'role': role,
      if (cari != null && cari.isNotEmpty) 'cari': cari,
    };
    final query = params.entries
        .map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    final data = await ApiClient.get('/admin/users?$query');
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> adminUbahUser(
    String id,
    Map<String, dynamic> body,
  ) async {
    final data = await ApiClient.patch('/admin/users/$id', body: body);
    return (data as Map).cast<String, dynamic>();
  }

  static Future<void> adminHapusUser(String id) async {
    await ApiClient.delete('/admin/users/$id');
  }

  static Future<List<dynamic>> adminSets() async {
    final data = await ApiClient.get('/admin/sets');
    return data as List<dynamic>;
  }

  static Future<Map<String, dynamic>> adminSetDetail(String id) async {
    final data = await ApiClient.get('/admin/sets/$id');
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Map<String, dynamic>> adminSimpanSet({
    String? id,
    required String judul,
    required String deskripsi,
    required List<Map<String, String>> kartu,
  }) async {
    final body = {'judul': judul, 'deskripsi': deskripsi, 'kartu': kartu};
    final data = id == null
        ? await ApiClient.post('/admin/sets', body: body)
        : await ApiClient.patch('/admin/sets/$id', body: body);
    return (data as Map).cast<String, dynamic>();
  }

  static Future<void> adminHapusSet(String id) async {
    await ApiClient.delete('/admin/sets/$id');
  }

  static Future<List<dynamic>> adminMateri() async {
    final data = await ApiClient.get('/admin/materi');
    return data as List<dynamic>;
  }

  static Future<Map<String, dynamic>> adminUnggahMateri({
    required String judul,
    required String deskripsi,
    required String filePath,
  }) async {
    final data = await ApiClient.postMultipart(
      '/admin/materi',
      fields: {'judul': judul, 'deskripsi': deskripsi},
      filePath: filePath,
      timeout: const Duration(seconds: 120),
    );
    return (data as Map).cast<String, dynamic>();
  }

  static Future<void> adminHapusMateri(int id) async {
    await ApiClient.delete('/admin/materi/$id');
  }

  static Future<List<dynamic>> adminLencana() async {
    final data = await ApiClient.get('/admin/lencana');
    return data as List<dynamic>;
  }

  static Future<List<dynamic>> adminSkor({int limit = 50}) async {
    final data = await ApiClient.get('/admin/skor?limit=$limit');
    return data as List<dynamic>;
  }

  static Future<List<dynamic>> adminChat({int limit = 50}) async {
    final data = await ApiClient.get('/admin/chat?limit=$limit');
    return data as List<dynamic>;
  }
}
