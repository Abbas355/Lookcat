import 'dart:convert';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'notification_service.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'package:lookcat_flutter/features/feed/view/post_detail_page.dart';
import 'package:lookcat_flutter/features/feed/models/post.dart';
import 'package:flutter/material.dart';
import 'package:lookcat_flutter/main.dart' show appNavigatorKey;
import 'package:lookcat_flutter/core/session/user_session.dart';
import 'background_message_handler.dart';

class PushNotificationService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  late NotificationService _notificationService;
  bool _initialized = false;

  // 싱글톤 패턴
  static final PushNotificationService _instance =
      PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  Future<void> initialize(GraphQLClient client) async {
    _notificationService = NotificationService(client);
    print('[PushNotification] initialize called');
    await _setupFirebaseMessaging();
    await _setupLocalNotifications();
    await _requestPermissions();
    // 앱 시작 시에는 토큰 등록을 지연시킨다. (로그인 이후 별도 호출)
    _initialized = true;
  }

  // 로그인 성공 시점에서만 호출되는 지연 등록 함수
  Future<bool> registerIfLoggedIn({int retry = 3}) async {
    if (!_initialized) {
      print('[PushNotification] registerIfLoggedIn called before initialize');
      return false;
    }

    await UserSession.instance.refreshFromStorage();
    final handle = UserSession.instance.currentUserHandle;
    if (handle == null || handle.isEmpty) {
      print('[PushNotification] Skip register: empty user handle');
      return false;
    }

    // FCM 토큰은 초기화 직후 null인 경우가 있어 재시도
    int attempt = 0;
    while (attempt < retry) {
      try {
        print(
          '[PushNotification] attempting token register, attempt=${attempt + 1}',
        );
        await _getTokenAndRegister();
        return true;
      } catch (e) {
        attempt += 1;
        print('[PushNotification] register attempt $attempt failed: $e');
        if (attempt >= retry) break;
        await Future.delayed(const Duration(seconds: 2));
      }
    }
    return false;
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

      if (token != null && token.isNotEmpty) {
        final platform = Platform.isAndroid
            ? 'android'
            : Platform.isIOS
            ? 'ios'
            : 'flutter';
        print('[PushNotification] FCM Token: $token, platform: $platform');

        // 서버에 토큰 등록
        await _notificationService.registerDeviceToken(
          deviceToken: token,
          platform: platform,
        );

        print('[PushNotification] Device token registered successfully');
      } else {
        print('[PushNotification] FCM token is null/empty');
      }
    } catch (e) {
      print('[PushNotification] Failed to get FCM token or register: $e');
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
    // Route hint from server
    final String? route = (data['route'] ?? data['screen']) as String?;
    final String? type = data['type'] as String?;

    switch (route) {
      case 'post_detail':
        final postId = data['post_id'] as String?;
        if (postId != null && postId.isNotEmpty) {
          print('Navigate to post_detail: $postId (type=$type)');
          () async {
            try {
              final graph = GraphQLService();
              final Post? fetched = await graph.fetchPost(postID: postId);
              if (fetched == null) return;
              final nav = appNavigatorKey.currentState;
              if (nav == null) return;
              nav.push(
                MaterialPageRoute(
                  builder: (_) => PostDetailPage(post: fetched),
                ),
              );
            } catch (e) {
              print('Failed to open post detail: $e');
            }
          }();
        }
        break;
      case 'user_profile':
        final handle = data['user_handle'] as String?;
        if (handle != null && handle.isNotEmpty) {
          print('Navigate to user_profile: $handle');
          // TODO: integrate with router to open user profile
        }
        break;
      case 'donation_history':
        final catHandle = data['cat_handle'] as String?;
        print('Navigate to donation_history: $catHandle');
        // TODO: open donation history page
        break;
      case 'wallet_history':
        print('Navigate to wallet_history');
        // TODO: open wallet/payout history page
        break;
      case 'care_overview':
        print('Navigate to care_overview');
        // TODO: open care overview page
        break;
      default:
        print('Navigate to notifications list');
      // TODO: open notifications page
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
