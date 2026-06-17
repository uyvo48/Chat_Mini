import '../entities/chat_message.dart';
import '../repositories/chat_repository.dart';

class ListenMessages {
  const ListenMessages(this._repository);

  final ChatRepository _repository;

  Stream<List<ChatMessage>> call(String roomId) {
    return _repository.listenMessages(roomId);
  }
}
