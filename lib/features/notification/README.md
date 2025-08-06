# Notification Feature

LookCat 앱의 알림 기능을 구현한 Flutter 모듈입니다.

## 구조

```
notification/
├── models/
│   └── notification_model.dart      # 알림 데이터 모델
├── services/
│   ├── notification_service.dart    # GraphQL API 서비스
│   └── push_notification_service.dart # 푸시 알림 서비스
├── view/
│   └── notification_page.dart       # 알림 페이지 UI
├── widgets/
│   └── notification_item.dart       # 개별 알림 아이템 위젯
└── notification_feature.dart        # 전체 기능 export
```

## 기능

### 1. 알림 목록 조회
- 사용자의 모든 알림을 시간순으로 표시
- 읽음/읽지 않음 상태 구분
- 무한 스크롤 지원

### 2. 알림 읽음 처리
- 개별 알림 읽음 처리
- 모든 알림 일괄 읽음 처리

### 3. 읽지 않은 알림 개수
- 실시간 읽지 않은 알림 개수 표시

### 4. 푸시 알림 (준비 중)
- FCM을 통한 푸시 알림
- 백그라운드/포그라운드 메시지 처리

## 사용법

### 1. 알림 페이지 사용

```dart
import 'package:lookcat_flutter/features/notification/notification_feature.dart';

// 알림 페이지로 이동
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const NotificationPage(),
  ),
);
```

### 2. 서비스 직접 사용

```dart
import 'package:lookcat_flutter/features/notification/notification_feature.dart';

// GraphQL 클라이언트 초기화 후
final notificationService = NotificationService(graphQLClient);

// 알림 목록 조회
final connection = await notificationService.getNotifications(
  limit: 20,
  offset: 0,
);

// 읽지 않은 개수 조회
final unreadCount = await notificationService.getUnreadCount();

// 알림 읽음 처리
await notificationService.markNotificationAsRead('notification_id');

// 모든 알림 읽음 처리
await notificationService.markAllNotificationsAsRead();
```

### 3. 푸시 알림 서비스 초기화

```dart
import 'package:lookcat_flutter/features/notification/notification_feature.dart';

// 앱 시작 시 초기화
final pushService = PushNotificationService();
await pushService.initialize(graphQLClient);
```

## 알림 타입

현재 지원하는 알림 타입:

- `like`: 좋아요 알림
- `comment`: 댓글 알림
- `follow`: 팔로우 알림
- `repost`: 리포스트 알림

## UI 특징

### 알림 아이템
- 읽지 않은 알림: 연한 파란색 배경, 굵은 글씨
- 읽은 알림: 흰색 배경, 일반 글씨
- 알림 타입별 아이콘과 색상
- 상대적 시간 표시 (예: "2시간 전")

### 알림 페이지
- 로딩 상태 표시
- 오류 상태 처리
- 빈 상태 표시
- 새로고침 기능
- "모두 읽음" 버튼

## 백엔드 연동

이 기능은 다음 GraphQL API와 연동됩니다:

### Queries
- `notifications`: 알림 목록 조회
- `unreadNotificationCount`: 읽지 않은 알림 개수

### Mutations
- `markNotificationAsRead`: 개별 알림 읽음 처리
- `markAllNotificationsAsRead`: 모든 알림 읽음 처리
- `registerDeviceToken`: 디바이스 토큰 등록
- `unregisterDeviceToken`: 디바이스 토큰 삭제

## 향후 계획

1. **FCM 통합**: Firebase Cloud Messaging을 통한 실제 푸시 알림
2. **실시간 업데이트**: WebSocket을 통한 실시간 알림
3. **알림 설정**: 사용자별 알림 설정 관리
4. **알림 필터링**: 타입별 알림 필터링
5. **알림 검색**: 알림 내용 검색 기능

## 의존성

현재 필요한 패키지:
- `graphql_flutter`: GraphQL API 통신
- `flutter_local_notifications`: 로컬 알림 (향후 추가 예정)
- `firebase_messaging`: FCM 푸시 알림 (향후 추가 예정) 