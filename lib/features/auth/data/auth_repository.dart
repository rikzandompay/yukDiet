import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/errors/app_exceptions.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/auth_storage_service.dart';
import '../../../core/services/fcm_service.dart';
import '../../../core/services/notification_service.dart';
import '../domain/auth_user.dart';

final googleSignInProvider = Provider<GoogleSignIn>((ref) {
  return GoogleSignIn(
    scopes: const ['email', 'profile'],
    serverClientId: ApiConfig.googleServerClientId.isEmpty
        ? null
        : ApiConfig.googleServerClientId,
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    apiClient: ref.watch(apiClientProvider),
    storage: ref.watch(authStorageServiceProvider),
    googleSignIn: ref.watch(googleSignInProvider),
    fcmService: ref.watch(fcmServiceProvider),
    notifications: ref.watch(notificationServiceProvider),
  );
});

class AuthRepository {
  AuthRepository({
    required this._apiClient,
    required this._storage,
    required this._googleSignIn,
    required this._fcmService,
    required this._notifications,
  });

  final ApiClient _apiClient;
  final AuthStorageService _storage;
  final GoogleSignIn _googleSignIn;
  final FcmService _fcmService;
  final NotificationService _notifications;

  Future<AuthUser?> restoreSession() async {
    final token = _storage.getToken();
    if (token == null || token.isEmpty) {
      return null;
    }

    final cachedJson = _storage.getUserJson();
    if (cachedJson != null) {
      unawaited(_syncSessionInBackground());
      return AuthUser.fromJson(cachedJson);
    }

    try {
      final json = await _apiClient.get('/api/v1/auth/me');
      final user = AuthUser.fromJson(json as Map<String, dynamic>);
      await _storage.saveUserJson(user.toJson());
      unawaited(_fcmService.syncDeviceToken());
      return user;
    } on AuthException {
      await _storage.clearSession();
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _syncSessionInBackground() async {
    try {
      final json = await _apiClient.get('/api/v1/auth/me');
      final user = AuthUser.fromJson(json as Map<String, dynamic>);
      await _storage.saveUserJson(user.toJson());
      await _fcmService.syncDeviceToken();
    } catch (_) {}
  }

  Future<AuthUser> signInWithGoogle() async {
    final GoogleSignInAccount? account;
    try {
      account = await _googleSignIn.signIn();
    } catch (_) {
      throw const AuthException(
        'Gagal membuka layanan Google Sign-In. Periksa koneksi atau konfigurasi perangkat.',
      );
    }

    if (account == null) {
      throw const AuthException('Masuk dengan Google dibatalkan.');
    }

    final auth = await account.authentication;
    final idToken = auth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const AuthException(
        'Token Google tidak ditemukan. Pastikan GOOGLE_SERVER_CLIENT_ID sudah terpasang.',
      );
    }

    final response = await _apiClient.post(
      '/api/v1/auth/google',
      body: {'idToken': idToken},
      authenticated: false,
    ) as Map<String, dynamic>;

    final accessToken = response['accessToken'] as String? ?? '';
    final userJson = response['user'] as Map<String, dynamic>? ?? {};
    if (accessToken.isEmpty) {
      throw const AuthException('Sesi server tidak valid. Coba lagi.');
    }

    final user = AuthUser.fromJson(userJson);
    await _storage.saveToken(accessToken);
    await _storage.saveUserJson(user.toJson());
    await _fcmService.syncDeviceToken();
    return user;
  }

  Future<void> markProfileCompleted(String fullName) async {
    final cached = _storage.getUserJson();
    if (cached == null) return;
    final updated = AuthUser.fromJson(cached)
        .copyWith(hasProfile: true, fullName: fullName);
    await _storage.saveUserJson(updated.toJson());
  }

  Future<void> signOut() async {
    try {
      await _apiClient
          .post('/api/v1/auth/logout')
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
    try {
      await _fcmService.clearDeviceToken().timeout(const Duration(seconds: 2));
    } catch (_) {}
    await _notifications.cancelAll();
    try {
      await _googleSignIn.signOut().timeout(const Duration(seconds: 3));
    } catch (_) {}
    await _storage.clearSession();
  }
}
