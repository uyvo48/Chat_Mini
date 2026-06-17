import 'dart:typed_data';

import '../../../auth/domain/entities/app_user.dart';
import '../entities/chat_message.dart';
import '../entities/local_pending_image.dart';

abstract interface class ChatLocalRepository {
  Future<void> cacheMessages({
    required String roomId,
    required List<ChatMessage> messages,
  });

  Future<List<ChatMessage>> loadCachedMessages(String roomId);

  Future<LocalPendingImage> cachePendingImage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  });

  Future<List<LocalPendingImage>> loadPendingImages(String roomId);

  Future<void> removePendingImage(String pendingImageId);
}
