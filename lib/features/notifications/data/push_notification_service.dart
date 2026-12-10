import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import '../data/notification_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {

}

/// Wires up push notifications: permission prompt, token sync to
/// Firestore, showing a banner while the app is in the foreground, and
/// routing to the right post when a notification is tapped.
class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final NotificationService _notifService = NotificationService();

  GlobalKey<NavigatorState>? _navigatorKey;
  bool _initialized = false;

  Future<void> initialize(
      {required GlobalKey<NavigatorState> navigatorKey}) async {
    if (_initialized) return;
    _initialized = true;
    _navigatorKey = navigatorKey;

    await _messaging.requestPermission(alert: true, badge: true, sound: true);
    await _initLocalNotifications();
    await syncTokenForCurrentUser();

    _messaging.onTokenRefresh.listen((token) async {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) await _notifService.saveFcmToken(uid, token);
    });

    // Foreground: FCM does NOT show a system banner by itself, so we do.
    FirebaseMessaging.onMessage.listen(_showLocalNotification);

    // Tapped while app was backgrounded.
    FirebaseMessaging.onMessageOpenedApp.listen(_routeFromMessage);

    // App was cold-started by tapping a notification.
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) _routeFromMessage(initialMessage);
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _local.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (response) {
        final postId = response.payload;
        if (postId != null && postId.isNotEmpty) {
          _navigatorKey?.currentContext?.push('/post/$postId');
        }
      },
    );
  }

  /// Call after login (and from initialize) so this device is registered
  /// for the currently signed-in user.
  Future<void> syncTokenForCurrentUser() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final token = await _messaging.getToken();
    if (token != null) await _notifService.saveFcmToken(uid, token);
  }

  /// Call on sign-out so this device stops receiving pushes for the
  /// account that just logged out.
  Future<void> clearTokenForUser(String uid) async {
    final token = await _messaging.getToken();
    if (token != null) await _notifService.removeFcmToken(uid, token);
  }

  void _showLocalNotification(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;
    _local.show(
      notification.hashCode,
      notification.title,
      notification.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'whispr_default',
          'Whispr notifications',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: message.data['postId'],
    );
  }

  void _routeFromMessage(RemoteMessage message) {
    final postId = message.data['postId'];
    if (postId != null && postId.isNotEmpty) {
      _navigatorKey?.currentContext?.push('/post/$postId');
    }
  }
}
