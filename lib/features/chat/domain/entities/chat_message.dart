enum ChatMessageType {
  text,
  image,
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderEmail,
    required this.text,
    required this.createdAt,
    this.type = ChatMessageType.text,
    this.imageUrl,
  });

  final String id;
  final String senderId;
  final String senderEmail;
  final String text;
  final DateTime createdAt;
  final ChatMessageType type;
  final String? imageUrl;
}
