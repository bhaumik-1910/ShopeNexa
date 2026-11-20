import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants/app_constants.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('🔔 [FCM Background] Message received: ${message.messageId}');
}

class AppNotificationService {
  AppNotificationService._();
  static final AppNotificationService instance = AppNotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  bool _initialized = false;
  static const String _channelId = 'shopnexa_high_importance';
  static const String _channelName = 'ShopNexa Notifications';
  static const String _channelDesc =
      'Real-time order updates, promotions and alerts';

  /// Navigation callback when user taps a notification
  void Function(String? payload)? onNotificationTapped;

  Future<void> initialize({
    void Function(String? payload)? onTapped,
  }) async {
    if (_initialized) return;
    onNotificationTapped = onTapped;

    // 1. Configure Local Notifications
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final payload = response.payload;
        if (payload != null && onNotificationTapped != null) {
          onNotificationTapped!(payload);
        }
      },
    );

    // Create Android High Importance Channel
    const androidChannel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    // 2. Configure Firebase Cloud Messaging
    try {
      final settings = await _fcm.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      debugPrint('🔔 [FCM Permission] Status: ${settings.authorizationStatus}');

      // Get FCM token
      final token = await _fcm.getToken();
      if (token != null) {
        debugPrint('🔔 [FCM Token]: $token');
        await _saveFCMToken(token);
      }

      _fcm.onTokenRefresh.listen(_saveFCMToken);

      // Listen for background handler
      FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler);

      // Foreground message listener: Show real local notification!
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('🔔 [FCM Foreground]: ${message.notification?.title}');
        final notif = message.notification;
        final data = message.data;

        if (notif != null) {
          showLocalNotification(
            title: notif.title ?? 'ShopNexa Update',
            body: notif.body ?? '',
            payload: jsonEncode(data),
          );
        }
      });

      // App opened from notification in background/terminated
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('🔔 [FCM Opened]: ${message.data}');
        if (onNotificationTapped != null) {
          onNotificationTapped!(jsonEncode(message.data));
        }
      });
    } catch (e) {
      debugPrint('⚠️ [FCM Init Skipped/Failed]: $e');
    }

    _initialized = true;
  }

  /// Show dynamic native heads-up notification with sound and vibration
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
    int? id,
  }) async {
    try {
      final notifId = id ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;

      const androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
      );

      await _localNotifications.show(
        notifId,
        title,
        body,
        details,
        payload: payload,
      );
    } catch (e) {
      debugPrint('⚠️ [LocalNotification Error]: $e');
    }
  }

  Future<void> _saveFCMToken(String token) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null && uid.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection(AppConstants.usersCollection)
            .doc(uid)
            .set({'fcmToken': token, 'updatedAt': FieldValue.serverTimestamp()},
                SetOptions(merge: true));
      }
    } catch (_) {}
  }
}
