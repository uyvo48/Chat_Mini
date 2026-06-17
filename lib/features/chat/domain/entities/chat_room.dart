class ChatRoom {
  const ChatRoom({
    required this.id,
    required this.name,
    required this.createdBy,
    required this.createdByEmail,
    required this.createdAt,
    required this.updatedAt,
    this.lastMessage,
    this.lastSenderEmail,
    this.lastMessageType = 'text',
    this.messageCount = 0,
  });

  final String id;
  final String name;
  final String createdBy;
  final String createdByEmail;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? lastMessage;
  final String? lastSenderEmail;
  final String lastMessageType;
  final int messageCount;
}
