import '../../domain/entities/chat_message.dart';
import '../../domain/entities/local_pending_image.dart';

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
    this.pendingImages = const [],
    this.uploadingPendingImageIds = const [],
    this.isSending = false,
    this.errorMessage,
  });

  final ChatStatus status;
  final List<ChatMessage> messages;
  final List<LocalPendingImage> pendingImages;
  final List<String> uploadingPendingImageIds;
  final bool isSending;
  final String? errorMessage;

  bool get isLoading => status == ChatStatus.loading;
  bool get hasFailure => status == ChatStatus.failure;

  ChatState copyWith({
    ChatStatus? status,
    List<ChatMessage>? messages,
    List<LocalPendingImage>? pendingImages,
    List<String>? uploadingPendingImageIds,
    bool? isSending,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return ChatState(
      status: status ?? this.status,
      messages: messages ?? this.messages,
      pendingImages: pendingImages ?? this.pendingImages,
      uploadingPendingImageIds:
          uploadingPendingImageIds ?? this.uploadingPendingImageIds,
      isSending: isSending ?? this.isSending,
      errorMessage:
          clearErrorMessage ? null : errorMessage ?? this.errorMessage,
    );
  }
}
