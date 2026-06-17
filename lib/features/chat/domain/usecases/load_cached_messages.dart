import '../entities/chat_message.dart';
import '../repositories/chat_local_repository.dart';

class LoadCachedMessages {
  const LoadCachedMessages(this._repository);

  final ChatLocalRepository _repository;

  Future<List<ChatMessage>> call(String roomId) {
    return _repository.loadCachedMessages(roomId);
  }
}
