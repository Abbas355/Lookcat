class CommunityPost {
  final int id;
  final int categoryId;
  final String categoryTitle;
  final String authorHandle;
  final String authorNickname;
  final String title;
  final String content;
  final bool isAnonymous;
  final int viewCount;
  final int sympathyCount;
  final int commentCount;
  final int unknownCount;
  final bool isNotice;
  final bool isPinned;
  final String status;
  final String createdAt;
  final String updatedAt;
  final String timeAgo;
  final bool isBookmarked;
  final List<String> userReactions;

  CommunityPost({
    required this.id,
    required this.categoryId,
    required this.categoryTitle,
    required this.authorHandle,
    required this.authorNickname,
    required this.title,
    required this.content,
    required this.isAnonymous,
    required this.viewCount,
    required this.sympathyCount,
    required this.commentCount,
    required this.unknownCount,
    required this.isNotice,
    required this.isPinned,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.timeAgo,
    required this.isBookmarked,
    required this.userReactions,
  });

  factory CommunityPost.fromJson(Map<String, dynamic> json) {
    return CommunityPost(
      id: json['id'],
      categoryId: json['categoryId'],
      categoryTitle: json['categoryTitle'],
      authorHandle: json['authorHandle'],
      authorNickname: json['authorNickname'],
      title: json['title'],
      content: json['content'],
      isAnonymous: json['isAnonymous'],
      viewCount: json['viewCount'],
      sympathyCount: json['sympathyCount'],
      commentCount: json['commentCount'],
      unknownCount: json['unknownCount'],
      isNotice: json['isNotice'],
      isPinned: json['isPinned'],
      status: json['status'],
      createdAt: json['createdAt'],
      updatedAt: json['updatedAt'],
      timeAgo: json['timeAgo'],
      isBookmarked: json['isBookmarked'],
      userReactions: List<String>.from(json['userReactions']),
    );
  }
}
