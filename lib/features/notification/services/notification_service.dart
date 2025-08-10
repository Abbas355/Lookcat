import 'package:graphql_flutter/graphql_flutter.dart';
import '../models/notification_model.dart';

class NotificationService {
  final GraphQLClient _client;

  NotificationService(this._client);

  // 알림 목록 조회
  Future<NotificationConnection> getNotifications({
    int limit = 20,
    int offset = 0,
  }) async {
    print(
      '[NotificationService] getNotifications(limit: $limit, offset: $offset)',
    );
    const String query = '''
      query GetNotifications(\$limit: Int, \$offset: Int) {
        notifications(limit: \$limit, offset: \$offset) {
          notifications {
            id
            recipientHandle
            senderHandle
            postId
            type
            message
            isRead
            createdAt
            updatedAt
          }
          totalCount
          hasNextPage
        }
      }
    ''';

    final result = await _client.query(
      QueryOptions(
        document: gql(query),
        variables: {'limit': limit, 'offset': offset},
        fetchPolicy: FetchPolicy.networkOnly,
        errorPolicy: ErrorPolicy.all,
      ),
    );

    if (result.hasException) {
      print(
        '[NotificationService] getNotifications error: ${result.exception}',
      );
      throw Exception('Failed to fetch notifications: ${result.exception}');
    }

    final data = result.data!['notifications'] as Map<String, dynamic>;
    return NotificationConnection.fromJson(data);
  }

  // 읽지 않은 알림 개수 조회
  Future<int> getUnreadCount() async {
    print('[NotificationService] getUnreadCount');
    const String query = '''
      query GetUnreadCount {
        unreadNotificationCount {
          count
        }
      }
    ''';

    final result = await _client.query(
      QueryOptions(
        document: gql(query),
        fetchPolicy: FetchPolicy.networkOnly,
        errorPolicy: ErrorPolicy.all,
      ),
    );

    if (result.hasException) {
      print('[NotificationService] getUnreadCount error: ${result.exception}');
      throw Exception('Failed to fetch unread count: ${result.exception}');
    }

    final data =
        result.data!['unreadNotificationCount'] as Map<String, dynamic>;
    return UnreadCount.fromJson(data).count;
  }

  // 알림 읽음 처리
  Future<bool> markNotificationAsRead(String notificationId) async {
    const String mutation = '''
      mutation MarkNotificationAsRead(\$input: MarkNotificationAsReadInput!) {
        markNotificationAsRead(input: \$input)
      }
    ''';

    final result = await _client.mutate(
      MutationOptions(
        document: gql(mutation),
        variables: {
          'input': {'notificationId': notificationId},
        },
      ),
    );

    if (result.hasException) {
      throw Exception(
        'Failed to mark notification as read: ${result.exception}',
      );
    }

    return result.data!['markNotificationAsRead'] as bool;
  }

  // 모든 알림 읽음 처리
  Future<bool> markAllNotificationsAsRead() async {
    const String mutation = '''
      mutation MarkAllNotificationsAsRead {
        markAllNotificationsAsRead
      }
    ''';

    final result = await _client.mutate(
      MutationOptions(document: gql(mutation)),
    );

    if (result.hasException) {
      throw Exception(
        'Failed to mark all notifications as read: ${result.exception}',
      );
    }

    return result.data!['markAllNotificationsAsRead'] as bool;
  }

  // 디바이스 토큰 등록
  Future<bool> registerDeviceToken({
    required String deviceToken,
    required String platform,
  }) async {
    print('[NotificationService] registerDeviceToken start');
    const String mutation = '''
      mutation RegisterDeviceToken(\$input: RegisterDeviceTokenInput!) {
        registerDeviceToken(input: \$input)
      }
    ''';

    final result = await _client.mutate(
      MutationOptions(
        document: gql(mutation),
        variables: {
          'input': {'deviceToken': deviceToken, 'platform': platform},
        },
      ),
    );

    if (result.hasException) {
      print(
        '[NotificationService] registerDeviceToken error: ${result.exception}',
      );
      throw Exception('Failed to register device token: ${result.exception}');
    }

    print('[NotificationService] registerDeviceToken ok');
    return result.data!['registerDeviceToken'] as bool;
  }

  // 디바이스 토큰 삭제
  Future<bool> unregisterDeviceToken(String deviceToken) async {
    const String mutation = '''
      mutation UnregisterDeviceToken(\$deviceToken: String!) {
        unregisterDeviceToken(deviceToken: \$deviceToken)
      }
    ''';

    final result = await _client.mutate(
      MutationOptions(
        document: gql(mutation),
        variables: {'deviceToken': deviceToken},
      ),
    );

    if (result.hasException) {
      print(
        '[NotificationService] unregisterDeviceToken error: ${result.exception}',
      );
      throw Exception('Failed to unregister device token: ${result.exception}');
    }

    print('[NotificationService] unregisterDeviceToken ok');
    return result.data!['unregisterDeviceToken'] as bool;
  }
}
