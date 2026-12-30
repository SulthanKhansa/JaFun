import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'google_auth.dart';

const String kodeEmailBelumVerifikasi = 'EMAIL_BELUM_VERIFIKASI';
const String kodePeranTidakCocok = 'PERAN_TIDAK_COCOK';

/// Apakah error 403 menandakan email belum diverifikasi.
/// Kode `EMAIL_BELUM_VERIFIKASI` dipakai backend baru; untuk server lama
/// (tanpa `kode`) pesan yang menyebut "belum diverifikasi" tetap dikenali.
bool emailBelumTerverifikasi(ApiException error) {
  if (error.statusCode != 403) return false;
  if (error.kode != null) return error.kode == kodeEmailBelumVerifikasi;
  return error.message.toLowerCase().contains('belum diverifikasi');
}

class ApiException implements Exception {
  ApiException(this.statusCode, this.message, {this.kode});

  final int statusCode;
  final String message;

  /// Kode error mesin dari body backend (mis. `EMAIL_BELUM_VERIFIKASI`).
  final String? kode;

  @override
  String toString() => message;
}

/// Klien HTTP tunggal untuk backend JaFun + penyimpanan sesi JWT.
class ApiClient {
  /// Klien HTTP yang dipakai; dapat diganti di tes dengan MockClient.
  static http.Client klienHttp = http.Client();

  /// Pengaman bebas-loop saat banyak permintaan berbarengan dibalas 401.
  static bool _sedangAkhiriSesi = false;

  /// Dipanggil setelah sesi dibersihkan karena 401 pada permintaan berlogin.
  /// Argumen: peran sebelum sesi dihapus dan pesan dari server.
  static Future<void> Function(String? peran, String pesan)?
  penanganSesiBerakhir;

