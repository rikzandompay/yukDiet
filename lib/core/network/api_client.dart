import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../errors/app_exceptions.dart';
import '../services/auth_storage_service.dart';

class ApiConfig {
  const ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://yukdiet-api-production.up.railway.app',
  );

  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '366787672271-pog7l2600s69t0li8ovn94vi2fp2cvk4.apps.googleusercontent.com',
  );
}

final httpClientProvider = Provider<http.Client>((ref) => http.Client());

final unauthorizedSignalProvider = StateProvider<int>((ref) => 0);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    baseUrl: ApiConfig.baseUrl,
    client: ref.watch(httpClientProvider),
    storage: ref.watch(authStorageServiceProvider),
    onUnauthorized: () {
      ref.read(unauthorizedSignalProvider.notifier).state++;
    },
  );
});

class ApiClient {
  ApiClient({
    required String baseUrl,
    required this._client,
    required this._storage,
    this.onUnauthorized,
  }) : _baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl;

  final String _baseUrl;
  final http.Client _client;
  final AuthStorageService _storage;
  final void Function()? onUnauthorized;

  Future<dynamic> get(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) {
    return _send(
      'GET',
      path,
      queryParameters: queryParameters,
      authenticated: authenticated,
    );
  }

  Future<dynamic> post(String path, {Object? body, bool authenticated = true}) {
    return _send('POST', path, body: body, authenticated: authenticated);
  }

  Future<dynamic> put(String path, {Object? body, bool authenticated = true}) {
    return _send('PUT', path, body: body, authenticated: authenticated);
  }

  Future<void> delete(String path, {bool authenticated = true}) async {
    await _send('DELETE', path, authenticated: authenticated);
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? queryParameters,
    Object? body,
    required bool authenticated,
  }) async {
    final uri = Uri.parse('$_baseUrl$path')
        .replace(queryParameters: queryParameters);

    final headers = <String, String>{'Content-Type': 'application/json'};

    if (authenticated) {
      final token = _storage.getToken();
      if (token == null || token.isEmpty) {
        throw const AuthException();
      }
      headers['Authorization'] = 'Bearer $token';
    }

    late final http.Response response;
    try {
      final encoded = body != null ? jsonEncode(body) : null;
      switch (method) {
        case 'GET':
          response = await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 12));
        case 'POST':
          response = await _client
              .post(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 30));
        case 'PUT':
          response = await _client
              .put(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 12));
        case 'DELETE':
          response = await _client
              .delete(uri, headers: headers)
              .timeout(const Duration(seconds: 12));
        default:
          throw const ServerException();
      }
    } on SocketException {
      throw const NetworkException();
    } on TimeoutException {
      throw const NetworkException('Koneksi ke server habis waktu. Coba lagi.');
    } on http.ClientException {
      throw const NetworkException();
    }

    if (response.statusCode == 204 || response.bodyBytes.isEmpty) {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return null;
      }
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      decoded = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final errorMap = decoded is Map<String, dynamic> ? decoded : null;
    final code = errorMap?['code'] as String?;
    final msg = errorMap?['message'] as String?;

    if (response.statusCode == 401 || code == 'UNAUTHORIZED') {
      await _storage.clearSession();
      onUnauthorized?.call();
      throw AuthException(msg ?? 'Sesi masuk berakhir. Silakan masuk ulang.');
    }
    if (response.statusCode == 429 || code == 'RATE_LIMIT') {
      throw AiRateLimitException(
        msg ?? 'Batas analisis AI hari ini sudah habis. Kamu masih bisa mencatat lewat Input Manual.',
      );
    }
    if (code == 'AI_INVALID_RESPONSE') {
      throw AiInvalidResponseException(
        msg ?? 'Gagal menganalisis. Coba lagi atau gunakan Input Manual.',
      );
    }
    if (response.statusCode == 400 || code == 'VALIDATION_ERROR') {
      throw ValidationException(msg ?? 'Periksa kembali data yang dimasukkan.');
    }
    if (response.statusCode >= 500) {
      throw ServerException(msg ?? 'Layanan sedang sibuk. Coba sesaat lagi.');
    }
    throw ServerException(msg ?? 'Terjadi kesalahan.');
  }
}
