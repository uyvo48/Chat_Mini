import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'features/auth/domain/entities/app_user.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/domain/usecases/listen_auth_state.dart';
import 'features/auth/domain/usecases/sign_in.dart';
import 'features/auth/domain/usecases/sign_out.dart';
import 'features/auth/domain/usecases/sign_up.dart';
import 'features/auth/presentation/auth_gate.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/chat/domain/repositories/chat_repository.dart';
import 'features/chat/domain/usecases/cache_messages.dart';
import 'features/chat/domain/usecases/cache_pending_image.dart';
import 'features/chat/domain/usecases/create_room.dart';
import 'features/chat/domain/usecases/load_cached_messages.dart';
import 'features/chat/domain/usecases/listen_messages.dart';
import 'features/chat/domain/usecases/listen_rooms.dart';
import 'features/chat/domain/usecases/load_pending_images.dart';
import 'features/chat/domain/usecases/remove_pending_image.dart';
import 'features/chat/domain/usecases/send_image_message.dart';
import 'features/chat/domain/usecases/send_message.dart';
import 'features/chat/presentation/bloc/chat_rooms_bloc.dart';
import 'firebase_options.dart';
import 'injection_container.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await AppInjection.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    this.authStateChanges,
  });

  final Stream<AppUser?>? authStateChanges;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: sl()),
        RepositoryProvider<ListenAuthState>.value(value: sl()),
        RepositoryProvider<SignIn>.value(value: sl()),
        RepositoryProvider<SignUp>.value(value: sl()),
        RepositoryProvider<SignOut>.value(value: sl()),
        RepositoryProvider<ChatRepository>.value(value: sl()),
        RepositoryProvider<ListenRooms>.value(value: sl()),
        RepositoryProvider<CreateRoom>.value(value: sl()),
        RepositoryProvider<ListenMessages>.value(value: sl()),
        RepositoryProvider<SendMessage>.value(value: sl()),
        RepositoryProvider<SendImageMessage>.value(value: sl()),
        RepositoryProvider<CacheMessages>.value(value: sl()),
        RepositoryProvider<LoadCachedMessages>.value(value: sl()),
        RepositoryProvider<CachePendingImage>.value(value: sl()),
        RepositoryProvider<LoadPendingImages>.value(value: sl()),
        RepositoryProvider<RemovePendingImage>.value(value: sl()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => sl<AuthBloc>(),
          ),
          BlocProvider(
            create: (_) => sl<ChatRoomsBloc>(),
          ),
        ],
        child: MaterialApp(
          title: 'Chat Mini',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1565C0),
              brightness: Brightness.light,
            ),
            inputDecorationTheme: const InputDecorationTheme(
              border: OutlineInputBorder(),
            ),
            useMaterial3: true,
          ),
          home: AuthGate(authStateChanges: authStateChanges),
        ),
      ),
    );
  }
}
