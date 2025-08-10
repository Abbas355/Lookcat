import 'package:flutter/material.dart';
import '../models/notification_model.dart';

class NotificationItem extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback? onTap;
  final VoidCallback? onMarkAsRead;
  final String? senderNickname;
  final String? senderProfileImageUrl;
  final String? postContentPreview;
  final String? postThumbnailUrl;
  final int? extraCount; // 같은 게시물에 추가로 좋아요한 사람 수

  const NotificationItem({
    super.key,
    required this.notification,
    this.onTap,
    this.onMarkAsRead,
    this.senderNickname,
    this.senderProfileImageUrl,
    this.postContentPreview,
    this.postThumbnailUrl,
    this.extraCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        // 읽지 않은 알림은 더 강한 하이라이트
        color: notification.isRead ? Colors.white : const Color(0xFFE8FFF0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: notification.isRead
              ? Colors.grey.shade200
              : const Color(0xFF10B981),
          width: notification.isRead ? 1 : 2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 송신자 프로필 이미지
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.grey.shade200,
                      backgroundImage:
                          (senderProfileImageUrl != null &&
                              senderProfileImageUrl!.isNotEmpty)
                          ? NetworkImage(senderProfileImageUrl!)
                          : null,
                      child:
                          (senderProfileImageUrl == null ||
                              senderProfileImageUrl!.isEmpty)
                          ? const Icon(Icons.person, color: Colors.grey)
                          : null,
                    ),
                    // 타입 아이콘을 우하단에 배지로 표시
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: _getNotificationColor(notification.type),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: notification.isRead
                                ? Colors.white
                                : const Color(0xFFDCFCE7),
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          _getNotificationIcon(notification.type),
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                // 알림 내용
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 헤드라인 (닉네임 + 액션 문구)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text:
                                        (senderNickname ??
                                        notification.senderHandle),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: notification.isRead
                                          ? FontWeight.w600
                                          : FontWeight.w800,
                                      color: Colors.black87,
                                      fontFamily: 'Roboto Mono',
                                    ),
                                  ),
                                  TextSpan(
                                    text: _buildActionText(
                                      notification.type,
                                      extraCount: extraCount,
                                    ),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: notification.isRead
                                          ? FontWeight.normal
                                          : FontWeight.w700,
                                      color: Colors.black87,
                                      fontFamily: 'Roboto Mono',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (!notification.isRead)
                            IconButton(
                              onPressed: onMarkAsRead,
                              icon: const Icon(
                                Icons.check_circle_outline,
                                size: 20,
                                color: Color(0xFF10B981),
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // 포스트 미리보기 (있다면)
                      if ((postContentPreview != null &&
                              postContentPreview!.isNotEmpty) ||
                          (postThumbnailUrl != null &&
                              postThumbnailUrl!.isNotEmpty))
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          padding: const EdgeInsets.all(8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (postThumbnailUrl != null &&
                                  postThumbnailUrl!.isNotEmpty) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.network(
                                    postThumbnailUrl!,
                                    width: 44,
                                    height: 44,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              if (postContentPreview != null &&
                                  postContentPreview!.isNotEmpty)
                                Expanded(
                                  child: Text(
                                    postContentPreview!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade700,
                                      height: 1.3,
                                      fontFamily: 'Roboto Mono',
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 6),
                      // 시간
                      Text(
                        _formatTimeAgo(notification.createdAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                          fontFamily: 'Roboto Mono',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _buildActionText(String type, {int? extraCount}) {
    switch (type) {
      case 'like':
        if ((extraCount ?? 0) > 0) {
          return ' 님 외 ${extraCount}명이 회원님의 포스트를 좋아합니다.';
        }
        return ' 님이 회원님의 포스트를 좋아합니다.';
      case 'comment':
        return ' 님이 회원님의 포스트에 댓글을 남겼습니다.';
      case 'follow':
        return ' 님이 회원님을 팔로우하기 시작했습니다.';
      case 'repost':
        return ' 님이 회원님의 포스트를 리포스트했습니다.';
      default:
        return ' 님의 새로운 알림이 있습니다.';
    }
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'like':
        return const Color(0xFFEF4444);
      case 'comment':
        return const Color(0xFF3B82F6);
      case 'follow':
        return const Color(0xFF10B981);
      case 'repost':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF87E419);
    }
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'like':
        return Icons.favorite;
      case 'comment':
        return Icons.comment;
      case 'follow':
        return Icons.person_add;
      case 'repost':
        return Icons.repeat;
      default:
        return Icons.notifications;
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}일 전';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}시간 전';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}분 전';
    } else {
      return '방금 전';
    }
  }
}
