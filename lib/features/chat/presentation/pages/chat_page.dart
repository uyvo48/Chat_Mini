import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/utils/chat_time_formatter.dart';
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
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.room.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                _roomSubtitle(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Thong tin phong',
              onPressed: _showRoomInfo,
              icon: const Icon(Icons.info_outline),
            ),
          ],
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

  String _roomSubtitle() {
    if (widget.room.messageCount <= 0) {
      return 'Chua co tin nhan';
    }
    return '${widget.room.messageCount} tin nhan';
  }

  void _showRoomInfo() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      child:
                          Text(widget.room.name.characters.first.toUpperCase()),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.room.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _RoomInfoTile(
                  icon: Icons.person_outline,
                  label: 'Nguoi tao',
                  value: _createdByText(),
                ),
                _RoomInfoTile(
                  icon: Icons.event_outlined,
                  label: 'Tao luc',
                  value: ChatTimeFormatter.detail(widget.room.createdAt),
                ),
                _RoomInfoTile(
                  icon: Icons.update_outlined,
                  label: 'Cap nhat gan nhat',
                  value: ChatTimeFormatter.detail(widget.room.updatedAt),
                ),
                _RoomInfoTile(
                  icon: Icons.chat_bubble_outline,
                  label: 'So tin nhan',
                  value: '${widget.room.messageCount}',
                ),
                _RoomInfoTile(
                  icon: Icons.mark_chat_read_outlined,
                  label: 'Tin cuoi',
                  value: widget.room.lastMessage ?? 'Chua co tin nhan',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _createdByText() {
    if (widget.room.createdByEmail.isNotEmpty) {
      return widget.room.createdByEmail;
    }
    if (widget.room.createdBy.isNotEmpty) {
      return widget.room.createdBy;
    }
    return 'Khong ro';
  }
}

class _RoomInfoTile extends StatelessWidget {
  const _RoomInfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(
        value,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
