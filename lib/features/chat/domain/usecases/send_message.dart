import '../../../auth/domain/entities/app_user.dart';
import '../repositories/chat_repository.dart';

class SendMessage {
  const SendMessage(this._repository);

  final ChatRepository _repository;

  Future<void> call({
    required String roomId,
    required String text,
    required AppUser sender,
  }) {
    return _repository.sendMessage(
      roomId: roomId,
      text: text,
      sender: sender,
    );
  }
}
