class Conversation {
  final String id;
  final String participant1Id;
  final String participant2Id;
  final String? productId;
  final String? bookingId;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Additional fields for UI (not from database)
  final String? otherUserName;
  final String? otherUserImage;
  final String? productName;
  final int unreadCount;

  const Conversation({
    required this.id,
    required this.participant1Id,
    required this.participant2Id,
    this.productId,
    this.bookingId,
    this.lastMessage,
    this.lastMessageTime,
    required this.createdAt,
    required this.updatedAt,
    this.otherUserName,
    this.otherUserImage,
    this.productName,
    this.unreadCount = 0,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      id: json['id'] as String,
      participant1Id: json['participant_1_id'] as String,
      participant2Id: json['participant_2_id'] as String,
      productId: json['product_id'] as String?,
      bookingId: json['booking_id'] as String?,
      lastMessage: json['last_message'] as String?,
      lastMessageTime: json['last_message_time'] != null
          ? DateTime.parse(json['last_message_time'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      otherUserName: json['other_user_name'] as String?,
      otherUserImage: json['other_user_image'] as String?,
      productName: json['product_name'] as String?,
      unreadCount: json['unread_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'participant_1_id': participant1Id,
      'participant_2_id': participant2Id,
      'product_id': productId,
      'booking_id': bookingId,
      'last_message': lastMessage,
      'last_message_time': lastMessageTime?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Conversation copyWith({
    String? lastMessage,
    DateTime? lastMessageTime,
    DateTime? updatedAt,
    int? unreadCount,
  }) {
    return Conversation(
      id: id,
      participant1Id: participant1Id,
      participant2Id: participant2Id,
      productId: productId,
      bookingId: bookingId,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      otherUserName: otherUserName,
      otherUserImage: otherUserImage,
      productName: productName,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}