  /// Gateway Google yang dipakai saat membersihkan sesi (bisa diganti di tes).
  static GoogleAuthGateway googleAuth = googleAuthBawaan;
  /// Android emulator mengakses host lewat 10.0.2.2.
  /// Bisa dioverride dengan: flutter run --dart-define=API_BASE_URL=...
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3001',
  );

  /// Batas waktu satu permintaan. Render free tier tidur setelah idle dan
  /// request pertama bisa butuh 30-60 detik untuk membangunkan service.
  static const Duration _timeout = Duration(seconds: 60);

  static const _tokenKey = 'jafun_token';
  static const _userKey = 'jafun_user';

  static String? _token;
  static Map<String, dynamic>? _user;

  static String? get token => _token;
  static Map<String, dynamic>? get user => _user;
  static bool get isLoggedIn => _token != null && _token!.isNotEmpty;
  static String? get role => _user?['role'] as String?;

  static Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    final rawUser = prefs.getString(_userKey);
    if (rawUser != null) {
      try {
        _user = jsonDecode(rawUser) as Map<String, dynamic>;
      } catch (_) {
        _user = null;
      }
    }
  }

  static Future<void> saveSession(
    String token,
    Map<String, dynamic> user,
  ) async {
    _token = token;
    _user = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user));
  }

  static Future<void> updateUser(Map<String, dynamic> user) async {
    _user = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user));
  }

  static Future<void> clearSession() async {
    _token = null;
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  static Future<dynamic> get(String path, {Duration? timeout}) =>
      _request('GET', path, timeout: timeout);

  static Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
    Duration? timeout,
  }) =>
      _request('POST', path, body: body, auth: auth, timeout: timeout);

  static Future<dynamic> patch(
    String path, {
    Map<String, dynamic>? body,
    Duration? timeout,
  }) =>
      _request('PATCH', path, body: body, timeout: timeout);

  static Future<dynamic> delete(String path, {Duration? timeout}) =>
      _request('DELETE', path, timeout: timeout);

  /// Mengambil berkas biner (mis. PDF) dengan token sesi.
  static Future<Uint8List> getBytes(String path, {Duration? timeout}) async {
    final uri = Uri.parse('$baseUrl$path');
    final batas = timeout ?? _timeout;
    final headers = <String, String>{
      'Accept': 'application/pdf',
      if (_token != null) 'Authorization': 'Bearer $_token',
    };

    try {
      final response = await klienHttp
          .get(uri, headers: headers)
          .timeout(batas);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response.bodyBytes;
      }
      final data = _dataJson(response.body);
      final pesan = _pesanError(data, response.statusCode);
      final error = ApiException(
        response.statusCode,
        pesan,
        kode: _kodeError(data),
      );
      if (response.statusCode == 401 && _token != null) {
        await _akhiriSesiKarena401(pesan);
      }
      throw error;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(0, 'Unduhan melebihi ${batas.inSeconds} detik.');
    } on SocketException {
      throw ApiException(0, 'Tidak bisa terhubung ke server ($baseUrl).');
    }
  }

  /// Mengunggah satu berkas lewat multipart/form-data.
  static Future<dynamic> postMultipart(
    String path, {
    required Map<String, String> fields,
    required String filePath,
    String fileField = 'file',
    Duration? timeout,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final batas = timeout ?? _timeout;

    try {
      final request = http.MultipartRequest('POST', uri);
      if (_token != null) {
        request.headers['Authorization'] = 'Bearer $_token';
      }
      request.fields.addAll(fields);
      request.files.add(
        await http.MultipartFile.fromPath(
          fileField,
          filePath,
          contentType: MediaType('application', 'pdf'),
        ),
      );

      final streamed = await klienHttp.send(request).timeout(batas);
      final response = await http.Response.fromStream(streamed);
      final dynamic data =
          response.body.isEmpty ? null : jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return data;
      }
      final pesan = _pesanError(data, response.statusCode);
      final error = ApiException(
        response.statusCode,
        pesan,
        kode: _kodeError(data),
      );
      if (response.statusCode == 401 && _token != null) {
        await _akhiriSesiKarena401(pesan);
      }
      throw error;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(0, 'Unggahan melebihi ${batas.inSeconds} detik.');
    } on SocketException {
      throw ApiException(0, 'Tidak bisa terhubung ke server ($baseUrl).');
    } on http.ClientException catch (error) {
      throw ApiException(0, 'Unggahan gagal: ${error.message}');
    } on FormatException {
      throw ApiException(0, 'Balasan server tidak valid.');
    }
  }

  static Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
    Duration? timeout,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final batas = timeout ?? _timeout;
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (auth && _token != null) 'Authorization': 'Bearer $_token',
    };

    try {
      late http.Response response;
      final encoded = body == null ? null : jsonEncode(body);

      switch (method) {
        case 'GET':
          response = await klienHttp
              .get(uri, headers: headers)
              .timeout(batas);
        case 'POST':
          response = await klienHttp
              .post(uri, headers: headers, body: encoded)
              .timeout(batas);
        case 'PATCH':
          response = await klienHttp
              .patch(uri, headers: headers, body: encoded)
              .timeout(batas);
        case 'DELETE':
          response = await klienHttp
              .delete(uri, headers: headers)
              .timeout(batas);
        default:
          throw ApiException(0, 'Metode HTTP tidak dikenal: $method');
      }

      final dynamic data =
          response.body.isEmpty ? null : jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return data;
      }

      final pesan = _pesanError(data, response.statusCode);
      final error = ApiException(
        response.statusCode,
        pesan,
        kode: _kodeError(data),
      );
      // Hanya permintaan berlogin (token ada) yang memicu pembersihan sesi;
      // 401 pada endpoint login (auth: false) tetap jadi error biasa.
      if (response.statusCode == 401 && auth && _token != null) {
        await _akhiriSesiKarena401(pesan);
      }
      throw error;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        0,
        'Server ($baseUrl) tidak merespons dalam ${batas.inSeconds} detik.'
        '${_petunjukKoneksi()}',
      );
    } on SocketException {
      throw ApiException(
        0,
        'Tidak bisa terhubung ke server ($baseUrl).'
        '${_petunjukKoneksi()}',
      );
    } on http.ClientException catch (error) {
      throw ApiException(
        0,
        'Koneksi ke server ($baseUrl) gagal: ${error.message}'
        '${_petunjukKoneksi()}',
      );
    } on FormatException {
      throw ApiException(0, 'Balasan server tidak valid.');
    }
  }

  /// Tambahan petunjuk saat koneksi gagal, terutama membedakan emulator dan HP fisik.
  static String _petunjukKoneksi() {
    if (baseUrl.contains('10.0.2.2')) {
      return '\n10.0.2.2 hanya berlaku di emulator Android. Untuk HP fisik, '
          'jalankan "adb reverse tcp:3001 tcp:3001" lalu build dengan '
          '--dart-define=API_BASE_URL=http://localhost:3001.';
    }
    return '\nPastikan backend berjalan dan perangkat bisa menjangkau $baseUrl.';
  }

  static dynamic _dataJson(String body) {
    if (body.isEmpty) return null;
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  static String? _kodeError(dynamic data) {
    if (data is Map) {
      final kode = data['kode'];
      if (kode is String && kode.isNotEmpty) return kode;
    }
    return null;
  }

  static Future<void> _akhiriSesiKarena401(String pesan) async {
    if (_sedangAkhiriSesi) return;
    _sedangAkhiriSesi = true;
    final peran = role;
    try {
      await clearSession();
      if (peran == 'SISWA' || peran == 'GURU') {
        try {
          await googleAuth.keluar();
        } catch (_) {
          // Pembersihan akun Google bersifat upaya terbaik.
        }
      }
      final penangan = penanganSesiBerakhir;
      if (penangan != null) {
        try {
          await penangan(peran, pesan);
        } catch (_) {
          // Jangan menutupi ApiException 401 asli karena gagal navigasi.
        }
      }
    } finally {
      _sedangAkhiriSesi = false;
    }
  }

  static String _pesanError(dynamic data, int statusCode) {
    if (data is Map) {
      final message = data['message'];
      if (message is List) {
        return message.map((item) => item.toString()).join('\n');
      }
      if (message is String && message.isNotEmpty) return message;
      if (data['error'] is String) return data['error'] as String;
    }
    if (statusCode == 401) return 'Sesi habis, silakan masuk lagi.';
    if (statusCode == 403) return 'Kamu tidak punya akses ke sini.';
    if (statusCode == 429) {
      return 'Terlalu banyak permintaan. Coba lagi beberapa saat lagi.';
    }
    return 'Terjadi kesalahan (HTTP $statusCode).';
  }
}
