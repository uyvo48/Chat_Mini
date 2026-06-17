class ChatRoom {
  const ChatRoom({
    required this.id,
    required this.name,
    required this.createdBy,
    required this.updatedAt,
    this.lastMessage,
  });

  final String id;
  final String name;
  final String createdBy;
  final DateTime updatedAt;
  final String? lastMessage;
}
