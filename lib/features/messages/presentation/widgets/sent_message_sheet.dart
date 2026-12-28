import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../files/presentation/widgets/attachments_list.dart';
import '../../domain/message.dart';
import '../../domain/messages_repository.dart';

class RecipientsCubit extends ResourceCubit<List<MessageRecipient>> {
  RecipientsCubit(MessagesRepository repository, String id)
    : super(() => repository.recipients(id));
}

/// رسالة ومستلموها: من لم يقرأ أولاً، فهو من يُتابَع.
Future<void> showSentMessageSheet(BuildContext context, SentMessage message) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider(
        create: (_) => RecipientsCubit(getIt(), message.id)..load(),
        child: FractionallySizedBox(heightFactor: 0.9, child: _Sheet(message)),
      ),
    );

class _Sheet extends StatelessWidget {
  const _Sheet(this.message);

  final SentMessage message;

  (String, StbTone) _state(MessageRecipient recipient) {
    if (recipient.acknowledgedAt != null) return ('أكّد', StbTone.success);
    if (recipient.readAt == null) return ('لم يقرأ', StbTone.warning);
    return ('قرأ', message.requiresAck ? StbTone.info : StbTone.success);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ResourceView<RecipientsCubit, List<MessageRecipient>>(
      builder: (context, recipients) {
        final ordered = [...recipients]
          ..sort((a, b) {
            int rank(MessageRecipient r) =>
                r.readAt == null ? 0 : (r.acknowledgedAt == null ? 1 : 2);
            return rank(a).compareTo(rank(b));
          });
        return ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            StbSpace.s4,
            0,
            StbSpace.s4,
            StbSpace.s6,
          ),
          children: [
            Text(message.title, style: textTheme.titleMedium),
            Text(
              context.fmt.dateTime(message.sentAt),
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: StbSpace.s3),
            Text(message.body, style: textTheme.bodyMedium),
            if (message.attachments.isNotEmpty) ...[
              const Divider(height: StbSpace.s6),
              AttachmentsList(message.attachments),
            ],
            const Divider(height: StbSpace.s6),
            SectionTitle('المستلمون (${ordered.length})'),
            for (final recipient in ordered)
              Builder(
                builder: (context) {
                  final (label, tone) = _state(recipient);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(LucideIcons.user, size: 18),
                    title: Text(recipient.name),
                    subtitle: recipient.readAt == null
                        ? null
                        : Text(context.fmt.dateTime(recipient.readAt)),
                    trailing: StbBadge(label: label, tone: tone),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
