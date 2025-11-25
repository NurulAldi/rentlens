class Message {
  final String id;
  final String conversationId;
  final String senderId;
  final String content;
  final String messageType; // 'text', 'image', 'document'
  final String? attachmentUrl;
  final bool isRead;
  final DateTime createdAt;

  // Additional fields for UI (not from database)
  final String? senderName;
  final String? senderImage;

  const Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    this.messageType = 'text',
    this.attachmentUrl,
    this.isRead = false,
    required this.createdAt,
    this.senderName,
    this.senderImage,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      senderId: json['sender_id'] as String,
      content: json['content'] as String,
      messageType: json['message_type'] as String? ?? 'text',
      attachmentUrl: json['attachment_url'] as String?,
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      senderName: json['sender_name'] as String?,
      senderImage: json['sender_image'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'conversation_id': conversationId,
      'sender_id': senderId,
      'content': content,
      'message_type': messageType,
      'attachment_url': attachmentUrl,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Message copyWith({bool? isRead}) {
    return Message(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      content: content,
      messageType: messageType,
      attachmentUrl: attachmentUrl,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      senderName: senderName,
      senderImage: senderImage,
    );
  }
}
