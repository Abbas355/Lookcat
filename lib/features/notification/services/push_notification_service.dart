import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'notification_service.dart';
import 'background_message_handler.dart';

class PushNotificationService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  late NotificationService _notificationService;

  // 싱글톤 패턴
  static final PushNotificationService _instance =
      PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  Future<void> initialize(GraphQLClient client) async {
    _notificationService = NotificationService(client);
    await _setupFirebaseMessaging();
    await _setupLocalNotifications();
    await _requestPermissions();
    await _getTokenAndRegister();
  }

  Future<void> _setupFirebaseMessaging() async {
    // 백그라운드 메시지 핸들러 설정
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // 포그라운드 메시지 핸들러
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // 앱이 종료된 상태에서 알림을 탭했을 때
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);
  }

  Future<void> _setupLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
  }

  Future<void> _requestPermissions() async {
    // iOS 권한 요청
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    print('User granted permission: ${settings.authorizationStatus}');
  }

  Future<void> _getTokenAndRegister() async {
    try {
      // FCM 토큰 가져오기
      String? token = await _firebaseMessaging.getToken();

      if (token != null) {
        print('FCM Token: $token');

        // 서버에 토큰 등록
        await _notificationService.registerDeviceToken(
          deviceToken: token,
          platform: 'flutter',
        );

        print('Device token registered successfully');
      }
    } catch (e) {
      print('Failed to get FCM token or register: $e');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    print('Got a message whilst in the foreground!');
    print('Message data: ${message.data}');

    if (message.notification != null) {
      print('Message also contained a notification: ${message.notification}');

      // 로컬 알림 표시
      _showLocalNotification(message);
    }
  }

  void _handleNotificationTap(RemoteMessage message) {
    print('Notification tapped: ${message.data}');
    _navigateToNotification(message.data);
  }

  void _onNotificationTapped(NotificationResponse response) {
    print('Local notification tapped: ${response.payload}');
    if (response.payload != null) {
      final data = json.decode(response.payload!);
      _navigateToNotification(data);
    }
  }

  void _navigateToNotification(Map<String, dynamic> data) {
    // 알림 데이터에 따라 적절한 페이지로 이동
    final type = data['type'] as String?;
    final postId = data['post_id'] as String?;

    if (postId != null) {
      // TODO: 포스트 상세 페이지로 이동
      print('Navigate to post: $postId');
    }
  }

  void _showLocalNotification(RemoteMessage message) {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'lookcat_notifications',
          'LookCat 알림',
          channelDescription: 'LookCat 앱의 모든 알림',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
        );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    _localNotifications.show(
      message.hashCode,
      message.notification?.title ?? '새로운 알림',
      message.notification?.body ?? '',
      platformChannelSpecifics,
      payload: json.encode(message.data),
    );
  }

  Future<void> unregisterToken() async {
    try {
      String? token = await _firebaseMessaging.getToken();
      if (token != null) {
        await _notificationService.unregisterDeviceToken(token);
        print('Device token unregistered successfully');
      }
    } catch (e) {
      print('Failed to unregister device token: $e');
    }
  }
}
