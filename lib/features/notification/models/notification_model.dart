class NotificationModel {
  final String id;
  final String recipientHandle;
  final String senderHandle;
  final String? postId;
  final String type;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final DateTime updatedAt;

  NotificationModel({
    required this.id,
    required this.recipientHandle,
    required this.senderHandle,
    this.postId,
    required this.type,
    required this.message,
    required this.isRead,
    required this.createdAt,
    required this.updatedAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as String,
      recipientHandle: json['recipientHandle'] as String,
      senderHandle: json['senderHandle'] as String,
      postId: json['postId'] as String?,
      type: json['type'] as String,
      message: json['message'] as String,
      isRead: json['isRead'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'recipientHandle': recipientHandle,
      'senderHandle': senderHandle,
      'postId': postId,
      'type': type,
      'message': message,
      'isRead': isRead,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class NotificationConnection {
  final List<NotificationModel> notifications;
  final int totalCount;
  final bool hasNextPage;

  NotificationConnection({
    required this.notifications,
    required this.totalCount,
    required this.hasNextPage,
  });

  factory NotificationConnection.fromJson(Map<String, dynamic> json) {
    return NotificationConnection(
      notifications: (json['notifications'] as List)
          .map((notification) => NotificationModel.fromJson(notification))
          .toList(),
      totalCount: json['totalCount'] as int,
      hasNextPage: json['hasNextPage'] as bool,
    );
  }
}

class UnreadCount {
  final int count;

  UnreadCount({required this.count});

  factory UnreadCount.fromJson(Map<String, dynamic> json) {
    return UnreadCount(count: json['count'] as int);
  }
}
