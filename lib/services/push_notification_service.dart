import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'kmi_general',
    'Notifikasi Darussalam',
    description: 'Notifikasi informasi presensi, jadwal, tanqih, dan KMI',
    importance: Importance.high,
  );

  final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  ApiService? _boundApi;
  VoidCallback? onNotificationReceived;
  VoidCallback? onNotificationOpened;

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> init() async {
    if (_initialized || !_isMobilePlatform) return;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings();
      await _localNotif.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: iosInit,
        ),
        onDidReceiveNotificationResponse: (_) {
          onNotificationOpened?.call();
        },
      );

      final androidPlugin = _localNotif.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(_channel);
      await androidPlugin?.requestNotificationsPermission();

      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onMessage.listen((RemoteMessage msg) async {
        final notif = msg.notification;
        if (notif != null) {
          await _localNotif.show(
            id: msg.hashCode,
            title: notif.title ?? 'Darussalam Mobile',
            body: notif.body ?? '',
            notificationDetails: NotificationDetails(
              android: AndroidNotificationDetails(
                _channel.id,
                _channel.name,
                channelDescription: _channel.description,
                importance: Importance.high,
                priority: Priority.high,
                icon: '@mipmap/ic_launcher',
              ),
              iOS: const DarwinNotificationDetails(),
            ),
          );
        }
        await _invalidateJadwalCache();
        onNotificationReceived?.call();
      });

      FirebaseMessaging.onMessageOpenedApp.listen((_) async {
        await _invalidateJadwalCache();
        onNotificationOpened?.call();
      });

      final initialMsg = await FirebaseMessaging.instance.getInitialMessage();
      if (initialMsg != null) {
        await _invalidateJadwalCache();
        onNotificationOpened?.call();
      }

      FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        final api = _boundApi;
        if (api != null && api.isLoggedIn) {
          api.registerFcmToken(
            token,
            defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
          );
        }
      });

      _initialized = true;
    } catch (e) {
      debugPrint('PushNotificationService init skipped: $e');
    }
  }

  Future<void> _invalidateJadwalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('jadwal_cache');
    } catch (_) {}
  }

  Future<void> syncTokenWithServer(ApiService api) async {
    _boundApi = api;
    if (!_initialized || !_isMobilePlatform || !api.isLoggedIn) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await api.registerFcmToken(
          token,
          defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        );
      }
    } catch (e) {
      debugPrint('FCM token sync error: $e');
    }
  }

  Future<String?> getCurrentToken() async {
    if (!_initialized || !_isMobilePlatform) return null;
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }
}
