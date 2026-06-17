import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/chat_message.dart';

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderEmail,
    required this.text,
    required this.createdAt,
    required this.type,
    this.imageUrl,
  });

  factory ChatMessageModel.fromSnapshot(
    QueryDocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    final createdAt = data['createdAt'];

    return ChatMessageModel(
      id: snapshot.id,
      senderId: data['senderId'] as String? ?? '',
      senderEmail: data['senderEmail'] as String? ?? 'Unknown',
      text: data['text'] as String? ?? '',
      createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
      type: _typeFromValue(data['type'] as String?),
      imageUrl: data['imageUrl'] as String?,
    );
  }

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] as String? ?? '',
      senderId: json['senderId'] as String? ?? '',
      senderEmail: json['senderEmail'] as String? ?? 'Unknown',
      text: json['text'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      type: _typeFromValue(json['type'] as String?),
      imageUrl: json['imageUrl'] as String?,
    );
  }

  factory ChatMessageModel.fromEntity(ChatMessage message) {
    return ChatMessageModel(
      id: message.id,
      senderId: message.senderId,
      senderEmail: message.senderEmail,
      text: message.text,
      createdAt: message.createdAt,
      type: message.type,
      imageUrl: message.imageUrl,
    );
  }

  final String id;
  final String senderId;
  final String senderEmail;
  final String text;
  final DateTime createdAt;
  final ChatMessageType type;
  final String? imageUrl;

  ChatMessage toEntity() {
    return ChatMessage(
      id: id,
      senderId: senderId,
      senderEmail: senderEmail,
      text: text,
      createdAt: createdAt,
      type: type,
      imageUrl: imageUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'senderId': senderId,
      'senderEmail': senderEmail,
      'text': text,
      'createdAt': createdAt.toIso8601String(),
      'type': _typeValue(type),
      'imageUrl': imageUrl,
    };
  }

  static ChatMessageType _typeFromValue(String? value) {
    switch (value) {
      case 'image':
        return ChatMessageType.image;
      case 'text':
      default:
        return ChatMessageType.text;
    }
  }

  static String _typeValue(ChatMessageType type) {
    switch (type) {
      case ChatMessageType.image:
        return 'image';
      case ChatMessageType.text:
        return 'text';
    }
  }
}
