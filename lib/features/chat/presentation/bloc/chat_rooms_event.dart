import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/chat_room.dart';

sealed class ChatRoomsEvent {
  const ChatRoomsEvent();
}

class ChatRoomsStarted extends ChatRoomsEvent {
  const ChatRoomsStarted();
}

class ChatRoomsUpdated extends ChatRoomsEvent {
  const ChatRoomsUpdated(this.rooms);

  final List<ChatRoom> rooms;
}

class ChatRoomCreateRequested extends ChatRoomsEvent {
  const ChatRoomCreateRequested({
    required this.name,
    required this.creator,
  });

  final String name;
  final AppUser creator;
}

class ChatRoomsFailureReceived extends ChatRoomsEvent {
  const ChatRoomsFailureReceived(this.message);

  final String message;
}

class ChatRoomsErrorCleared extends ChatRoomsEvent {
  const ChatRoomsErrorCleared();
}
