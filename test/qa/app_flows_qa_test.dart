import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yukdiet/app.dart';
import 'package:yukdiet/core/network/api_client.dart';
import 'package:yukdiet/core/services/auth_storage_service.dart';
import 'package:yukdiet/core/services/fcm_service.dart';
import 'package:yukdiet/core/services/notification_service.dart';
import 'package:yukdiet/core/utils/formatters.dart';
import 'package:yukdiet/features/auth/data/auth_repository.dart';
import 'package:yukdiet/features/notifications/presentation/notification_inbox_controller.dart';
import 'package:yukdiet/features/settings/domain/notification_preferences.dart';

class _NoopGoogleSignIn implements GoogleSignIn {
  @override
  Future<GoogleSignInAccount?> signOut() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _NoopNotificationService extends NotificationService {
  @override
  Future<void> initialize({String timezoneName = 'Asia/Jakarta'}) async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> syncSchedule(
    NotificationPreferences prefs, {
    int remainingWaterMl = 750,
  }) async {}

  @override
  Future<void> resetReEngagement() async {}

  @override
  Future<void> showQuotaAlert(String message) async {}

  @override
  Future<void> showFcmForeground({
    required String title,
    required String body,
    String route = '/home',
  }) async {}

  @override
  Future<void> showTestNotification() async {}

  @override
  Future<void> cancelAll() async {}

  @override
  Future<void> cancelCategoryIds() async {}
}

class _NoopFcmService extends FcmService {
  _NoopFcmService(ApiClient apiClient, NotificationService notifications)
    : super(apiClient: apiClient, notifications: notifications);

  @override
  Future<void> initializeSafely() async {}

  @override
  Future<void> syncDeviceToken() async {}

  @override
  Future<void> clearDeviceToken() async {}
}

class _FakeBackend {
  bool return401OnMe = false;
  bool hasProfile = true;
  Completer<void>? deleteFoodCompleter;
  final List<Map<String, dynamic>> foodLogs = [
    {
      'id': 'food-1',
      'mealType': 'BREAKFAST',
      'rawInputText': 'Nasi uduk 1 porsi',
      'totalCalories': 320,
      'totalCarbsG': 42.0,
      'totalProteinG': 9.0,
      'totalFatG': 12.0,
      'aiAdvice': 'Porsi pagi cukup seimbang.',
      'itemsJson': [
        {
          'name': 'Nasi Uduk',
          'portionDesc': '1 porsi',
          'cookingMethod': 'Kukus',
          'calories': 320,
          'carbsG': 42.0,
          'proteinG': 9.0,
          'fatG': 12.0,
        },
      ],
      'loggedAt': '2026-12-01T01:00:00Z',
    },
  ];
  final List<Map<String, dynamic>> waterLogs = [
    {'id': 'w-1', 'amountMl': 250, 'loggedAt': '2026-12-01T02:00:00Z'},
  ];
  final List<Map<String, dynamic>> weightLogs = [
    {
      'id': 'wt-1',
      'weightKg': 68.0,
      'note': 'Awal',
      'loggedAt': '2026-12-01T01:00:00Z',
    },
  ];
  final List<Map<String, dynamic>> workoutLogs = [];

  Map<String, dynamic> dashboardPayload() {
    final todayIso = AppFormatters.isoDate(DateTime.now());
    final sumCal = foodLogs.fold<int>(
      0,
      (s, e) => s + (e['totalCalories'] as int),
    );
    final sumCarbs = foodLogs.fold<double>(
      0,
      (s, e) => s + (e['totalCarbsG'] as num).toDouble(),
    );
    final sumProt = foodLogs.fold<double>(
      0,
      (s, e) => s + (e['totalProteinG'] as num).toDouble(),
    );
    final sumFat = foodLogs.fold<double>(
      0,
      (s, e) => s + (e['totalFatG'] as num).toDouble(),
    );
    final sumWater = waterLogs.fold<int>(
      0,
      (s, e) => s + (e['amountMl'] as int),
    );

    return {
      'profile': {
        'userId': 'u1',
        'fullName': 'Rikzan',
        'gender': 'MALE',
        'birthDate': '1998-05-14',
        'heightCm': 170.0,
        'currentWeightKg': 68.0,
        'targetWeightKg': 62.0,
        'lastCalibratedKg': 68.0,
        'activityLevel': 'MODERATE',
        'timezone': 'Asia/Jakarta',
      },
      'target': {
        'id': 't1',
        'bmr': 1600,
        'tdee': 2480,
        'targetCalories': 1980,
        'targetCarbsG': 198,
        'targetProteinG': 149,
        'targetFatG': 66,
        'targetWaterMl': 2380,
      },
      'date': todayIso,
      'consumedCalories': sumCal,
      'consumedCarbsG': sumCarbs,
      'consumedProteinG': sumProt,
      'consumedFatG': sumFat,
      'waterMl': sumWater,
      'streakDays': 3,
      'quotaWarning': false,
      'loggedDatesWeek': [todayIso],
      'foodLogs': foodLogs,
      'workoutLogsWeek': workoutLogs,
      'remainingAiQuota': 19,
    };
  }

