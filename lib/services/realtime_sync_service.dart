import 'dart:async';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';

class RealtimeSyncService {
  static final RealtimeSyncService _instance = RealtimeSyncService._internal();
  factory RealtimeSyncService() => _instance;
  RealtimeSyncService._internal();

  final Map<String, StreamSubscription> _subscriptions = {};
  final StreamController<PostUpdateEvent> _updateController =
      StreamController<PostUpdateEvent>.broadcast();

  // 실시간 업데이트 스트림
  Stream<PostUpdateEvent> get updates => _updateController.stream;

  // 특정 포스트의 댓글 수 변경사항 구독
  Future<void> subscribeToPost(String postId) async {
    if (_subscriptions.containsKey(postId)) return;

    const String subscription = r'''
      subscription PostUpdated($postID: String!) {
        postUpdated(postID: $postID) {
          postID
          commentCount
          updatedAt
        }
      }
    ''';

    try {
      final client = await GraphQLService.getClient();
      final options = SubscriptionOptions(
        document: gql(subscription),
        variables: {'postID': postId},
      );

      _subscriptions[postId] = client
          .subscribe(options)
          .listen(
            (result) {
              if (result.hasException) {
                print('Subscription error: ${result.exception}');
                return;
              }

              final data = result.data?['postUpdated'];
              if (data != null) {
                _updateController.add(
                  PostUpdateEvent(
                    postId: data['postID'],
                    commentCount: data['commentCount'],
                    updatedAt: DateTime.parse(data['updatedAt']),
                  ),
                );
              }
            },
            onError: (error) {
              print('Subscription error: $error');
              _resubscribe(postId); // 재연결 시도
            },
          );
    } catch (e) {
      print('Failed to subscribe to post $postId: $e');
    }
  }

  // 구독 해제
  void unsubscribeFromPost(String postId) {
    _subscriptions[postId]?.cancel();
    _subscriptions.remove(postId);
  }

  // 재연결 시도
  Future<void> _resubscribe(String postId) async {
    await Future.delayed(const Duration(seconds: 2));
    unsubscribeFromPost(postId);
    subscribeToPost(postId);
  }

  // 모든 구독 해제
  void dispose() {
    for (var subscription in _subscriptions.values) {
      subscription.cancel();
    }
    _subscriptions.clear();
    _updateController.close();
  }
}

class PostUpdateEvent {
  final String postId;
  final int commentCount;
  final DateTime updatedAt;

  PostUpdateEvent({
    required this.postId,
    required this.commentCount,
    required this.updatedAt,
  });
}
