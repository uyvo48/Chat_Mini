import 'dart:typed_data';

import '../../domain/entities/chat_message.dart';

enum ChatStatus {
  initial,
  loading,
  success,
  failure,
}

class ChatState {
  const ChatState({
    this.status = ChatStatus.initial,
    this.messages = const [],
    this.pendingImage,
    this.isSending = false,
    this.errorMessage,
  });

  final ChatStatus status;
  final List<ChatMessage> messages;
  final PendingImageMessage? pendingImage;
  final bool isSending;
  final String? errorMessage;

  bool get isLoading => status == ChatStatus.loading;
  bool get hasFailure => status == ChatStatus.failure;

  ChatState copyWith({
    ChatStatus? status,
    List<ChatMessage>? messages,
    PendingImageMessage? pendingImage,
    bool? isSending,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool clearPendingImage = false,
  }) {
    return ChatState(
      status: status ?? this.status,
      messages: messages ?? this.messages,
      pendingImage:
          clearPendingImage ? null : pendingImage ?? this.pendingImage,
      isSending: isSending ?? this.isSending,
      errorMessage:
          clearErrorMessage ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class PendingImageMessage {
  const PendingImageMessage({
    required this.bytes,
    required this.fileName,
  });

  final Uint8List bytes;
  final String fileName;
}
