import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

const _tokenStorageKey = 'ecopoint_access_token';

const _configuredApiBaseUrl = String.fromEnvironment('API_BASE_URL');

String get _defaultApiBaseUrl => kIsWeb
    ? 'http://${Uri.base.host}:3000/api/v1'
    : 'http://10.0.2.2:3000/api/v1';

String get ecopointApiBaseUrl =>
    _configuredApiBaseUrl.isEmpty ? _defaultApiBaseUrl : _configuredApiBaseUrl;

class AuthApiException implements Exception {
  const AuthApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class AuthPartner {
  const AuthPartner({required this.id, required this.name});

  final String id;
  final String name;

  factory AuthPartner.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! String || name is! String) {
      throw const AuthApiException('Data mitra dari server tidak valid.');
    }
    return AuthPartner(id: id, name: name);
  }
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.username,
    required this.email,
    required this.role,
    this.partnerId,
    this.partnerName,
  });

  final String id;
  final String username;
  final String email;
  final String role;
  final String? partnerId;
  final String? partnerName;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final username = json['username'];
    final email = json['email'];
    final role = json['role'];
    if (id is! String ||
        username is! String ||
        email is! String ||
        role is! String ||
        !{'CUSTOMER', 'PARTNER'}.contains(role) ||
        (json['partnerId'] != null && json['partnerId'] is! String) ||
        (json['partnerName'] != null && json['partnerName'] is! String)) {
      throw const AuthApiException('Data akun dari server tidak valid.');
    }

    return AuthUser(
      id: id,
      username: username,
      email: email,
      role: role,
      partnerId: json['partnerId'] as String?,
      partnerName: json['partnerName'] as String?,
    );
  }
}

class AuthSession {
  const AuthSession({required this.user, required this.accessToken});

  final AuthUser user;
  final String accessToken;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final userData = json['user'];
    final accessToken = json['accessToken'];
    if (userData is! Map<String, dynamic> ||
        accessToken is! String ||
        accessToken.isEmpty) {
      throw const AuthApiException(
        'Respons autentikasi dari server tidak valid.',
      );
    }

    return AuthSession(
      user: AuthUser.fromJson(userData),
      accessToken: accessToken,
    );
  }
}

class EcoPointApiClient {
  EcoPointApiClient({String? baseUrl, http.Client? client})
    : _baseUrl = (baseUrl ?? ecopointApiBaseUrl).replaceFirst(
        RegExp(r'/$'),
        '',
      ),
      _client = client ?? http.Client();

  final String _baseUrl;
  final http.Client _client;

  Future<Map<String, dynamic>> get(String path, {String? accessToken}) =>
      _request('GET', path, accessToken: accessToken);

  Future<Map<String, dynamic>> post(
    String path, {
    required Map<String, Object> body,
    String? accessToken,
  }) => _request('POST', path, body: body, accessToken: accessToken);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, Object>? body,
    String? accessToken,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (accessToken != null) {
      headers['Authorization'] = 'Bearer $accessToken';
    }

    try {
      final response = switch (method) {
        'GET' =>
          await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 12)),
        'POST' =>
          await _client
              .post(uri, headers: headers, body: jsonEncode(body))
              .timeout(const Duration(seconds: 12)),
        _ => throw ArgumentError.value(method, 'method', 'Unsupported method'),
      };

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const AuthApiException('Respons dari server tidak valid.');
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final error = decoded['error'];
        final message = error is Map<String, dynamic> ? error['message'] : null;
        throw AuthApiException(
          message is String ? message : 'Server menolak permintaan.',
          statusCode: response.statusCode,
        );
      }
      return decoded;
    } on AuthApiException {
      rethrow;
    } on TimeoutException {
      throw const AuthApiException('Server terlalu lama merespons. Coba lagi.');
    } on SocketException {
      throw const AuthApiException(
        'Tidak dapat terhubung ke server. Pastikan API berjalan dan alamat server benar.',
      );
    } on http.ClientException {
      throw const AuthApiException('Koneksi ke server terputus. Coba lagi.');
    } on FormatException {
      throw const AuthApiException('Respons server bukan JSON yang valid.');
    }
  }
}

abstract interface class AuthService {
  Future<AuthSession?> restoreSession();

  Future<List<AuthPartner>> listPartners();

  Future<AuthSession> login({
    required String username,
    required String password,
  });

  Future<AuthSession> register({
    required String username,
    required String email,
    required String password,
    required String partnerId,
  });

  Future<void> logout();
}

class ApiAuthService implements AuthService {
  ApiAuthService({
    String? baseUrl,
    http.Client? client,
    FlutterSecureStorage? secureStorage,
  }) : _apiClient = EcoPointApiClient(baseUrl: baseUrl, client: client),
       _secureStorage = secureStorage ?? const FlutterSecureStorage();

  final EcoPointApiClient _apiClient;
  final FlutterSecureStorage _secureStorage;

  @override
  Future<AuthSession?> restoreSession() async {
    final token = await _readToken();
    if (token == null || token.isEmpty) return null;

    try {
      final response = await _apiClient.get('/auth/me', accessToken: token);
      final data = _responseData(response);
      final userData = data['user'];
      if (userData is! Map<String, dynamic>) {
        throw const AuthApiException('Data sesi dari server tidak valid.');
      }
      return AuthSession(user: AuthUser.fromJson(userData), accessToken: token);
    } on AuthApiException catch (error) {
      if (error.statusCode != 401) rethrow;
      await logout();
      return null;
    }
  }

  Future<String?> _readToken() async {
    try {
      return await _secureStorage.read(key: _tokenStorageKey);
    } on PlatformException {
      throw const AuthApiException(
        'Sesi tersimpan tidak dapat dibaca dari perangkat.',
      );
    }
  }

  @override
  Future<List<AuthPartner>> listPartners() async {
    final response = await _apiClient.get('/partners');
    final data = response['data'];
    if (data is! List) {
      throw const AuthApiException('Daftar mitra dari server tidak valid.');
    }
    return data
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const AuthApiException('Data mitra dari server tidak valid.');
          }
          return AuthPartner.fromJson(item);
        })
        .toList(growable: false);
  }

  @override
  Future<AuthSession> login({
    required String username,
    required String password,
  }) async {
    final response = await _apiClient.post(
      '/auth/login',
      body: {'username': username, 'password': password},
    );
    final session = AuthSession.fromJson(_responseData(response));
    await _saveToken(session.accessToken);
    return session;
  }

  @override
  Future<AuthSession> register({
    required String username,
    required String email,
    required String password,
    required String partnerId,
  }) async {
    final response = await _apiClient.post(
      '/auth/register',
      body: {
        'username': username,
        'email': email,
        'password': password,
        'partnerId': partnerId,
      },
    );
    final session = AuthSession.fromJson(_responseData(response));
    await _saveToken(session.accessToken);
    return session;
  }

  Future<void> _saveToken(String token) async {
    try {
      await _secureStorage.write(key: _tokenStorageKey, value: token);
    } on PlatformException {
      throw const AuthApiException(
        'Token sesi tidak dapat disimpan di perangkat. Silakan login kembali.',
      );
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _secureStorage.delete(key: _tokenStorageKey);
    } on PlatformException {
      throw const AuthApiException('Sesi tidak dapat dihapus dari perangkat.');
    }
  }

  Map<String, dynamic> _responseData(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const AuthApiException('Respons dari server tidak valid.');
    }
    return data;
  }
}

final AuthService defaultAuthService = ApiAuthService();
