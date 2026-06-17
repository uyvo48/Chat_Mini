import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';

import 'features/auth/auth_injection.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/chat/chat_injection.dart';
import 'features/chat/domain/repositories/chat_local_repository.dart';
import 'features/chat/domain/repositories/chat_repository.dart';

final sl = GetIt.instance;

class AppInjection {
  const AppInjection._();

  static Future<void> init({
    AuthRepository? authRepository,
    ChatRepository? chatRepository,
    ChatLocalRepository? chatLocalRepository,
  }) async {
    await sl.reset();

    _registerExternalDependencies();

    AuthInjection.register(
      sl,
      authRepository: authRepository,
    );
    ChatInjection.register(
      sl,
      chatRepository: chatRepository,
      chatLocalRepository: chatLocalRepository,
    );
  }

  static void _registerExternalDependencies() {
    sl.registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance);
    sl.registerLazySingleton<FirebaseFirestore>(
      () => FirebaseFirestore.instance,
    );
  }
}
