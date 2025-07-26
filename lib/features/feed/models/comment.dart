import 'post.dart';

class Comment {
  final String id;
  final String postId; // 소속된 포스트 ID
  final String? parentCommentId; // 답글인 경우 부모 댓글 ID
  final String username;
  final String userHandle;
  final String userAvatar;
  final String content;
  final List<CommentMedia>? media;
  int likes;
  final int replies; // 답글 수
  final DateTime timestamp;
  bool isLiked;

  Comment({
    required this.id,
    required this.postId,
    this.parentCommentId,
    required this.username,
    required this.userHandle,
    required this.userAvatar,
    required this.content,
    this.media,
    required this.likes,
    required this.replies,
    required this.timestamp,
    required this.isLiked,
  });

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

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

  bool get isReply => parentCommentId != null;

  // Comment를 Post로 변환하는 메서드 (PostDetailPage 재활용을 위해)
  Post toPost() {
    List<PostMedia>? postMedia;
    if (media != null && media!.isNotEmpty) {
      postMedia = media!
          .map(
            (commentMedia) => PostMedia(
              url: commentMedia.url,
              type: commentMedia.type,
              thumbnailUrl: commentMedia.thumbnailUrl,
              duration: commentMedia.duration,
            ),
          )
          .toList();
    }

    return Post(
      id: id,
      username: username,
      userHandle: userHandle,
      userAvatar: userAvatar,
      content: content,
      media: postMedia,
      likes: likes,
      comments: replies, // 댓글의 replies가 포스트의 comments가 됨
      shares: 0, // 댓글에는 shares가 없으므로 0
      views: 0, // 댓글에는 views가 없으므로 0
      timestamp: timestamp,
      isLiked: isLiked,
    );
  }

  factory Comment.fromJson(Map<String, dynamic> json) {
    List<CommentMedia>? mediaList;
    if (json['media'] != null) {
      mediaList = (json['media'] as List)
          .map((mediaJson) => CommentMedia.fromJson(mediaJson))
          .toList();
    }

    return Comment(
      id: json['commentId'] ?? json['id'] ?? '',
      postId: json['postId'] ?? '',
      parentCommentId: json['parentCommentId'],
      username: json['username'] ?? '',
      userHandle: json['userHandle'] ?? '',
      userAvatar: json['userAvatar']?.isNotEmpty == true
          ? json['userAvatar']
          : 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
      content: json['content'] ?? '',
      media: mediaList,
      likes: json['likes'] ?? 0,
      replies: json['replies'] ?? 0,
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
      isLiked: json['isLiked'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'postId': postId,
      'parentCommentId': parentCommentId,
      'username': username,
      'userHandle': userHandle,
      'userAvatar': userAvatar,
      'content': content,
      'media': media?.map((m) => m.toJson()).toList(),
      'likes': likes,
      'replies': replies,
      'timestamp': timestamp.toIso8601String(),
      'isLiked': isLiked,
    };
  }
}

// 댓글 미디어 모델 (Post의 PostMedia와 동일한 구조)
class CommentMedia {
  final String url;
  final MediaType type;
  final String? thumbnailUrl;
  final int? duration;

  CommentMedia({
    required this.url,
    required this.type,
    this.thumbnailUrl,
    this.duration,
  });

  factory CommentMedia.fromJson(Map<String, dynamic> json) {
    return CommentMedia(
      url: json['url'] ?? '',
      type: MediaType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
        orElse: () => MediaType.image,
      ),
      thumbnailUrl: json['thumbnailUrl'],
      duration: json['duration'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'type': type.toString().split('.').last,
      'thumbnailUrl': thumbnailUrl,
      'duration': duration,
    };
  }
}
