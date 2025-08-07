class CommunityPost {
  final String id;
  final int? categoryId;
  final String? categoryTitle;
  final String? authorHandle;
  final String? authorNickname;
  final String title;
  final String content;
  final bool? isAnonymous;
  final int? viewCount;
  final int? sympathyCount;
  final int? commentCount;
  final int? unknownCount;
  final bool? isNotice;
  final bool? isPinned;
  final String? status;
  final String? createdAt;
  final String? updatedAt;
  final String? timeAgo;
  final bool? isBookmarked;
  final List<String>? userReactions;

  CommunityPost({
    required this.id,
    this.categoryId,
    this.categoryTitle,
    this.authorHandle,
    this.authorNickname,
    required this.title,
    required this.content,
    this.isAnonymous,
    this.viewCount,
    this.sympathyCount,
    this.commentCount,
    this.unknownCount,
    this.isNotice,
    this.isPinned,
    this.status,
    this.createdAt,
    this.updatedAt,
    this.timeAgo,
    this.isBookmarked,
    this.userReactions,
  });

  factory CommunityPost.fromJson(Map<String, dynamic> json) {
    return CommunityPost(
      id: json['id']?.toString() ?? '',
      categoryId: json['categoryId'],
      categoryTitle: json['categoryTitle'],
      authorHandle: json['authorHandle'],
      authorNickname: json['authorNickname'],
      title: json['title'] ?? '',
      content: json['content'] ?? '',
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
      userReactions: json['userReactions'] != null
          ? List<String>.from(json['userReactions'])
          : null,
    );
  }
}
