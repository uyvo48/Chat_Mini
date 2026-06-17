import 'dart:typed_data';

import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/local_pending_image.dart';
import '../../domain/repositories/chat_local_repository.dart';
import '../datasources/chat_local_data_source.dart';
import '../models/chat_message_model.dart';

class ChatLocalRepositoryImpl implements ChatLocalRepository {
  const ChatLocalRepositoryImpl(this._localDataSource);

  final ChatLocalDataSource _localDataSource;

  @override
  Future<void> cacheMessages({
    required String roomId,
    required List<ChatMessage> messages,
  }) {
    return _localDataSource.cacheMessages(
      roomId: roomId,
      messages: messages.map(ChatMessageModel.fromEntity).toList(),
    );
  }

  @override
  Future<List<ChatMessage>> loadCachedMessages(String roomId) async {
    final messages = await _localDataSource.loadCachedMessages(roomId);
    return messages.map((message) => message.toEntity()).toList();
  }

  @override
  Future<LocalPendingImage> cachePendingImage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  }) async {
    final image = await _localDataSource.cachePendingImage(
      roomId: roomId,
      imageBytes: imageBytes,
      fileName: fileName,
      contentType: contentType,
      sender: sender,
    );
    return image.toEntity();
  }

  @override
  Future<List<LocalPendingImage>> loadPendingImages(String roomId) async {
    final images = await _localDataSource.loadPendingImages(roomId);
    return images.map((image) => image.toEntity()).toList();
  }

  @override
  Future<void> removePendingImage(String pendingImageId) {
    return _localDataSource.removePendingImage(pendingImageId);
  }
}
