import 'dart:typed_data';

import '../../../auth/domain/entities/app_user.dart';
import '../entities/chat_message.dart';
import '../entities/chat_room.dart';

abstract interface class ChatRepository {
  Stream<List<ChatRoom>> listenRooms();

  Stream<List<ChatMessage>> listenMessages(String roomId);

  Future<void> createRoom({
    required String name,
    required AppUser creator,
  });

  Future<void> sendMessage({
    required String roomId,
    required String text,
    required AppUser sender,
  });

  Future<void> sendImageMessage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  });
}
