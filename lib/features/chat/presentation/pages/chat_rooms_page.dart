import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/chat_time_formatter.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/chat_room.dart';
import '../../domain/usecases/cache_messages.dart';
import '../../domain/usecases/cache_pending_image.dart';
import '../../domain/usecases/load_cached_messages.dart';
import '../../domain/usecases/listen_messages.dart';
import '../../domain/usecases/load_pending_images.dart';
import '../../domain/usecases/remove_pending_image.dart';
import '../../domain/usecases/send_image_message.dart';
import '../../domain/usecases/send_message.dart';
import '../bloc/chat_bloc.dart';
import '../bloc/chat_rooms_bloc.dart';
import '../bloc/chat_rooms_event.dart';
import '../bloc/chat_rooms_state.dart';
import 'chat_page.dart';

class ChatRoomsPage extends StatefulWidget {
  const ChatRoomsPage({
    super.key,
    required this.currentUser,
  });

  final AppUser currentUser;

  @override
  State<ChatRoomsPage> createState() => _ChatRoomsPageState();
}

class _ChatRoomsPageState extends State<ChatRoomsPage> {
  @override
  void initState() {
    super.initState();
    context.read<ChatRoomsBloc>().add(const ChatRoomsStarted());
  }

  Future<void> _showCreateRoomDialog() async {
    final roomName = await showDialog<String>(
      context: context,
      builder: (_) => const _CreateRoomDialog(),
    );

    if (!mounted || roomName == null) {
      return;
    }

    context.read<ChatRoomsBloc>().add(
          ChatRoomCreateRequested(
            name: roomName,
            creator: widget.currentUser,
          ),
        );
  }

  void _openRoom(ChatRoom room) {
    final listenMessages = context.read<ListenMessages>();
    final sendMessage = context.read<SendMessage>();
    final sendImageMessage = context.read<SendImageMessage>();
    final cacheMessages = context.read<CacheMessages>();
    final loadCachedMessages = context.read<LoadCachedMessages>();
    final cachePendingImage = context.read<CachePendingImage>();
    final loadPendingImages = context.read<LoadPendingImages>();
    final removePendingImage = context.read<RemovePendingImage>();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) {
          return BlocProvider(
            create: (_) => ChatBloc(
              listenMessages: listenMessages,
              sendMessage: sendMessage,
              sendImageMessage: sendImageMessage,
              cacheMessages: cacheMessages,
              loadCachedMessages: loadCachedMessages,
              cachePendingImage: cachePendingImage,
              loadPendingImages: loadPendingImages,
              removePendingImage: removePendingImage,
            ),
            child: ChatPage(
              room: room,
              currentUser: widget.currentUser,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ChatRoomsBloc, ChatRoomsState>(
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
        context.read<ChatRoomsBloc>().add(const ChatRoomsErrorCleared());
      },
      child: Stack(
        children: [
          BlocBuilder<ChatRoomsBloc, ChatRoomsState>(
            builder: (context, state) {
              if (state.isLoading && state.rooms.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state.rooms.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Chua co phong chat nao. Hay tao phong dau tien.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.only(top: 8, bottom: 88),
                itemCount: state.rooms.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final room = state.rooms[index];
                  final lastMessage = _roomLastMessage(room);
                  return ListTile(
                    leading: CircleAvatar(
                      child: Text(room.name.characters.first.toUpperCase()),
                    ),
                    title: Text(
                      room.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          ChatTimeFormatter.compact(room.updatedAt),
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        const Icon(Icons.chevron_right, size: 20),
                      ],
                    ),
                    onTap: () => _openRoom(room),
                  );
                },
              );
            },
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: BlocBuilder<ChatRoomsBloc, ChatRoomsState>(
              buildWhen: (previous, current) {
                return previous.isCreating != current.isCreating;
              },
              builder: (context, state) {
                return FloatingActionButton(
                  tooltip: 'Tao phong chat',
                  onPressed: state.isCreating ? null : _showCreateRoomDialog,
                  child: state.isCreating
                      ? const CircularProgressIndicator()
                      : const Icon(Icons.add),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _roomLastMessage(ChatRoom room) {
    final message = room.lastMessage;
    if (message == null || message.isEmpty) {
      return 'Chua co tin nhan';
    }

    final senderEmail = room.lastSenderEmail;
    if (senderEmail == null || senderEmail.isEmpty) {
      return message;
    }

    final sender =
        senderEmail == widget.currentUser.email ? 'Ban' : senderEmail;
    return '$sender: $message';
  }
}

class _CreateRoomDialog extends StatefulWidget {
  const _CreateRoomDialog();

  @override
  State<_CreateRoomDialog> createState() => _CreateRoomDialogState();
}

class _CreateRoomDialogState extends State<_CreateRoomDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tao phong chat'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: const InputDecoration(
          labelText: 'Ten phong',
          prefixIcon: Icon(Icons.forum_outlined),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Huy'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.add),
          label: const Text('Tao'),
        ),
      ],
    );
  }
}
