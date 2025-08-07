class CommunityComment {
  final String id;
  final int? postId;
  final int? parentId;
  final String? authorHandle;
  final String? authorNickname;
  final String content;
  final bool? isAnonymous;
  final int? likeCount;
  final bool? isAuthor;
  final String? status;
  final String? createdAt;
  final String? updatedAt;
  final String? timeAgo;
  final bool? isLiked;

  // 기존 필드들 (호환성 위해 유지)
  final String author;
  final String date;

  CommunityComment({
    required this.id,
    this.postId,
    this.parentId,
    this.authorHandle,
    this.authorNickname,
    required this.content,
    this.isAnonymous,
    this.likeCount,
    this.isAuthor,
    this.status,
    this.createdAt,
    this.updatedAt,
    this.timeAgo,
    this.isLiked,
    // 기존 필드들
    String? author,
    String? date,
  }) : author = author ?? authorNickname ?? '익명',
       date = date ?? timeAgo ?? '';

  factory CommunityComment.fromJson(Map<String, dynamic> json) {
    return CommunityComment(
      id: json['id']?.toString() ?? '',
      postId: json['postId'],
      parentId: json['parentId'],
      authorHandle: json['authorHandle'],
      authorNickname: json['authorNickname'],
      content: json['content'] ?? '',
      isAnonymous: json['isAnonymous'],
      likeCount: json['likeCount'],
      isAuthor: json['isAuthor'],
      status: json['status'],
      createdAt: json['createdAt'],
      updatedAt: json['updatedAt'],
      timeAgo: json['timeAgo'],
      isLiked: json['isLiked'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'postId': postId,
      'parentId': parentId,
      'authorHandle': authorHandle,
      'authorNickname': authorNickname,
      'content': content,
      'isAnonymous': isAnonymous,
      'likeCount': likeCount,
      'isAuthor': isAuthor,
      'status': status,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'timeAgo': timeAgo,
      'isLiked': isLiked,
    };
  }
}
