import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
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

  static Future<dynamic> get(String path) => _request('GET', path);

  static Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) =>
      _request('POST', path, body: body, auth: auth);

  static Future<dynamic> patch(String path, {Map<String, dynamic>? body}) =>
      _request('PATCH', path, body: body);

  static Future<dynamic> delete(String path) =>
      _request('DELETE', path);

  static Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (auth && _token != null) 'Authorization': 'Bearer $_token',
    };

    try {
      late http.Response response;
      final encoded = body == null ? null : jsonEncode(body);
      final timeout = const Duration(seconds: 60);

      switch (method) {
        case 'GET':
          response = await http.get(uri, headers: headers).timeout(timeout);
        case 'POST':
          response = await http
              .post(uri, headers: headers, body: encoded)
              .timeout(timeout);
        case 'PATCH':
          response = await http
              .patch(uri, headers: headers, body: encoded)
              .timeout(timeout);
        case 'DELETE':
          response = await http.delete(uri, headers: headers).timeout(timeout);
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
      throw ApiException(0, 'Server terlalu lama merespons. Coba lagi.');
    } on SocketException {
      throw ApiException(
        0,
        'Tidak bisa terhubung ke server. Pastikan backend berjalan di $baseUrl.',
      );
    } on FormatException {
      throw ApiException(0, 'Balasan server tidak valid.');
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
    return 'Terjadi kesalahan (HTTP $statusCode).';
  }
}
