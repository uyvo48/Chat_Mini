import 'package:get_it/get_it.dart';

import 'data/datasources/auth_remote_data_source.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'domain/repositories/auth_repository.dart';
import 'domain/usecases/listen_auth_state.dart';
import 'domain/usecases/sign_in.dart';
import 'domain/usecases/sign_out.dart';
import 'domain/usecases/sign_up.dart';
import 'presentation/bloc/auth_bloc.dart';

class AuthInjection {
  const AuthInjection._();

  static void register(
    GetIt sl, {
    AuthRepository? authRepository,
  }) {
    if (authRepository != null) {
      sl.registerLazySingleton<AuthRepository>(() => authRepository);
    } else {
      sl.registerLazySingleton<AuthRemoteDataSource>(
        () => FirebaseAuthRemoteDataSource(sl()),
      );
      sl.registerLazySingleton<AuthRepository>(
        () => FirebaseAuthRepository(sl()),
      );
    }

    sl.registerLazySingleton(() => ListenAuthState(sl()));
    sl.registerLazySingleton(() => SignIn(sl()));
    sl.registerLazySingleton(() => SignUp(sl()));
    sl.registerLazySingleton(() => SignOut(sl()));
    sl.registerFactory(
      () => AuthBloc(
        signIn: sl(),
        signUp: sl(),
        signOut: sl(),
      ),
    );
  }
}
