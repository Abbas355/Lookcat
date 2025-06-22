class CommunityPost {
  final String category;
  final String author;
  final String timeAgo;
  final String title;
  final String content;
  final int sympathyCount;
  final int commentCount;
  final int unknownCount; // The 'face' icon count

  CommunityPost({
    required this.category,
    required this.author,
    required this.timeAgo,
    required this.title,
    required this.content,
    required this.sympathyCount,
    required this.commentCount,
    required this.unknownCount,
  });
} 