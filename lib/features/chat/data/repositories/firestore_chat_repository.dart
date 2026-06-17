import 'dart:typed_data';

import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/chat_room.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_remote_data_source.dart';

class FirestoreChatRepository implements ChatRepository {
  const FirestoreChatRepository(this._remoteDataSource);

  final ChatRemoteDataSource _remoteDataSource;

  @override
  Stream<List<ChatRoom>> listenRooms() {
    return _remoteDataSource.listenRooms().map((rooms) {
      return rooms.map((room) => room.toEntity()).toList();
    });
  }

  @override
  Stream<List<ChatMessage>> listenMessages(String roomId) {
    return _remoteDataSource.listenMessages(roomId).map((messages) {
      return messages.map((message) => message.toEntity()).toList();
    });
  }

  @override
  Future<void> createRoom({
    required String name,
    required AppUser creator,
  }) {
    return _remoteDataSource.createRoom(
      name: name,
      creator: creator,
    );
  }

  @override
  Future<void> sendMessage({
    required String roomId,
    required String text,
    required AppUser sender,
  }) {
    return _remoteDataSource.sendMessage(
      roomId: roomId,
      text: text,
      sender: sender,
    );
  }

  @override
  Future<void> sendImageMessage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  }) {
    return _remoteDataSource.sendImageMessage(
      roomId: roomId,
      imageBytes: imageBytes,
      fileName: fileName,
      contentType: contentType,
      sender: sender,
    );
  }
}
