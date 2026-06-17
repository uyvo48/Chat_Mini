import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/chat_room.dart';

class ChatRoomModel {
  const ChatRoomModel({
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

  factory ChatRoomModel.fromSnapshot(
    QueryDocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];

    return ChatRoomModel(
      id: snapshot.id,
      name: data['name'] as String? ?? 'Phong chat',
      createdBy: data['createdBy'] as String? ?? '',
      createdByEmail: data['createdByEmail'] as String? ?? '',
      createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
      updatedAt: updatedAt is Timestamp ? updatedAt.toDate() : DateTime.now(),
      lastMessage: data['lastMessage'] as String?,
      lastSenderEmail: data['lastSenderEmail'] as String?,
      lastMessageType: data['lastMessageType'] as String? ?? 'text',
      messageCount: data['messageCount'] as int? ?? 0,
    );
  }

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

  ChatRoom toEntity() {
    return ChatRoom(
      id: id,
      name: name,
      createdBy: createdBy,
      createdByEmail: createdByEmail,
      createdAt: createdAt,
      updatedAt: updatedAt,
      lastMessage: lastMessage,
      lastSenderEmail: lastSenderEmail,
      lastMessageType: lastMessageType,
      messageCount: messageCount,
    );
  }
}
