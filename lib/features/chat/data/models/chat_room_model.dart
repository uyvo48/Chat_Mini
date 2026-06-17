import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/chat_room.dart';

class ChatRoomModel {
  const ChatRoomModel({
    required this.id,
    required this.name,
    required this.createdBy,
    required this.updatedAt,
    this.lastMessage,
  });

  factory ChatRoomModel.fromSnapshot(
    QueryDocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    final updatedAt = data['updatedAt'];

    return ChatRoomModel(
      id: snapshot.id,
      name: data['name'] as String? ?? 'Phong chat',
      createdBy: data['createdBy'] as String? ?? '',
      updatedAt: updatedAt is Timestamp ? updatedAt.toDate() : DateTime.now(),
      lastMessage: data['lastMessage'] as String?,
    );
  }

  final String id;
  final String name;
  final String createdBy;
  final DateTime updatedAt;
  final String? lastMessage;

  ChatRoom toEntity() {
    return ChatRoom(
      id: id,
      name: name,
      createdBy: createdBy,
      updatedAt: updatedAt,
      lastMessage: lastMessage,
    );
  }
}
