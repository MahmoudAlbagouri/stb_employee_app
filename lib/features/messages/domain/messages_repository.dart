import 'package:stb_core/state/paged_cubit.dart';

import 'message.dart';

abstract interface class MessagesRepository {
  Future<List<AudienceOption>> options(AudienceKind kind);

  Future<MessageReach> preview(MessageAudience audience);

  Future<MessageReach> send({
    required MessageAudience audience,
    required String title,
    required String body,
    required MessageSeverity severity,
    required bool requiresAck,
    List<String> attachmentIds = const [],
  });

  /// ما أرسلته (أو كل رسائل الشركة لمن يعرض إشعاراتها).
  Future<Paged<SentMessage>> sent(int page);

  Future<List<MessageRecipient>> recipients(String id);
}
