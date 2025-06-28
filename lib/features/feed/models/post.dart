class Post {
  final String id;
  final String username;
  final String userHandle;
  final String userAvatar;
  final String content;
  final List<PostMedia>? media;
  int likes;
  final int comments;
  final int shares;
  final int views;
  final DateTime timestamp;
  bool isLiked;

  Post({
    required this.id,
    required this.username,
    required this.userHandle,
    required this.userAvatar,
    required this.content,
    this.media,
    required this.likes,
    required this.comments,
    required this.shares,
    required this.views,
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

  factory Post.fromJson(Map<String, dynamic> json) {
    List<PostMedia>? mediaList;
    if (json['media'] != null) {
      mediaList = (json['media'] as List)
          .map((mediaJson) => PostMedia.fromJson(mediaJson))
          .toList();
    }

    return Post(
      id: json['postId'] ?? json['id'] ?? '',
      username: json['username'] ?? '',
      userHandle: json['userHandle'] ?? '',
      userAvatar: json['userAvatar']?.isNotEmpty == true
          ? json['userAvatar']
          : 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
      content: json['content'] ?? '',
      media: mediaList,
      likes: json['likes'] ?? 0,
      comments: json['comments'] ?? 0,
      shares: json['shares'] ?? 0,
      views: json['views'] ?? 0,
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
      isLiked: json['isLiked'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'userHandle': userHandle,
      'userAvatar': userAvatar,
      'content': content,
      'media': media?.map((m) => m.toJson()).toList(),
      'likes': likes,
      'comments': comments,
      'shares': shares,
      'views': views,
      'timestamp': timestamp.toIso8601String(),
      'isLiked': isLiked,
    };
  }
}

// 미디어 타입 정의
enum MediaType { image, video }

// 포스트 미디어 모델
class PostMedia {
  final String id;
  final String url;
  final MediaType type;
  final String? thumbnailUrl; // 영상의 경우 썸네일
  final int? duration; // 영상 길이 (초)

  PostMedia({
    required this.id,
    required this.url,
    required this.type,
    this.thumbnailUrl,
    this.duration,
  });

  factory PostMedia.fromJson(Map<String, dynamic> json) {
    return PostMedia(
      id: json['id'] ?? '',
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
      'id': id,
      'url': url,
      'type': type.toString().split('.').last,
      'thumbnailUrl': thumbnailUrl,
      'duration': duration,
    };
  }
}
