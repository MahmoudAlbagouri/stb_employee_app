import 'package:equatable/equatable.dart';

import '../../files/domain/app_file.dart';

/// من تصله الرسالة: الجميع، أو موظفو فروع أو أقسام، أو موظفون بعينهم.
enum AudienceKind {
  all('الجميع'),
  branches('فروع'),
  departments('أقسام'),
  employees('موظفون');

  const AudienceKind(this.label);

  final String label;
}

/// أهمية الرسالة: لونها عند المستلم.
enum MessageSeverity {
  info('عادية'),
  warning('تنبيه'),
  danger('عاجلة');

  const MessageSeverity(this.label);

  final String label;

  static MessageSeverity parse(String? value) => values.firstWhere(
    (severity) => severity.name == value,
    orElse: () => info,
  );
}

class AudienceOption {
  const AudienceOption(this.id, this.name);

  final String id;
  final String name;
}

class MessageAudience {
  const MessageAudience(this.kind, [this.ids = const {}]);

  final AudienceKind kind;
  final Set<String> ids;

  /// فروع أو أقسام أو موظفون بلا اختيار لا تصل أحداً
  bool get isComplete => kind == AudienceKind.all || ids.isNotEmpty;
}

/// كم سيستلمها، وكم موظفاً لن تصله لأنه بلا حساب دخول.
class MessageReach {
  const MessageReach({required this.recipients, required this.withoutAccount});

  final int recipients;
  final int withoutAccount;
}

/// رسالة أُرسلت، ومن قرأها.
class SentMessage extends Equatable {
  const SentMessage({
    required this.id,
    required this.title,
    required this.body,
    required this.severity,
    required this.requiresAck,
    required this.recipients,
    required this.read,
    required this.acknowledged,
    this.senderName,
    this.sentAt,
    this.attachments = const [],
  });

  final String id;
  final String title;
  final String body;
  final MessageSeverity severity;
  final bool requiresAck;
  final int recipients;
  final int read;
  final int acknowledged;
  final String? senderName;
  final DateTime? sentAt;
  final List<AppFile> attachments;

  @override
  List<Object?> get props => [
    id,
    title,
    body,
    severity,
    requiresAck,
    recipients,
    read,
    acknowledged,
    senderName,
    sentAt,
    attachments,
  ];
}

class MessageRecipient extends Equatable {
  const MessageRecipient({
    required this.name,
    this.code,
    this.readAt,
    this.acknowledgedAt,
  });

  final String name;
  final String? code;
  final DateTime? readAt;
  final DateTime? acknowledgedAt;

  @override
  List<Object?> get props => [name, code, readAt, acknowledgedAt];
}
