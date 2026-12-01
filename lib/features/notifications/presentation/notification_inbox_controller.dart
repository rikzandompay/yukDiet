import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/auth_storage_service.dart';
import '../domain/notification_inbox.dart';

class NotificationInboxState {
  const NotificationInboxState({this.items = const [], this.activeBanner});

  final List<NotificationInboxItem> items;
  final NotificationInboxItem? activeBanner;

  int get unreadCount => items.where((item) => !item.isRead).length;

  NotificationInboxState copyWith({
    List<NotificationInboxItem>? items,
    NotificationInboxItem? activeBanner,
    bool clearBanner = false,
  }) {
    return NotificationInboxState(
      items: items ?? this.items,
      activeBanner: clearBanner ? null : (activeBanner ?? this.activeBanner),
    );
  }
}

final notificationInboxControllerProvider =
    NotifierProvider<NotificationInboxController, NotificationInboxState>(
      NotificationInboxController.new,
    );

class NotificationInboxController extends Notifier<NotificationInboxState> {
  static const _storageKey = 'yukdiet_notification_inbox_v1';
  static const _maxItems = 30;
  Timer? _bannerTimer;
  int _seq = 0;

  @override
  NotificationInboxState build() {
    ref.onDispose(() => _bannerTimer?.cancel());
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      return const NotificationInboxState();
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final items = list
          .whereType<Map<String, dynamic>>()
          .map(NotificationInboxItem.fromJson)
          .where((e) => e.id.isNotEmpty)
          .toList();
      return NotificationInboxState(items: items);
    } catch (_) {
      return const NotificationInboxState();
    }
  }

  Future<void> pushIncoming({
    required String title,
    required String body,
    String route = '/home',
    String source = 'Lokal',
    bool showBanner = true,
    bool isRead = false,
  }) async {
    _seq += 1;
    final now = DateTime.now();
    final item = NotificationInboxItem(
      id: 'notif-${now.millisecondsSinceEpoch}-$_seq',
      title: title,
      body: body,
      route: route.isEmpty ? '/home' : route,
      source: source,
      createdAt: now,
      isRead: isRead,
    );

    final nextItems = [item, ...state.items].take(_maxItems).toList();
    state = state.copyWith(
      items: nextItems,
      activeBanner: showBanner ? item : state.activeBanner,
    );

    if (showBanner) {
      _bannerTimer?.cancel();
      _bannerTimer = Timer(const Duration(seconds: 7), dismissBanner);
    }
    await _persist(nextItems);
  }

  void dismissBanner() {
    _bannerTimer?.cancel();
    state = state.copyWith(clearBanner: true);
  }

  Future<void> markRead(String id) async {
    final nextItems = [
      for (final item in state.items)
        item.id == id ? item.copyWith(isRead: true) : item,
    ];
    state = state.copyWith(
      items: nextItems,
      clearBanner: state.activeBanner?.id == id,
    );
    await _persist(nextItems);
  }

  Future<void> markAllRead() async {
    final nextItems = [
      for (final item in state.items) item.copyWith(isRead: true),
    ];
    state = state.copyWith(items: nextItems, clearBanner: true);
    await _persist(nextItems);
  }

  Future<void> removeItem(String id) async {
    final nextItems = state.items.where((item) => item.id != id).toList();
    state = state.copyWith(
      items: nextItems,
      clearBanner: state.activeBanner?.id == id,
    );
    await _persist(nextItems);
  }

  Future<void> clearAll() async {
    state = const NotificationInboxState();
    await ref.read(sharedPreferencesProvider).remove(_storageKey);
  }

  Future<void> _persist(List<NotificationInboxItem> items) async {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await ref.read(sharedPreferencesProvider).setString(_storageKey, encoded);
  }
}
