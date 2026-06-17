import '../entities/chat_room.dart';
import '../repositories/chat_repository.dart';

class ListenRooms {
  const ListenRooms(this._repository);

  final ChatRepository _repository;

  Stream<List<ChatRoom>> call() => _repository.listenRooms();
}
