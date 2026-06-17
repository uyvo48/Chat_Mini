import '../../domain/entities/chat_room.dart';

enum ChatRoomsStatus {
  initial,
  loading,
  success,
  failure,
}

class ChatRoomsState {
  const ChatRoomsState({
    this.status = ChatRoomsStatus.initial,
    this.rooms = const [],
    this.isCreating = false,
    this.errorMessage,
  });

  final ChatRoomsStatus status;
  final List<ChatRoom> rooms;
  final bool isCreating;
  final String? errorMessage;

  bool get isLoading => status == ChatRoomsStatus.loading;

  ChatRoomsState copyWith({
    ChatRoomsStatus? status,
    List<ChatRoom>? rooms,
    bool? isCreating,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return ChatRoomsState(
      status: status ?? this.status,
      rooms: rooms ?? this.rooms,
      isCreating: isCreating ?? this.isCreating,
      errorMessage:
          clearErrorMessage ? null : errorMessage ?? this.errorMessage,
    );
  }
}
