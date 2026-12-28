import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/app_notification.dart';
import 'notification_sheet.dart';

class NotificationTile extends StatelessWidget {
  const NotificationTile({required this.item, super.key});

  final AppNotification item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final color = item.severity.tone.resolve(context);

    return StbCard(
      onTap: () => showNotificationSheet(context, item),
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StbIconTile(icon: LucideIcons.bell, color: color, size: 36),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: item.isRead ? FontWeight.w500 : FontWeight.w600,
                  ),
                ),
                Text(
                  item.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: StbSpace.s1),
                Row(
                  children: [
                    Text(
                      context.fmt.dateTime(item.createdAt),
                      style: textTheme.labelSmall,
                    ),
                    if (item.attachments.isNotEmpty) ...[
                      const SizedBox(width: StbSpace.s2),
                      Icon(
                        LucideIcons.paperclip,
                        size: 12,
                        color: colors.textMuted,
                      ),
                      Text(
                        ' ${item.attachments.length}',
                        style: textTheme.labelSmall,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (!item.isRead)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: StbSpace.s1),
              decoration: BoxDecoration(
                color: colors.accent,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
