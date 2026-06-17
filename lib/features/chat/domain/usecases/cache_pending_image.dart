import 'dart:typed_data';

import '../../../auth/domain/entities/app_user.dart';
import '../entities/local_pending_image.dart';
import '../repositories/chat_local_repository.dart';

class CachePendingImage {
  const CachePendingImage(this._repository);

  final ChatLocalRepository _repository;

  Future<LocalPendingImage> call({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  }) {
    return _repository.cachePendingImage(
      roomId: roomId,
      imageBytes: imageBytes,
      fileName: fileName,
      contentType: contentType,
      sender: sender,
    );
  }
}
