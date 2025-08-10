import 'dart:async';
import 'package:flutter/material.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import '../widgets/notification_item.dart';
import 'package:lookcat_flutter/services/graphql_service.dart';
import 'package:lookcat_flutter/features/feed/models/post.dart';
import 'package:lookcat_flutter/features/feed/view/post_detail_page.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage>
    with WidgetsBindingObserver {
  late NotificationService _notificationService;
  final GraphQLService _graphQLService = GraphQLService();
  List<NotificationModel> _notifications = [];
  // UI에 표시할, 그룹핑된 알림
  List<NotificationModel> _displayNotifications = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  bool _isInitialized = false;
  int _unreadCount = 0;
  Timer? _pollTimer;
  final Map<String, String?> _handleToNickname = {};
  final Map<String, String?> _handleToProfileImg = {};
  final Map<String, Map<String, dynamic>> _postMetaById = {};
  // 그룹별 원본 알림 ID 목록 저장 (표시 아이템 → 원본 여러 건)
  final Map<String, List<String>> _groupIdMap = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 주기적 새로고침 (백그라운드 업데이트 보강)
    _pollTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      _loadNotifications(silent: true);
      _loadUnreadCount();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _initializeService();
      _loadNotifications();
      _loadUnreadCount();
      _isInitialized = true;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // 포그라운드 복귀 시 강제 새로고침
      _loadNotifications(silent: true);
      _loadUnreadCount();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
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

  Future<void> _loadNotifications({bool silent = false}) async {
    try {
      if (!silent) {
        setState(() {
          _isLoading = true;
          _hasError = false;
        });
      }

      print('[Notification] fetching notifications...');
      final connection = await _notificationService.getNotifications();

      if (mounted) {
        setState(() {
          _notifications = connection.notifications;
          if (!silent) _isLoading = false;
        });
      }
      print('[Notification] fetched ${_notifications.length} items');

      // 그룹핑 후 표시 리스트 갱신
      _groupNotifications();

      // 메타 데이터 프리페치 (닉네임/프로필/포스트 미리보기)
      await _prefetchNotificationMeta(_displayNotifications);
    } catch (e) {
      print('알림 로드 실패: $e');
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = '알림을 불러오는데 실패했습니다.\n로그인이 필요할 수 있습니다.';
          if (!silent) _isLoading = false;
        });
      }
    }
  }

  // 같은 게시물의 'like' 알림을 그룹핑하여 상단으로 끌어올림
  void _groupNotifications() {
    // key: recipient|type|postId (like에만 적용)
    final Map<String, List<NotificationModel>> groups = {};
    for (final n in _notifications) {
      if (n.type == 'like' && n.postId != null && n.postId!.isNotEmpty) {
        final key = '${n.recipientHandle}|${n.type}|${n.postId}';
        groups.putIfAbsent(key, () => []).add(n);
      } else {
        // like가 아니면 개별 항목으로 취급하되 고유 키 부여
        final key = '${n.id}';
        groups.putIfAbsent(key, () => []).add(n);
      }
    }

    final List<NotificationModel> display = [];
    _groupIdMap.clear();

    for (final entry in groups.entries) {
      final list = entry.value;
      // 최신 시각 기준 정렬 (desc)
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final latest = list.first;
      final anyUnread = list.any((e) => !e.isRead);

      // 표시용 NotificationModel 생성 (최신을 베이스로 읽음 상태만 재계산)
      final merged = NotificationModel(
        id: latest.id,
        recipientHandle: latest.recipientHandle,
        senderHandle: latest.senderHandle,
        postId: latest.postId,
        type: latest.type,
        message: latest.message,
        isRead: !anyUnread ? true : false,
        createdAt: latest.createdAt,
        updatedAt: latest.updatedAt,
      );

      display.add(merged);
      _groupIdMap[merged.id] = [for (final e in list) e.id];
    }

    // 최신 createdAt 순서로 전체 정렬
    display.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    setState(() {
      _displayNotifications = display;
    });
  }

  Future<void> _prefetchNotificationMeta(List<NotificationModel> items) async {
    // 고유 송신자 핸들 / 포스트 ID 수집
    final Set<String> senderHandles = {for (final n in items) n.senderHandle};
    final Set<String> postIds = {
      for (final n in items)
        if (n.postId != null && n.postId!.isNotEmpty) n.postId!,
    };

    // 송신자 프로필/닉네임 프리페치
    final List<Future<void>> futures = [];
    for (final handle in senderHandles) {
      if (!_handleToNickname.containsKey(handle) ||
          !_handleToProfileImg.containsKey(handle)) {
        futures.add(_loadUserMeta(handle));
      }
    }

    // 포스트 미리보기 프리페치
    for (final postId in postIds) {
      if (!_postMetaById.containsKey(postId)) {
        futures.add(_loadPostMeta(postId));
      }
    }

    if (futures.isEmpty) return;
    await Future.wait(futures);

    if (!mounted) return;
    setState(() {});
  }

  Future<void> _loadUserMeta(String handle) async {
    try {
      final profile = await _graphQLService.getUserProfile(userHandle: handle);
      _handleToNickname[handle] = profile?['nickname'] as String?;
      _handleToProfileImg[handle] = profile?['profileImg'] as String?;
    } catch (e) {
      _handleToNickname[handle] = null;
      _handleToProfileImg[handle] = null;
    }
  }

  Future<void> _loadPostMeta(String postId) async {
    try {
      final post = await _graphQLService.fetchPost(postID: postId);
      if (post != null) {
        final String content = post.content;
        String? thumb;
        if (post.media != null && post.media!.isNotEmpty) {
          thumb = post.media!.first.thumbnailUrl ?? post.media!.first.url;
        }
        _postMetaById[postId] = {'content': content, 'thumb': thumb};
      }
    } catch (e) {
      // ignore errors for meta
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
      // 그룹에 속한 모든 원본 알림을 읽음 처리
      final ids = _groupIdMap[notificationId] ?? [notificationId];
      for (final id in ids) {
        await _notificationService.markNotificationAsRead(id);
      }

      // 로컬 상태 업데이트
      setState(() {
        // 원본 리스트에서 해당 그룹의 모든 항목을 읽음으로 변경
        final idsSet = ids.toSet();
        _notifications = _notifications
            .map(
              (n) => idsSet.contains(n.id)
                  ? NotificationModel(
                      id: n.id,
                      recipientHandle: n.recipientHandle,
                      senderHandle: n.senderHandle,
                      postId: n.postId,
                      type: n.type,
                      message: n.message,
                      isRead: true,
                      createdAt: n.createdAt,
                      updatedAt: n.updatedAt,
                    )
                  : n,
            )
            .toList();
        // 그룹 재계산
        _groupNotifications();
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
    // 알림 클릭 시 포스트 상세로 이동 (있으면)
    if (notification.postId == null || notification.postId!.isEmpty) {
      return;
    }

    () async {
      try {
        final Post? post = await _graphQLService.fetchPost(
          postID: notification.postId!,
        );
        if (!mounted) return;
        if (post == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('해당 게시글을 찾을 수 없습니다.'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        // 상세 페이지 이동
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => PostDetailPage(post: post)));

        // 돌아오면 읽음 처리
        await _markNotificationAsRead(notification.id);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('게시글 열기에 실패했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }();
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
        itemCount: _displayNotifications.length,
        itemBuilder: (context, index) {
          final notification = _displayNotifications[index];
          final senderHandle = notification.senderHandle;
          final nickname = _handleToNickname[senderHandle];
          final profileImg = _handleToProfileImg[senderHandle];
          final postId = notification.postId;
          final postMeta = postId != null ? _postMetaById[postId] : null;
          return NotificationItem(
            notification: notification,
            onTap: () => _onNotificationTap(notification),
            onMarkAsRead: !notification.isRead
                ? () => _markNotificationAsRead(notification.id)
                : null,
            senderNickname: nickname,
            senderProfileImageUrl: profileImg,
            postContentPreview: postMeta != null
                ? _buildContentPreview(postMeta['content'] as String)
                : null,
            postThumbnailUrl: postMeta != null
                ? postMeta['thumb'] as String?
                : null,
            extraCount: _computeExtraCount(notification),
          );
        },
      ),
    );
  }

  String _buildContentPreview(String content) {
    final trimmed = content.replaceAll('\n', ' ').trim();
    if (trimmed.length <= 80) return trimmed;
    return trimmed.substring(0, 80) + '…';
  }

  int? _computeExtraCount(NotificationModel notification) {
    if (notification.type != 'like' || notification.postId == null) {
      return null;
    }
    // 같은 수신자/같은 포스트의 like 알림 수집 후 1(표시 주체)을 제외한 수 반환
    final group = _notifications.where(
      (n) =>
          n.type == 'like' &&
          n.postId == notification.postId &&
          n.recipientHandle == notification.recipientHandle,
    );
    final count = group.length - 1;
    return count > 0 ? count : null;
  }
}
