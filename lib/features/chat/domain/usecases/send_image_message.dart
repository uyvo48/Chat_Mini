import 'dart:typed_data';

import '../../../auth/domain/entities/app_user.dart';
import '../repositories/chat_repository.dart';

class SendImageMessage {
  const SendImageMessage(this._repository);

  final ChatRepository _repository;

  Future<void> call({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
    required AppUser sender,
  }) {
    return _repository.sendImageMessage(
      roomId: roomId,
      imageBytes: imageBytes,
      fileName: fileName,
      contentType: contentType,
      sender: sender,
    );
  }
}
