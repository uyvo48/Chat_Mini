import '../entities/chat_message.dart';
import '../repositories/chat_local_repository.dart';

class CacheMessages {
  const CacheMessages(this._repository);

  final ChatLocalRepository _repository;

  Future<void> call({
    required String roomId,
    required List<ChatMessage> messages,
  }) {
    return _repository.cacheMessages(
      roomId: roomId,
      messages: messages,
    );
  }
}
