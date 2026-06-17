import '../entities/local_pending_image.dart';
import '../repositories/chat_local_repository.dart';

class LoadPendingImages {
  const LoadPendingImages(this._repository);

  final ChatLocalRepository _repository;

  Future<List<LocalPendingImage>> call(String roomId) {
    return _repository.loadPendingImages(roomId);
  }
}
