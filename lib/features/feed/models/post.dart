class Post {
  final String id;
  final String? parentId; // 댓글인 경우 부모 포스트 ID (flutter_twitter_clone의 parentkey)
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
  List<String>? replyKeyList; // 이 포스트에 달린 댓글들의 ID 리스트

  Post({
    required this.id,
    this.parentId, // 댓글인 경우에만 값이 있음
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
    this.replyKeyList,
  });

  // 댓글인지 확인하는 getter
  bool get isReply => parentId != null;

  // 루트 포스트인지 확인하는 getter
  bool get isRootPost => parentId == null;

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

    List<String>? replyList;
    if (json['replyKeyList'] != null) {
      replyList = List<String>.from(json['replyKeyList']);
    }

    return Post(
      id: json['postId'] ?? json['id'] ?? '',
      parentId: json['parentId'], // 댓글인 경우에만 값이 있음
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
      replyKeyList: replyList ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'parentId': parentId,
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
      'replyKeyList': replyKeyList,
    };
  }
}

// 미디어 타입 정의
enum MediaType { image, video }

// 포스트 미디어 모델
class PostMedia {
  final String url;
  final MediaType type;
  final String? thumbnailUrl; // 영상의 경우 썸네일
  final int? duration; // 영상 길이 (초)

  PostMedia({
    required this.url,
    required this.type,
    this.thumbnailUrl,
    this.duration,
  });

  factory PostMedia.fromJson(Map<String, dynamic> json) {
    return PostMedia(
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

// 포스트 타입 열거형 (flutter_twitter_clone의 TweetType 참고)
enum PostType {
  post, // 일반 포스트 (피드에서)
  detail, // 상세 페이지의 메인 포스트
  reply, // 댓글
  parent, // 부모 포스트 (댓글 체인에서)
}
