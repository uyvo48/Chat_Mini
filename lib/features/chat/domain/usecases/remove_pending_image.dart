import '../repositories/chat_local_repository.dart';

class RemovePendingImage {
  const RemovePendingImage(this._repository);

  final ChatLocalRepository _repository;

  Future<void> call(String pendingImageId) {
    return _repository.removePendingImage(pendingImageId);
  }
}
