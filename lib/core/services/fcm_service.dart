import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import 'notification_service.dart';

final fcmServiceProvider = Provider<FcmService>((ref) {
  return FcmService(
    apiClient: ref.watch(apiClientProvider),
    notifications: ref.watch(notificationServiceProvider),
  );
});

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class FcmService {
  FcmService({required this._apiClient, required this._notifications});

  final ApiClient _apiClient;
  final NotificationService _notifications;
  bool _firebaseReady = false;
  bool _listenersAttached = false;
  bool _tokenRefreshAttached = false;

  bool get isReady => _firebaseReady;

  Future<void> initializeSafely() async {
    if (kIsWeb || _firebaseReady) return;
    try {
      await Firebase.initializeApp();
      _firebaseReady = true;
    } catch (e) {
      // Aman di dev bila google-services.json / GoogleService-Info.plist belum dipasang
      debugPrint('Firebase belum dikonfigurasi: $e');
      return;
    }

    if (_listenersAttached) return;
    _listenersAttached = true;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    FirebaseMessaging.onMessage.listen((message) {
      final title =
          message.notification?.title ??
          message.data['title'] as String? ??
          'yukDiet';
      final body =
          message.notification?.body ?? message.data['body'] as String? ?? '';
      final route = message.data['route'] as String? ?? '/home';
      if (body.isNotEmpty || title.isNotEmpty) {
        _notifications.showFcmForeground(
          title: title,
          body: body,
          route: route,
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final title =
          message.notification?.title ??
          message.data['title'] as String? ??
          'yukDiet';
      final body =
          message.notification?.body ?? message.data['body'] as String? ?? '';
      final route = message.data['route'] as String? ?? '/home';
      _notifications.recordRemoteOpened(title: title, body: body, route: route);
      _notifications.handlePayload(jsonEncode(message.data));
    });

    final initialMsg = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMsg != null) {
      final title =
          initialMsg.notification?.title ??
          initialMsg.data['title'] as String? ??
          'yukDiet';
      final body =
          initialMsg.notification?.body ??
          initialMsg.data['body'] as String? ??
          '';
      final route = initialMsg.data['route'] as String? ?? '/home';
      _notifications.recordRemoteOpened(title: title, body: body, route: route);
      _notifications.handlePayload(jsonEncode(initialMsg.data));
    }
  }

  Future<void> syncDeviceToken() async {
    if (!_firebaseReady || kIsWeb) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _sendToken(token);
      }
      if (!_tokenRefreshAttached) {
        _tokenRefreshAttached = true;
        messaging.onTokenRefresh.listen(_sendToken);
      }
    } catch (e) {
      debugPrint('Gagal sinkronisasi token FCM: $e');
    }
  }

  Future<void> clearDeviceToken() async {
    if (!_firebaseReady || kIsWeb) return;
    try {
      await _apiClient.delete('/api/v1/devices/token');
    } catch (_) {}
  }

  Future<void> _sendToken(String token) async {
    try {
      final platform = Platform.isIOS ? 'IOS' : 'ANDROID';
      await _apiClient.put(
        '/api/v1/devices/token',
        body: {'fcmToken': token, 'platform': platform},
      );
    } catch (_) {}
  }
}
