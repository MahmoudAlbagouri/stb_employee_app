import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/paged_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/message.dart';
import '../../domain/messages_repository.dart';
import '../widgets/sent_message_sheet.dart';

class SentMessagesCubit extends PagedCubit<SentMessage> {
  SentMessagesCubit(MessagesRepository repository) : super(repository.sent);
}

/// الرسائل المرسلة، ومن قرأ كل واحدة ومن أكّد الاطلاع.
class SentMessagesPage extends StatelessWidget {
  const SentMessagesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SentMessagesCubit(getIt())..load(),
    child: Scaffold(
      appBar: const StbPageBar(
        title: 'الرسائل المرسلة',
        subtitle: 'من قرأ ومن أكّد الاطلاع',
      ),
      body: ResourceView<SentMessagesCubit, Paged<SentMessage>>(
        isEmpty: (data) => data.items.isEmpty,
        empty: const EmptyView(
          title: 'لم تُرسل رسائل بعد',
          icon: LucideIcons.megaphone,
        ),
        builder: (context, data) => NotificationListener<ScrollNotification>(
          onNotification: (scroll) {
            if (scroll.metrics.extentAfter < 300) {
              context.read<SentMessagesCubit>().loadMore();
            }
            return false;
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(StbSpace.s4),
            itemCount: data.items.length,
            separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s3),
            itemBuilder: (context, index) =>
                entrance(index, _MessageCard(data.items[index])),
          ),
        ),
      ),
    ),
  );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard(this.message);

  final SentMessage message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return StbCard(
      onTap: () => showSentMessageSheet(context, message),
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(message.title, style: textTheme.labelLarge)),
              StbBadge(
                label: '${message.read} من ${message.recipients} قرأ',
                tone: message.read >= message.recipients
                    ? StbTone.success
                    : StbTone.warning,
              ),
            ],
          ),
          Text(
            message.body,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: StbSpace.s1),
          Text(
            [
              context.fmt.dateTime(message.sentAt),
              ?message.senderName,
              if (message.requiresAck) 'أكّد ${message.acknowledged}',
              if (message.attachments.isNotEmpty)
                '${message.attachments.length} مرفق',
            ].join(' · '),
            style: textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
