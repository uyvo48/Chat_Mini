import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

class ListenAuthState {
  const ListenAuthState(this._repository);

  final AuthRepository _repository;

  Stream<AppUser?> call() => _repository.authStateChanges();
}
