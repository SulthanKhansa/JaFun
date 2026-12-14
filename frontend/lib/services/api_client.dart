import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

/// Klien HTTP tunggal untuk backend JaFun + penyimpanan sesi JWT.
class ApiClient {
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
      final response = await http.get(uri, headers: headers).timeout(batas);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response.bodyBytes;
      }
      throw ApiException(response.statusCode, 'Gagal mengunduh berkas.');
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

      final streamed = await request.send().timeout(batas);
      final response = await http.Response.fromStream(streamed);
      final dynamic data =
          response.body.isEmpty ? null : jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return data;
      }
      throw ApiException(
        response.statusCode,
        _pesanError(data, response.statusCode),
      );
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
          response = await http.get(uri, headers: headers).timeout(batas);
        case 'POST':
          response = await http
              .post(uri, headers: headers, body: encoded)
              .timeout(batas);
        case 'PATCH':
          response = await http
              .patch(uri, headers: headers, body: encoded)
              .timeout(batas);
        case 'DELETE':
          response = await http.delete(uri, headers: headers).timeout(batas);
        default:
          throw ApiException(0, 'Metode HTTP tidak dikenal: $method');
      }

      final dynamic data =
          response.body.isEmpty ? null : jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return data;
      }

      throw ApiException(
        response.statusCode,
        _pesanError(data, response.statusCode),
      );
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
    return 'Terjadi kesalahan (HTTP $statusCode).';
  }
}
