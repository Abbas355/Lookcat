class Post {
  final String postID;
  final String? parentID;
  final String nickname;
  final String userHandle;
  final String userType;
  final String? profileImg;
  final String content;
  final String type;
  final List<PostMedia>? media;
  int likes;
  int comments; // final 제거 - 댓글 수 실시간 업데이트를 위해
  int shares; // final 제거 - 리트윗 수 실시간 업데이트를 위해
  final int views;
  final DateTime timestamp;
  bool isLiked;
  bool isRetweeted; // 내가 리트윗했는지 여부
  // replyKeyList 제거 - 단방향 참조로 변경
  // comments 필드는 캐시된 댓글 개수 (성능 최적화용)

  Post({
    required this.postID,
    this.parentID, // 댓글인 경우에만 값이 있음
    required this.nickname,
    required this.userHandle,
    required this.userType,
    this.profileImg,
    required this.content,
    required this.type,
    this.media,
    required this.likes,
    required this.comments, // 실제로는 DB에서 COUNT 쿼리로 계산
    required this.shares,
    required this.views,
    required this.timestamp,
    required this.isLiked,
    required this.isRetweeted,
  });

  // 댓글인지 확인하는 getter
  bool get isReply => parentID != null;

  // 루트 포스트인지 확인하는 getter
  bool get isRootPost => parentID == null;

  // PostCard 호환성을 위한 userAvatar getter
  String get userAvatar => profileImg ?? '';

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
      postID: json['postID'] ?? json['hash'] ?? '',
      parentID: json['parentID'], // 댓글인 경우에만 값이 있음
      nickname: json['nickname'] ?? '',
      userHandle: json['userHandle'] ?? '',
      userType: json['userType'] ?? '',
      profileImg: json['profileImg'] ?? '',
      content: json['content'] ?? '',
      type: json['type'] ?? '',
      media: mediaList,
      likes: json['likes'] ?? 0,
      comments: json['comments'] ?? 0, // 캐시된 댓글 개수
      shares: json['shares'] ?? 0,
      views: json['views'] ?? 0,
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
      isLiked: json['isLiked'] ?? false,
      isRetweeted: json['isRetweeted'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'postID': postID,
      'parentID': parentID,
      'nickname': nickname,
      'userHandle': userHandle,
      'userType': userType,
      'profileImg': profileImg,
      'content': content,
      'type': type,
      'media': media?.map((m) => m.toJson()).toList(),
      'likes': likes,
      'comments': comments, // 캐시된 댓글 개수
      'shares': shares,
      'views': views,
      'timestamp': timestamp.toIso8601String(),
      'isLiked': isLiked,
      'isRetweeted': isRetweeted,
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
