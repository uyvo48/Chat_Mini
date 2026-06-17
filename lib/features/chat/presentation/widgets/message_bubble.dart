import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../core/utils/chat_time_formatter.dart';
import '../../domain/entities/chat_message.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
  });

  final ChatMessage message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final backgroundColor =
        isMine ? colorScheme.primary : colorScheme.surfaceContainerHighest;
    final foregroundColor =
        isMine ? colorScheme.onPrimary : colorScheme.onSurfaceVariant;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(8),
              topRight: const Radius.circular(8),
              bottomLeft: Radius.circular(isMine ? 8 : 2),
              bottomRight: Radius.circular(isMine ? 2 : 8),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment:
                  isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isMine) ...[
                  Text(
                    message.senderEmail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: foregroundColor.withValues(alpha: 0.78),
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 3),
                ],
                if (message.type == ChatMessageType.image &&
                    message.imageUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: CachedNetworkImage(
                      imageUrl: message.imageUrl!,
                      width: 220,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const SizedBox(
                        width: 220,
                        height: 160,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      errorWidget: (context, url, error) => SizedBox(
                        width: 220,
                        height: 120,
                        child: Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: foregroundColor,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Text(
                    message.text,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: foregroundColor,
                        ),
                  ),
                const SizedBox(height: 4),
                Text(
                  ChatTimeFormatter.compact(message.createdAt),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: foregroundColor.withValues(alpha: 0.68),
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
