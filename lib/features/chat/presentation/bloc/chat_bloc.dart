import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/usecases/send_image_message.dart';
import '../../domain/usecases/listen_messages.dart';
import '../../domain/usecases/send_message.dart';
import 'chat_event.dart';
import 'chat_state.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  ChatBloc({
    required ListenMessages listenMessages,
    required SendMessage sendMessage,
    required SendImageMessage sendImageMessage,
  })  : _listenMessages = listenMessages,
        _sendMessage = sendMessage,
        _sendImageMessage = sendImageMessage,
        super(const ChatState()) {
    on<ChatStarted>(_onStarted);
    on<ChatMessagesUpdated>(_onMessagesUpdated);
    on<ChatMessageSendRequested>(_onMessageSendRequested);
    on<ChatImageSendRequested>(_onImageSendRequested);
    on<ChatFailureReceived>(_onFailureReceived);
    on<ChatErrorCleared>(_onErrorCleared);
  }

  final ListenMessages _listenMessages;
  final SendMessage _sendMessage;
  final SendImageMessage _sendImageMessage;

  StreamSubscription<List<ChatMessage>>? _messagesSubscription;

  Future<void> _onStarted(
    ChatStarted event,
    Emitter<ChatState> emit,
  ) async {
    emit(
      state.copyWith(
        status: ChatStatus.loading,
        clearErrorMessage: true,
      ),
    );

    await _messagesSubscription?.cancel();
    _messagesSubscription = _listenMessages(event.roomId).listen(
      (messages) {
        add(ChatMessagesUpdated(messages));
      },
      onError: (error) {
        add(ChatFailureReceived('Khong the tai tin nhan: $error'));
      },
    );
  }

  void _onMessagesUpdated(
    ChatMessagesUpdated event,
    Emitter<ChatState> emit,
  ) {
    emit(
      state.copyWith(
        status: ChatStatus.success,
        messages: event.messages,
        clearErrorMessage: true,
      ),
    );
  }

  Future<void> _onMessageSendRequested(
    ChatMessageSendRequested event,
    Emitter<ChatState> emit,
  ) async {
    if (state.isSending) {
      return;
    }

    emit(
      state.copyWith(
        isSending: true,
        clearErrorMessage: true,
      ),
    );

    try {
      await _sendMessage(
        roomId: event.roomId,
        text: event.text,
        sender: event.sender,
      );
      emit(
        state.copyWith(
          isSending: false,
          clearErrorMessage: true,
        ),
      );
    } on AppException catch (error) {
      emit(
        state.copyWith(
          isSending: false,
          status: ChatStatus.failure,
          errorMessage: error.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isSending: false,
          status: ChatStatus.failure,
          errorMessage: 'Da co loi xay ra. Vui long thu lai.',
        ),
      );
    }
  }

  Future<void> _onImageSendRequested(
    ChatImageSendRequested event,
    Emitter<ChatState> emit,
  ) async {
    if (state.isSending) {
      return;
    }

    emit(
      state.copyWith(
        isSending: true,
        pendingImage: PendingImageMessage(
          bytes: event.imageBytes,
          fileName: event.fileName,
        ),
        clearErrorMessage: true,
      ),
    );

    try {
      await _sendImageMessage(
        roomId: event.roomId,
        imageBytes: event.imageBytes,
        fileName: event.fileName,
        contentType: event.contentType,
        sender: event.sender,
      );
      emit(
        state.copyWith(
          isSending: false,
          clearPendingImage: true,
          clearErrorMessage: true,
        ),
      );
    } on AppException catch (error) {
      emit(
        state.copyWith(
          isSending: false,
          status: ChatStatus.failure,
          errorMessage: error.message,
          clearPendingImage: true,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isSending: false,
          status: ChatStatus.failure,
          errorMessage: 'Da co loi xay ra. Vui long thu lai.',
          clearPendingImage: true,
        ),
      );
    }
  }

  void _onFailureReceived(
    ChatFailureReceived event,
    Emitter<ChatState> emit,
  ) {
    emit(
      state.copyWith(
        status: ChatStatus.failure,
        errorMessage: event.message,
      ),
    );
  }

  void _onErrorCleared(
    ChatErrorCleared event,
    Emitter<ChatState> emit,
  ) {
    emit(state.copyWith(clearErrorMessage: true));
  }

  @override
  Future<void> close() async {
    await _messagesSubscription?.cancel();
    return super.close();
  }
}
