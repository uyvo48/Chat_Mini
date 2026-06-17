import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/chat_room.dart';
import '../bloc/chat_bloc.dart';
import '../bloc/chat_event.dart';
import '../bloc/chat_state.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input.dart';
import '../widgets/pending_image_bubble.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.room,
    required this.currentUser,
  });

  final ChatRoom room;
  final AppUser currentUser;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  @override
  void initState() {
    super.initState();
    context.read<ChatBloc>().add(ChatStarted(widget.room.id));
  }

  void _sendMessage(String text) {
    context.read<ChatBloc>().add(
          ChatMessageSendRequested(
            roomId: widget.room.id,
            text: text,
            sender: widget.currentUser,
          ),
        );
  }

  Future<void> _sendImage(XFile image) async {
    final imageBytes = await image.readAsBytes();
    if (!mounted) {
      return;
    }

    context.read<ChatBloc>().add(
          ChatImageSendRequested(
            roomId: widget.room.id,
            imageBytes: imageBytes,
            fileName: image.name,
            contentType: _contentTypeFromName(image.name),
            sender: widget.currentUser,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ChatBloc, ChatState>(
      listenWhen: (previous, current) {
        return previous.errorMessage != current.errorMessage &&
            current.errorMessage != null;
      },
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              state.errorMessage ?? 'Da co loi xay ra. Vui long thu lai.',
            ),
          ),
        );
        context.read<ChatBloc>().add(const ChatErrorCleared());
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.room.name),
        ),
        body: Column(
          children: [
            Expanded(
              child: BlocBuilder<ChatBloc, ChatState>(
                builder: (context, state) {
                  final pendingImages = state.pendingImages;
                  final hasPendingImages = pendingImages.isNotEmpty;

                  if (state.isLoading &&
                      state.messages.isEmpty &&
                      !hasPendingImages) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state.messages.isEmpty && !hasPendingImages) {
                    return const Center(
                      child: Text(
                        'Chua co tin nhan nao. Hay bat dau cuoc tro chuyen.',
                      ),
                    );
                  }

                  return ListView.separated(
                    reverse: true,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    itemCount: state.messages.length + pendingImages.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      if (index < pendingImages.length) {
                        final pendingImage = pendingImages[index];
                        return PendingImageBubble(
                          filePath: pendingImage.filePath,
                          isUploading: state.uploadingPendingImageIds
                              .contains(pendingImage.id),
                        );
                      }

                      final messageIndex = index - pendingImages.length;
                      final message = state.messages[messageIndex];
                      return MessageBubble(
                        message: message,
                        isMine: message.senderId == widget.currentUser.id,
                      );
                    },
                  );
                },
              ),
            ),
            BlocBuilder<ChatBloc, ChatState>(
              buildWhen: (previous, current) {
                return previous.isSending != current.isSending;
              },
              builder: (context, state) {
                return MessageInput(
                  isSending: state.isSending,
                  onSend: _sendMessage,
                  onImagePicked: _sendImage,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _contentTypeFromName(String fileName) {
    final lowerName = fileName.toLowerCase();
    if (lowerName.endsWith('.png')) {
      return 'image/png';
    }
    if (lowerName.endsWith('.webp')) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }
}
