import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/routing/app_routes.dart';
import '../../domain/request_item.dart';
import 'request_ui.dart';

/// طلب في قائمة، والضغط يفتحه. [showEmployee] لقوائم الشركة.
class RequestTile extends StatelessWidget {
  const RequestTile({
    required this.item,
    this.showEmployee = false,
    this.onClosed,
    super.key,
  });

  final RequestItem item;
  final bool showEmployee;

  /// بعد العودة من الطلب: قد يكون تغيّر
  final VoidCallback? onClosed;

  Future<void> _open(BuildContext context) async {
    await context.push(AppRoutes.request(item.kind.name, item.id));
    onClosed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final awaiting = item.awaiting;

    return StbCard(
      onTap: () => _open(context),
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Row(
        children: [
          StbIconTile(icon: item.kind.icon, color: item.kind.color(context)),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showEmployee)
                  Text(item.employee.name, style: textTheme.labelLarge),
                Text(
                  item.title(fmt),
                  style: showEmployee
                      ? textTheme.bodyMedium
                      : textTheme.labelLarge,
                ),
                Text(item.subtitle(fmt), style: textTheme.bodySmall),
                if (awaiting != null) ...[
                  const SizedBox(height: StbSpace.s1),
                  Row(
                    children: [
                      Icon(
                        LucideIcons.hourglass,
                        size: 12,
                        color: colors.textMuted,
                      ),
                      const SizedBox(width: StbSpace.s1),
                      Expanded(
                        child: Text(
                          'بانتظار $awaiting',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: StbSpace.s2),
          StbBadge(label: item.status.label, tone: item.status.tone),
        ],
      ),
    );
  }
}
