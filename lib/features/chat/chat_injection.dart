import 'package:get_it/get_it.dart';

import 'data/datasources/chat_local_data_source.dart';
import 'data/datasources/chat_remote_data_source.dart';
import 'data/datasources/cloudinary_image_data_source.dart';
import 'data/repositories/chat_local_repository_impl.dart';
import 'data/repositories/firestore_chat_repository.dart';
import 'domain/repositories/chat_local_repository.dart';
import 'domain/repositories/chat_repository.dart';
import 'domain/usecases/cache_messages.dart';
import 'domain/usecases/cache_pending_image.dart';
import 'domain/usecases/create_room.dart';
import 'domain/usecases/load_cached_messages.dart';
import 'domain/usecases/listen_messages.dart';
import 'domain/usecases/listen_rooms.dart';
import 'domain/usecases/load_pending_images.dart';
import 'domain/usecases/remove_pending_image.dart';
import 'domain/usecases/send_image_message.dart';
import 'domain/usecases/send_message.dart';
import 'presentation/bloc/chat_bloc.dart';
import 'presentation/bloc/chat_rooms_bloc.dart';

class ChatInjection {
  const ChatInjection._();

  static void register(
    GetIt sl, {
    ChatRepository? chatRepository,
    ChatLocalRepository? chatLocalRepository,
  }) {
    if (chatRepository != null) {
      sl.registerLazySingleton<ChatRepository>(() => chatRepository);
    } else {
      sl.registerLazySingleton<ImageUploadDataSource>(
        () => CloudinaryImageDataSource(
          cloudName: const String.fromEnvironment(
            'CLOUDINARY_CLOUD_NAME',
            defaultValue: 'dps61gjk5',
          ),
          uploadPreset: const String.fromEnvironment(
            'CLOUDINARY_UPLOAD_PRESET',
            defaultValue: 'Image_chat_mini',
          ),
        ),
      );
      sl.registerLazySingleton<ChatRemoteDataSource>(
        () => FirestoreChatRemoteDataSource(sl(), sl()),
      );
      sl.registerLazySingleton<ChatRepository>(
        () => FirestoreChatRepository(sl()),
      );
    }

    if (chatLocalRepository != null) {
      sl.registerLazySingleton<ChatLocalRepository>(() => chatLocalRepository);
    } else {
      sl.registerLazySingleton<ChatLocalDataSource>(
        FileChatLocalDataSource.new,
      );
      sl.registerLazySingleton<ChatLocalRepository>(
        () => ChatLocalRepositoryImpl(sl()),
      );
    }

    sl.registerLazySingleton(() => ListenRooms(sl()));
    sl.registerLazySingleton(() => CreateRoom(sl()));
    sl.registerLazySingleton(() => ListenMessages(sl()));
    sl.registerLazySingleton(() => SendMessage(sl()));
    sl.registerLazySingleton(() => SendImageMessage(sl()));
    sl.registerLazySingleton(() => CacheMessages(sl()));
    sl.registerLazySingleton(() => LoadCachedMessages(sl()));
    sl.registerLazySingleton(() => CachePendingImage(sl()));
    sl.registerLazySingleton(() => LoadPendingImages(sl()));
    sl.registerLazySingleton(() => RemovePendingImage(sl()));
    sl.registerFactory(
      () => ChatRoomsBloc(
        listenRooms: sl(),
        createRoom: sl(),
      ),
    );
    sl.registerFactory(
      () => ChatBloc(
        listenMessages: sl(),
        sendMessage: sl(),
        sendImageMessage: sl(),
        cacheMessages: sl(),
        loadCachedMessages: sl(),
        cachePendingImage: sl(),
        loadPendingImages: sl(),
        removePendingImage: sl(),
      ),
    );
  }
}
