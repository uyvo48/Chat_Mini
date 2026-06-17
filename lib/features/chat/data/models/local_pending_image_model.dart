import '../../domain/entities/local_pending_image.dart';

class LocalPendingImageModel {
  const LocalPendingImageModel({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderEmail,
    required this.filePath,
    required this.fileName,
    required this.contentType,
    required this.createdAt,
  });

  factory LocalPendingImageModel.fromJson(Map<String, dynamic> json) {
    return LocalPendingImageModel(
      id: json['id'] as String,
      roomId: json['roomId'] as String,
      senderId: json['senderId'] as String,
      senderEmail: json['senderEmail'] as String,
      filePath: json['filePath'] as String,
      fileName: json['fileName'] as String,
      contentType: json['contentType'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  factory LocalPendingImageModel.fromEntity(LocalPendingImage image) {
    return LocalPendingImageModel(
      id: image.id,
      roomId: image.roomId,
      senderId: image.senderId,
      senderEmail: image.senderEmail,
      filePath: image.filePath,
      fileName: image.fileName,
      contentType: image.contentType,
      createdAt: image.createdAt,
    );
  }

  final String id;
  final String roomId;
  final String senderId;
  final String senderEmail;
  final String filePath;
  final String fileName;
  final String contentType;
  final DateTime createdAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'roomId': roomId,
      'senderId': senderId,
      'senderEmail': senderEmail,
      'filePath': filePath,
      'fileName': fileName,
      'contentType': contentType,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  LocalPendingImage toEntity() {
    return LocalPendingImage(
      id: id,
      roomId: roomId,
      senderId: senderId,
      senderEmail: senderEmail,
      filePath: filePath,
      fileName: fileName,
      contentType: contentType,
      createdAt: createdAt,
    );
  }
}
