class Post {
  final String id;
  final String username;
  final String userHandle;
  final String userAvatar;
  final String content;
  final String? imageUrl;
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
    this.imageUrl,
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
    return Post(
      id: json['id'] ?? '',
      username: json['username'] ?? '',
      userHandle: json['userHandle'] ?? '',
      userAvatar: json['userAvatar'] ?? '',
      content: json['content'] ?? '',
      imageUrl: json['imageUrl'],
      likes: json['likes'] ?? 0,
      comments: json['comments'] ?? 0,
      shares: json['shares'] ?? 0,
      views: json['views'] ?? 0,
      timestamp: DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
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
      'imageUrl': imageUrl,
      'likes': likes,
      'comments': comments,
      'shares': shares,
      'views': views,
      'timestamp': timestamp.toIso8601String(),
      'isLiked': isLiked,
    };
  }
} 