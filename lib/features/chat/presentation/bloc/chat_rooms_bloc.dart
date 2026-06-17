import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/chat_room.dart';
import '../../domain/usecases/create_room.dart';
import '../../domain/usecases/listen_rooms.dart';
import 'chat_rooms_event.dart';
import 'chat_rooms_state.dart';

class ChatRoomsBloc extends Bloc<ChatRoomsEvent, ChatRoomsState> {
  ChatRoomsBloc({
    required ListenRooms listenRooms,
    required CreateRoom createRoom,
  })  : _listenRooms = listenRooms,
        _createRoom = createRoom,
        super(const ChatRoomsState()) {
    on<ChatRoomsStarted>(_onStarted);
    on<ChatRoomsUpdated>(_onRoomsUpdated);
    on<ChatRoomCreateRequested>(_onCreateRequested);
    on<ChatRoomsFailureReceived>(_onFailureReceived);
    on<ChatRoomsErrorCleared>(_onErrorCleared);
  }

  final ListenRooms _listenRooms;
  final CreateRoom _createRoom;

  StreamSubscription<List<ChatRoom>>? _roomsSubscription;

  Future<void> _onStarted(
    ChatRoomsStarted event,
    Emitter<ChatRoomsState> emit,
  ) async {
    emit(
      state.copyWith(
        status: ChatRoomsStatus.loading,
        clearErrorMessage: true,
      ),
    );

    await _roomsSubscription?.cancel();
    _roomsSubscription = _listenRooms().listen(
      (rooms) {
        add(ChatRoomsUpdated(rooms));
      },
      onError: (error) {
        add(ChatRoomsFailureReceived('Khong the tai danh sach chat: $error'));
      },
    );
  }

  void _onRoomsUpdated(
    ChatRoomsUpdated event,
    Emitter<ChatRoomsState> emit,
  ) {
    emit(
      state.copyWith(
        status: ChatRoomsStatus.success,
        rooms: event.rooms,
        clearErrorMessage: true,
      ),
    );
  }

  Future<void> _onCreateRequested(
    ChatRoomCreateRequested event,
    Emitter<ChatRoomsState> emit,
  ) async {
    if (state.isCreating) {
      return;
    }

    emit(
      state.copyWith(
        isCreating: true,
        clearErrorMessage: true,
      ),
    );

    try {
      await _createRoom(
        name: event.name,
        creator: event.creator,
      );
      emit(
        state.copyWith(
          isCreating: false,
          clearErrorMessage: true,
        ),
      );
    } on AppException catch (error) {
      emit(
        state.copyWith(
          status: ChatRoomsStatus.failure,
          isCreating: false,
          errorMessage: error.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: ChatRoomsStatus.failure,
          isCreating: false,
          errorMessage: 'Da co loi xay ra. Vui long thu lai.',
        ),
      );
    }
  }

  void _onFailureReceived(
    ChatRoomsFailureReceived event,
    Emitter<ChatRoomsState> emit,
  ) {
    emit(
      state.copyWith(
        status: ChatRoomsStatus.failure,
        errorMessage: event.message,
      ),
    );
  }

  void _onErrorCleared(
    ChatRoomsErrorCleared event,
    Emitter<ChatRoomsState> emit,
  ) {
    emit(state.copyWith(clearErrorMessage: true));
  }

  @override
  Future<void> close() async {
    await _roomsSubscription?.cancel();
    return super.close();
  }
}
