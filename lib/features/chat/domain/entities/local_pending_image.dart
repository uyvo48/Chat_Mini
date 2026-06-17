class LocalPendingImage {
  const LocalPendingImage({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderEmail,
    required this.filePath,
    required this.fileName,
    required this.contentType,
    required this.createdAt,
  });

  final String id;
  final String roomId;
  final String senderId;
  final String senderEmail;
  final String filePath;
  final String fileName;
  final String contentType;
  final DateTime createdAt;
}
