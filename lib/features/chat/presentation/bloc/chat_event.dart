import 'dart:typed_data';

import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/chat_message.dart';

sealed class ChatEvent {
  const ChatEvent();
}

class ChatStarted extends ChatEvent {
  const ChatStarted(this.roomId);

  final String roomId;
}

class ChatMessagesUpdated extends ChatEvent {
  const ChatMessagesUpdated({
    required this.roomId,
    required this.messages,
  });

  final String roomId;
  final List<ChatMessage> messages;
}

class ChatMessageSendRequested extends ChatEvent {
  const ChatMessageSendRequested({
    required this.roomId,
    required this.text,
    required this.sender,
  });

  final String roomId;
  final String text;
  final AppUser sender;
}

class ChatFailureReceived extends ChatEvent {
  const ChatFailureReceived(this.message);

  final String message;
}

class ChatImageSendRequested extends ChatEvent {
  const ChatImageSendRequested({
    required this.roomId,
    required this.imageBytes,
    required this.fileName,
    required this.contentType,
    required this.sender,
  });

  final String roomId;
  final Uint8List imageBytes;
  final String fileName;
  final String contentType;
  final AppUser sender;
}

class ChatErrorCleared extends ChatEvent {
  const ChatErrorCleared();
}
