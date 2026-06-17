import '../../../auth/domain/entities/app_user.dart';
import '../repositories/chat_repository.dart';

class CreateRoom {
  const CreateRoom(this._repository);

  final ChatRepository _repository;

  Future<void> call({
    required String name,
    required AppUser creator,
  }) {
    return _repository.createRoom(
      name: name,
      creator: creator,
    );
  }
}
