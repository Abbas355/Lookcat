import 'package:flutter/material.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import '../widgets/notification_item.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  late NotificationService _notificationService;
  List<NotificationModel> _notifications = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  bool _isInitialized = false;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _initializeService();
      // TODO: 실제 로그인 상태 체크 로직 추가 필요
      // 임시로 로그인 상태라고 가정하고 로드
      // if (_isUserLoggedIn()) {
      _loadNotifications();
      _loadUnreadCount();
      // }
      _isInitialized = true;
    }
  }

  void _initializeService() {
    try {
      final client = GraphQLProvider.of(context).value;
      _notificationService = NotificationService(client);
    } catch (e) {
      print('GraphQL 서비스 초기화 실패: $e');
      setState(() {
        _hasError = true;
        _errorMessage = '서비스 초기화에 실패했습니다.';
      });
    }
  }

  Future<void> _loadNotifications() async {
    try {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });

      final connection = await _notificationService.getNotifications();

      if (mounted) {
        setState(() {
          _notifications = connection.notifications;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('알림 로드 실패: $e');
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = '알림을 불러오는데 실패했습니다.\n로그인이 필요할 수 있습니다.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadUnreadCount() async {
    try {
      final count = await _notificationService.getUnreadCount();

      if (mounted) {
        setState(() {
          _unreadCount = count;
        });
      }
    } catch (e) {
      print('읽지 않은 알림 수 로드 실패: $e');
      // 읽지 않은 알림 수는 UI에 필수가 아니므로 에러 처리하지 않음
      if (mounted) {
        setState(() {
          _unreadCount = 0;
        });
      }
    }
  }

  Future<void> _markNotificationAsRead(String notificationId) async {
    try {
      await _notificationService.markNotificationAsRead(notificationId);

      // 로컬 상태 업데이트
      setState(() {
        final index = _notifications.indexWhere((n) => n.id == notificationId);
        if (index != -1) {
          _notifications[index] = NotificationModel(
            id: _notifications[index].id,
            recipientHandle: _notifications[index].recipientHandle,
            senderHandle: _notifications[index].senderHandle,
            postId: _notifications[index].postId,
            type: _notifications[index].type,
            message: _notifications[index].message,
            isRead: true,
            createdAt: _notifications[index].createdAt,
            updatedAt: _notifications[index].updatedAt,
          );
        }
      });

      // 읽지 않은 개수 다시 로드
      await _loadUnreadCount();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('알림 읽음 처리에 실패했습니다: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      await _notificationService.markAllNotificationsAsRead();

      // 로컬 상태 업데이트
      setState(() {
        _notifications = _notifications
            .map(
              (notification) => NotificationModel(
                id: notification.id,
                recipientHandle: notification.recipientHandle,
                senderHandle: notification.senderHandle,
                postId: notification.postId,
                type: notification.type,
                message: notification.message,
                isRead: true,
                createdAt: notification.createdAt,
                updatedAt: notification.updatedAt,
              ),
            )
            .toList();
      });

      // 읽지 않은 개수 다시 로드
      await _loadUnreadCount();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('모든 알림을 읽음 처리했습니다.'),
          backgroundColor: Color(0xFF87E419),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('알림 읽음 처리에 실패했습니다: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _onNotificationTap(NotificationModel notification) {
    // 알림 클릭 시 처리 (예: 포스트로 이동)
    if (notification.postId != null) {
      // TODO: 포스트 상세 페이지로 이동
      print('Navigate to post: ${notification.postId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          '알림',
          style: TextStyle(
            color: Color(0xFF1F2937),
            fontFamily: 'Roboto Mono',
            fontWeight: FontWeight.w700,
            fontSize: 24,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllAsRead,
              child: const Text(
                '모두 읽음',
                style: TextStyle(
                  color: Color(0xFF87E419),
                  fontFamily: 'Roboto Mono',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF87E419)),
      );
    }

    if (_hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 80, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              '오류가 발생했습니다',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                fontFamily: 'Roboto Mono',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontFamily: 'Roboto Mono',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadNotifications,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF87E419),
                foregroundColor: Colors.white,
              ),
              child: const Text('다시 시도'),
            ),
          ],
        ),
      );
    }

    if (_notifications.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_none, size: 80, color: Color(0xFF87E419)),
            SizedBox(height: 16),
            Text(
              '알림이 없습니다',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                fontFamily: 'Roboto Mono',
              ),
            ),
            SizedBox(height: 8),
            Text(
              '새로운 알림들이\n여기에 표시됩니다.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontFamily: 'Roboto Mono',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      color: const Color(0xFF87E419),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final notification = _notifications[index];
          return NotificationItem(
            notification: notification,
            onTap: () => _onNotificationTap(notification),
            onMarkAsRead: !notification.isRead
                ? () => _markNotificationAsRead(notification.id)
                : null,
          );
        },
      ),
    );
  }
}
