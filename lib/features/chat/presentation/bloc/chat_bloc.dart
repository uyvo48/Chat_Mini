import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/usecases/cache_messages.dart';
import '../../domain/usecases/cache_pending_image.dart';
import '../../domain/usecases/load_cached_messages.dart';
import '../../domain/usecases/listen_messages.dart';
import '../../domain/usecases/load_pending_images.dart';
import '../../domain/usecases/remove_pending_image.dart';
import '../../domain/usecases/send_image_message.dart';
import '../../domain/usecases/send_message.dart';
import 'chat_event.dart';
import 'chat_state.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  ChatBloc({
    required ListenMessages listenMessages,
    required SendMessage sendMessage,
    required SendImageMessage sendImageMessage,
    required CacheMessages cacheMessages,
    required LoadCachedMessages loadCachedMessages,
    required CachePendingImage cachePendingImage,
    required LoadPendingImages loadPendingImages,
    required RemovePendingImage removePendingImage,
  })  : _listenMessages = listenMessages,
        _sendMessage = sendMessage,
        _sendImageMessage = sendImageMessage,
        _cacheMessages = cacheMessages,
        _loadCachedMessages = loadCachedMessages,
        _cachePendingImage = cachePendingImage,
        _loadPendingImages = loadPendingImages,
        _removePendingImage = removePendingImage,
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
  final CacheMessages _cacheMessages;
  final LoadCachedMessages _loadCachedMessages;
  final CachePendingImage _cachePendingImage;
  final LoadPendingImages _loadPendingImages;
  final RemovePendingImage _removePendingImage;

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
    try {
      final cachedMessages = await _loadCachedMessages(event.roomId);
      final pendingImages = await _loadPendingImages(event.roomId);
      emit(
        state.copyWith(
          status:
              cachedMessages.isEmpty ? ChatStatus.loading : ChatStatus.success,
          messages: cachedMessages,
          pendingImages: pendingImages,
          clearErrorMessage: true,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          errorMessage: 'Khong the tai anh dang cho gui tu local.',
        ),
      );
    }

    _messagesSubscription = _listenMessages(event.roomId).listen(
      (messages) {
        add(ChatMessagesUpdated(roomId: event.roomId, messages: messages));
      },
      onError: (error) {
        add(ChatFailureReceived('Khong the tai tin nhan: $error'));
      },
    );
  }

  Future<void> _onMessagesUpdated(
    ChatMessagesUpdated event,
    Emitter<ChatState> emit,
  ) async {
    emit(
      state.copyWith(
        status: ChatStatus.success,
        messages: event.messages,
        clearErrorMessage: true,
      ),
    );

    try {
      await _cacheMessages(
        roomId: event.roomId,
        messages: event.messages,
      );
    } catch (_) {}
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

    String? pendingImageId;
    try {
      final pendingImage = await _cachePendingImage(
        roomId: event.roomId,
        imageBytes: event.imageBytes,
        fileName: event.fileName,
        contentType: event.contentType,
        sender: event.sender,
      );
      pendingImageId = pendingImage.id;

      emit(
        state.copyWith(
          isSending: true,
          pendingImages: [pendingImage, ...state.pendingImages],
          uploadingPendingImageIds: [
            pendingImage.id,
            ...state.uploadingPendingImageIds,
          ],
          clearErrorMessage: true,
        ),
      );

      await _sendImageMessage(
        roomId: event.roomId,
        imageBytes: event.imageBytes,
        fileName: event.fileName,
        contentType: event.contentType,
        sender: event.sender,
      );
      await _removePendingImage(pendingImage.id);
      emit(
        state.copyWith(
          isSending: false,
          pendingImages: state.pendingImages
              .where((image) => image.id != pendingImage.id)
              .toList(),
          uploadingPendingImageIds: state.uploadingPendingImageIds
              .where((id) => id != pendingImage.id)
              .toList(),
          clearErrorMessage: true,
        ),
      );
    } on AppException catch (error) {
      emit(
        state.copyWith(
          isSending: false,
          status: ChatStatus.failure,
          errorMessage: error.message,
          uploadingPendingImageIds: _removeUploadingId(
              state.uploadingPendingImageIds, pendingImageId),
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isSending: false,
          status: ChatStatus.failure,
          errorMessage: 'Da co loi xay ra. Vui long thu lai.',
          uploadingPendingImageIds: _removeUploadingId(
              state.uploadingPendingImageIds, pendingImageId),
        ),
      );
    }
  }

  List<String> _removeUploadingId(List<String> ids, String? idToRemove) {
    if (idToRemove == null) {
      return ids;
    }
    return ids.where((id) => id != idToRemove).toList();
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