  MockClient buildClient() {
    return MockClient((request) async {
      final path = request.url.path;
      final method = request.method;

      if (path == '/api/v1/auth/me') {
        if (return401OnMe) {
          return http.Response(
            jsonEncode({'code': 'UNAUTHORIZED', 'message': 'Expired'}),
            401,
          );
        }
        return http.Response(
          jsonEncode({
            'id': 'u1',
            'email': 'rikzan@example.com',
            'displayName': 'Rikzan',
            'hasProfile': hasProfile,
            'fullName': 'Rikzan',
          }),
          200,
        );
      }
      if (path == '/api/v1/auth/logout') {
        return http.Response('', 204);
      }
      if (path == '/api/v1/dashboard') {
        return http.Response(jsonEncode(dashboardPayload()), 200);
      }
      if (path == '/api/v1/food/frequent') {
        return http.Response(
          jsonEncode(['Nasi putih 1 centong, tempe goreng']),
          200,
        );
      }
      if (path == '/api/v1/food/analyze' && method == 'POST') {
        return http.Response(
          jsonEncode({
            'items': [
              {
                'name': 'Nasi Goreng',
                'portionDesc': '1 piring (~200g)',
                'cookingMethod': 'Goreng',
                'calories': 340,
                'carbsG': 50.0,
                'proteinG': 7.0,
                'fatG': 13.0,
              },
              {
                'name': 'Kopi Susu',
                'portionDesc': '1 gelas (200ml)',
                'cookingMethod': 'Minuman',
                'calories': 120,
                'carbsG': 18.0,
                'proteinG': 2.0,
                'fatG': 5.0,
              },
            ],
            'summary': {
              'totalCalories': 460,
              'totalCarbsG': 68.0,
              'totalProteinG': 9.0,
              'totalFatG': 18.0,
            },
            'adjustmentAdvice': 'Masih aman untuk kuota hari ini.',
            'quotaWarning': false,
            'remainingAiQuota': 18,
            'fromCache': false,
          }),
          200,
        );
      }
      if (path == '/api/v1/food/logs' && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final entry = {
          'id': 'food-${foodLogs.length + 2}',
          'mealType': body['mealType'],
          'rawInputText': body['rawInputText'],
          'totalCalories': body['totalCalories'],
          'totalCarbsG': body['totalCarbsG'],
          'totalProteinG': body['totalProteinG'],
          'totalFatG': body['totalFatG'],
          'aiAdvice': body['aiAdvice'],
          'itemsJson': body['itemsJson'],
          'loggedAt': DateTime.now().toUtc().toIso8601String(),
        };
        foodLogs.insert(0, entry);
        return http.Response(jsonEncode(entry), 200);
      }
      if (path.startsWith('/api/v1/food/logs/') && method == 'DELETE') {
        if (deleteFoodCompleter != null) {
          await deleteFoodCompleter!.future;
        }
        final id = path.split('/').last;
        foodLogs.removeWhere((e) => e['id'] == id);
        return http.Response('', 204);
      }
      if (path == '/api/v1/water' && method == 'GET') {
        return http.Response(jsonEncode(waterLogs), 200);
      }
      if (path == '/api/v1/water' && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final entry = {
          'id': 'w-${waterLogs.length + 2}',
          'amountMl': body['amountMl'],
          'loggedAt': DateTime.now().toUtc().toIso8601String(),
        };
        waterLogs.insert(0, entry);
        return http.Response(jsonEncode(entry), 200);
      }
      if (path.startsWith('/api/v1/water/') && method == 'DELETE') {
        final id = path.split('/').last;
        waterLogs.removeWhere((e) => e['id'] == id);
        return http.Response('', 204);
      }
      if (path == '/api/v1/weight' && method == 'GET') {
        return http.Response(jsonEncode(weightLogs), 200);
      }
      if (path == '/api/v1/weight' && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final log = {
          'id': 'wt-${weightLogs.length + 2}',
          'weightKg': body['weightKg'],
          'note': body['note'],
          'loggedAt': DateTime.now().toUtc().toIso8601String(),
        };
        weightLogs.insert(0, log);
        return http.Response(
          jsonEncode({
            'log': log,
            'shouldRecalibrate': true,
            'deltaFromCalibrationKg': -2.5,
            'proposedTarget': {
              'id': 't2',
              'bmr': 1560,
              'tdee': 2418,
              'targetCalories': 1918,
              'targetCarbsG': 192,
              'targetProteinG': 144,
              'targetFatG': 64,
              'targetWaterMl': 2275,
            },
          }),
          200,
        );
      }
      if (path == '/api/v1/weight/recalibrate' && method == 'POST') {
        return http.Response(
          jsonEncode({
            'id': 't2',
            'bmr': 1560,
            'tdee': 2418,
            'targetCalories': 1918,
            'targetCarbsG': 192,
            'targetProteinG': 144,
            'targetFatG': 64,
            'targetWaterMl': 2275,
          }),
          200,
        );
      }
      if (path == '/api/v1/workouts' && method == 'GET') {
        return http.Response(jsonEncode(workoutLogs), 200);
      }
      if (path == '/api/v1/workouts' && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final entry = {
          'id': 'wk-${workoutLogs.length + 1}',
          'workoutKey': body['workoutKey'],
          'workoutTitle': body['workoutTitle'],
          'category': body['category'],
          'durationMinutes': body['durationMinutes'],
          'estimatedCaloriesBurned': body['estimatedCaloriesBurned'],
          'completedAt': DateTime.now().toUtc().toIso8601String(),
        };
        workoutLogs.insert(0, entry);
        return http.Response(jsonEncode(entry), 200);
      }
      if (path.startsWith('/api/v1/workouts/') && method == 'DELETE') {
        final id = path.split('/').last;
        workoutLogs.removeWhere((e) => e['id'] == id);
        return http.Response('', 204);
      }
      if (path == '/api/v1/notifications/preferences') {
        return http.Response(
          jsonEncode({
            'mealReminderOn': true,
            'breakfastTime': '07:00',
            'lunchTime': '12:30',
            'dinnerTime': '18:30',
            'waterReminderOn': true,
            'waterIntervalHours': 2,
            'weighInReminderOn': true,
            'weighInDayOfWeek': 1,
            'workoutReminderOn': true,
            'quotaAlertOn': true,
            'reEngagementOn': true,
            'quietHoursStart': '22:00',
            'quietHoursEnd': '06:00',
          }),
          200,
        );
      }
      if (path == '/api/v1/onboarding' && method == 'PUT') {
        hasProfile = true;
        return http.Response(
          jsonEncode({
            'profile': {
              'userId': 'u1',
              'fullName': 'Rikzan',
              'gender': 'MALE',
              'birthDate': '1998-05-14',
              'heightCm': 170.0,
              'currentWeightKg': 68.0,
              'targetWeightKg': 62.0,
              'lastCalibratedKg': 68.0,
              'activityLevel': 'MODERATE',
              'timezone': 'Asia/Jakarta',
            },
            'target': {
              'id': 't1',
              'bmr': 1600,
              'tdee': 2480,
              'targetCalories': 1980,
              'targetCarbsG': 198,
              'targetProteinG': 149,
              'targetFatG': 66,
              'targetWaterMl': 2380,
            },
            'hitSafeMinimum': false,
          }),
          200,
        );
      }
      return http.Response('{}', 200);
    });
  }
}

Future<void> _pumpApp(
  WidgetTester tester,
  _FakeBackend backend, {
  bool signedIn = true,
  bool hasProfile = true,
}) async {
  backend.hasProfile = hasProfile;
  SharedPreferences.setMockInitialValues({
    if (signedIn) ...{
      'yukdiet_access_token': 'test-jwt',
      'yukdiet_auth_user': jsonEncode({
        'id': 'u1',
        'email': 'rikzan@example.com',
        'displayName': 'Rikzan',
        'hasProfile': hasProfile,
        'fullName': 'Rikzan',
      }),
    },
  });
  final prefs = await SharedPreferences.getInstance();
  final storage = AuthStorageService(prefs);
  final notif = _NoopNotificationService();

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authStorageServiceProvider.overrideWithValue(storage),
        httpClientProvider.overrideWithValue(backend.buildClient()),
        googleSignInProvider.overrideWithValue(_NoopGoogleSignIn()),
        notificationServiceProvider.overrideWithValue(notif),
        fcmServiceProvider.overrideWith(
          (ref) => _NoopFcmService(ref.watch(apiClientProvider), notif),
        ),
      ],
      child: const YukDietApp(),
    ),
  );
  // Splash holds min 900ms before navigating.
  await tester.pump(const Duration(milliseconds: 950));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets(
    'QA food flow: focus input -> switch manual/AI -> analyze -> preview -> dismiss/undo -> save -> home',
    (tester) async {
      final backend = _FakeBackend();
      await _pumpApp(tester, backend);

      expect(find.text('Rikzan'), findsOneWidget);

      // Navigate via FAB to /log-food.
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Catat Makanan'), findsOneWidget);

      // Focus AI TextField and enter text.
      final aiField = find.byType(TextField).first;
      await tester.tap(aiField);
      await tester.enterText(aiField, 'Nasi goreng, kopi susu');
      await tester.pump();

      // Switch to Input Manual while AI TextField has focus, then switch back.
      await tester.tap(find.text('Input Manual'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Analisis AI'));
      await tester.pumpAndSettle();

      // Submit AI.
      await tester.enterText(
        find.byType(TextField).first,
        'Nasi goreng, kopi susu',
      );
      await tester.tap(find.text('Analisis dengan AI'));
      await tester.pumpAndSettle();
      expect(find.text('Preview Hasil AI'), findsOneWidget);

      // Dismiss first card, tap Urungkan, scale portion, save to home.
      await tester.drag(find.text('Nasi Goreng'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Urungkan'), findsOneWidget);
      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();
      expect(find.text('Nasi Goreng'), findsOneWidget);

      await tester.tap(find.text('2x').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan ke Catatan'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Catatan Makan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Catatan Makan'), findsOneWidget);
    },
  );

  testWidgets(
    'QA water dialog: validation error + submit valid amount without disposed controller crash',
    (tester) async {
      final backend = _FakeBackend();
      await _pumpApp(tester, backend);

      await tester.tap(find.text('Air'));
      await tester.pumpAndSettle();
      expect(find.text('Hidrasi Harian'), findsOneWidget);

      await tester.tap(find.text('Lainnya'));
      await tester.pumpAndSettle();

      // Submit invalid input inside dialog.
      await tester.enterText(find.byType(TextField), '10');
      await tester.tap(find.text('Tambah'));
      await tester.pump(const Duration(milliseconds: 50));

      // Dialog stays open, now enter valid amount & submit while stepping closing animation frames.
      await tester.enterText(find.byType(TextField), '350');
      await tester.tap(find.text('Tambah'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
      expect(find.textContaining('350 ml'), findsWidgets);
    },
  );

  testWidgets(
    'QA weight modal bottom sheet: edit fields + save + recalibrate without disposed controller crash',
    (tester) async {
      final backend = _FakeBackend();
      await _pumpApp(tester, backend);

      await tester.tap(find.text('Progres'));
      await tester.pumpAndSettle();
      expect(find.text('Progres Berat'), findsOneWidget);

      await tester.tap(find.text('Catat'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '65.5');
      await tester.enterText(fields.at(1), 'Pagi hari');
      await tester.tap(find.text('Simpan Berat'));

      // Step through closing animation ticks immediately after pop.
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();

      // Recalibration bottom sheet should appear cleanly.
      expect(find.text('Perbarui Target Kalori?'), findsOneWidget);
      await tester.tap(find.text('Perbarui Target'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'QA dashboard: horizontal swipe does NOT delete MealCard; explicit delete with confirmation works while DELETE is pending',
    (tester) async {
      final backend = _FakeBackend();
      backend.deleteFoodCompleter = Completer<void>();
      await _pumpApp(tester, backend);

      await tester.scrollUntilVisible(
        find.text('Nasi uduk 1 porsi'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      // Accidental horizontal swipe on Dashboard must keep the card intact.
      await tester.drag(find.text('Nasi uduk 1 porsi'), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text('Nasi uduk 1 porsi'), findsOneWidget);

      // Explicit delete button -> cancel keeps item; confirm deletes even with in-flight DELETE.
      await tester.tap(find.byTooltip('Hapus catatan makan').first);
      await tester.pumpAndSettle();
      expect(find.text('Hapus catatan makan?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Nasi uduk 1 porsi'), findsOneWidget);

      await tester.tap(find.byTooltip('Hapus catatan makan').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      backend.deleteFoodCompleter!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Nasi uduk 1 porsi'), findsNothing);
    },
  );

  testWidgets(
    'QA onboarding & 401 redirect while LogFoodScreen has focused TextField',
    (tester) async {
      final backend = _FakeBackend();
      await _pumpApp(tester, backend, hasProfile: false);

      expect(find.text('Ceritakan tentangmu'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Rikzan QA');
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(find.text('Ukuran tubuh & targetmu'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(find.text('Seberapa aktif harimu?'), findsOneWidget);
      await tester.tap(find.text('Hitung Targetku'));
      await tester.pumpAndSettle();

      expect(find.text('Target harianmu siap'), findsOneWidget);
      await tester.tap(find.text('Atur Pengingat'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Nanti Saja'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Catatan Makan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Catatan Makan'), findsOneWidget);

      // Push /log-food, focus TextField, trigger 401 redirect while TextField focused.
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField).first);
      await tester.pump();

      backend.return401OnMe = true;
      final container = ProviderScope.containerOf(
        tester.element(find.byType(YukDietApp)),
      );
      container.read(unauthorizedSignalProvider.notifier).state++;
      await tester.pumpAndSettle();
      expect(find.text('Masuk ke yukDiet'), findsOneWidget);
    },
  );

  testWidgets(
    'QA mobile 360x800: manual food log + quick chip + preview back keeps input',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final backend = _FakeBackend();
      await _pumpApp(tester, backend);

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();

      // Tap quick suggestion chip & navigate to preview and back.
      await tester.tap(find.text('Nasi putih 1 centong, tempe goreng'));
      await tester.pump();
      await tester.tap(find.text('Analisis dengan AI'));
      await tester.pumpAndSettle();
      expect(find.text('Preview Hasil AI'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Catat Makanan'), findsOneWidget);
      expect(
        find.widgetWithText(TextField, 'Nasi putih 1 centong, tempe goreng'),
        findsOneWidget,
      );

      // Switch to Input Manual, test invalid cal validation, then save valid manual entry.
      await tester.tap(find.text('Input Manual'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Telur Rebus');
      await tester.enterText(find.byType(TextField).at(1), '0');
      await tester.tap(find.text('Simpan Manual'));
      await tester.pump();
      expect(find.textContaining('antara 1 sampai 5000'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(1), '140');
      await tester.tap(find.text('Simpan Manual'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Telur Rebus'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Telur Rebus'), findsWidgets);
    },
  );

  testWidgets(
    'QA mobile 360x800: workouts complete/delete + settings + notification prefs + logout',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final backend = _FakeBackend();
      await _pumpApp(tester, backend);

      // Open Workouts tab.
      await tester.tap(find.text('Olahraga'));
      await tester.pumpAndSettle();
      expect(find.text('Rekomendasi Olahraga'), findsOneWidget);
      await tester.tap(find.text('Selesai').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byTooltip('Hapus riwayat latihan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Hapus riwayat latihan').first);
      await tester.pumpAndSettle();
      expect(find.text('Riwayat latihan dihapus.'), findsOneWidget);

      // Go back Home -> Bell opens Notification Inbox (/notifications) -> gear opens Notification Prefs -> back -> Settings -> Logout.
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Notifikasi'));
      await tester.pumpAndSettle();
      expect(find.text('Notifikasi'), findsOneWidget);
      expect(find.text('Pengingat Aktif'), findsOneWidget);

      await tester.tap(find.byTooltip('Pengaturan notifikasi'));
      await tester.pumpAndSettle();
      expect(find.text('Pengaturan Notifikasi'), findsOneWidget);
      await tester.tap(find.text('Jadwal Makan'));
      await tester.pumpAndSettle();
      expect(find.text('Pengaturan notifikasi disimpan.'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Pengaturan akun'));
      await tester.pumpAndSettle();
      expect(find.text('Pengaturan'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Keluar dari Google'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -100));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar dari Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      expect(find.text('Masuk ke yukDiet'), findsOneWidget);
    },
  );

  testWidgets(
    'QA mobile 360x800: Target Harian Aktif values align single-line flush right & Water ml buttons stay single-line',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final backend = _FakeBackend();
      await _pumpApp(tester, backend);

      // 1) Check Target Harian Aktif alignment in SettingsScreen.
      await tester.tap(find.byTooltip('Pengaturan akun'));
      await tester.pumpAndSettle();

      final kcalRect = tester.getRect(find.text('1.980 kkal'));
      final bmrRect = tester.getRect(find.text('1.600 kkal / 2.480 kkal'));
      final waterTargetRect = tester.getRect(find.text('2.380 ml'));
      // Must not wrap onto 2 lines and right edges must align flush.
      expect(bmrRect.height, lessThanOrEqualTo(28));
      expect((kcalRect.right - bmrRect.right).abs(), lessThanOrEqualTo(2.0));
      expect(
        (kcalRect.right - waterTargetRect.right).abs(),
        lessThanOrEqualTo(2.0),
      );

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      // 2) Check WaterScreen aligned ml capacity & non-wrapping buttons.
      await tester.tap(find.text('Air'));
      await tester.pumpAndSettle();

      final intakeRect = tester.getRect(find.text('250 ml').first);
      final targetCapRect = tester.getRect(find.text(' / 2.380 ml'));
      expect(
        (intakeRect.bottom - targetCapRect.bottom).abs(),
        lessThanOrEqualTo(6.0),
      );

      final btn250Rect = tester.getRect(find.text('+250 ml'));
      final btn500Rect = tester.getRect(find.text('+500 ml'));
      final btnOtherRect = tester.getRect(find.text('Lainnya'));
      expect(btn250Rect.height, lessThanOrEqualTo(24));
      expect(btn500Rect.height, lessThanOrEqualTo(24));
      expect((btn250Rect.center.dy - btn500Rect.center.dy).abs(), lessThan(4));
      expect(
        (btn250Rect.center.dy - btnOtherRect.center.dy).abs(),
        lessThan(4),
      );
    },
  );

  testWidgets(
    'QA in-app foreground notification banner shows in main UI and records to Notifikasi inbox',
    (tester) async {
      final backend = _FakeBackend();
      await _pumpApp(tester, backend);

      // Simulate receiving a push/alert while user is on the main app UI.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(YukDietApp)),
      );
      await container
          .read(notificationInboxControllerProvider.notifier)
          .pushIncoming(
            title: 'Waktunya minum air!',
            body: 'Yuk minum 250 ml agar hidrasimu terjaga.',
            route: '/water',
            source: 'Lokal',
          );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Floating banner appears directly inside the main UI.
      expect(find.text('Waktunya minum air!'), findsOneWidget);
      expect(
        find.text('Yuk minum 250 ml agar hidrasimu terjaga.'),
        findsOneWidget,
      );

      // Dismiss banner cleanly and verify Bell opens Inbox showing the item.
      await tester.tap(find.bySemanticsLabel('Tutup notifikasi'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Notifikasi'));
      await tester.pumpAndSettle();
      expect(find.text('Waktunya minum air!'), findsOneWidget);

      await tester.tap(find.text('Waktunya minum air!'));
      await tester.pumpAndSettle();
      expect(find.text('Hidrasi Harian'), findsOneWidget);
    },
  );

  testWidgets(
    'QA narrow phone 320x640 with 1.3x text scale: Login & NotificationPermission & Dashboard do not overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      final backend = _FakeBackend();
      await _pumpApp(tester, backend, signedIn: false);
      expect(find.text('Masuk ke yukDiet'), findsOneWidget);

      final backendSigned = _FakeBackend();
      await _pumpApp(tester, backendSigned, signedIn: true, hasProfile: true);
      expect(find.text('Rikzan'), findsOneWidget);

      await tester.tap(find.byTooltip('Notifikasi'));
      await tester.pumpAndSettle();
      expect(find.text('Notifikasi'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Pengaturan akun'));
      await tester.pumpAndSettle();
      expect(find.text('Target Harian Aktif'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Air'));
      await tester.pumpAndSettle();
      expect(find.text('Hidrasi Harian'), findsOneWidget);
    },
  );
}
