class CommunityComment {
  final String author;
  final String content;
  final String date;
  final bool isAuthor;

  CommunityComment({
    required this.author,
    required this.content,
    required this.date,
    this.isAuthor = false,
  });
} 