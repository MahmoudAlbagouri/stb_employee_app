import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/state/paged_cubit.dart';
import 'package:stb_core/utils/json.dart';

import '../../files/domain/app_file.dart';
import '../domain/message.dart';
import '../domain/messages_repository.dart';

class MessagesRepositoryImpl implements MessagesRepository {
  const MessagesRepositoryImpl(this._api);

  static const _pageSize = 20;

  final ApiClient _api;

  @override
  Future<List<AudienceOption>> options(AudienceKind kind) async {
    final path = switch (kind) {
      // الموظفون يُختارون من قائمتهم (`EmployeePicker`)
      AudienceKind.all || AudienceKind.employees => null,
      AudienceKind.branches => '/branches/options',
      AudienceKind.departments => '/departments',
    };
    if (path == null) return const [];
    final rows = await _api.getList(path);
    return [
      for (final row in rows)
        if (row['isActive'] != false)
          AudienceOption(row.str('id'), row.str('name')),
    ];
  }

  @override
  Future<MessageReach> preview(MessageAudience audience) async => _reach(
    await _api.postMap(
      '/notifications/messages/preview',
      body: {'audience': _audience(audience)},
    ),
  );

  @override
  Future<MessageReach> send({
    required MessageAudience audience,
    required String title,
    required String body,
    required MessageSeverity severity,
    required bool requiresAck,
    List<String> attachmentIds = const [],
  }) async => _reach(
    await _api.postMap(
      // رسالة لموظفين بعينهم لا تحتاج صلاحية الإرسال الجماعي
      audience.kind == AudienceKind.employees
          ? '/notifications/messages'
          : '/notifications/messages/broadcast',
      body: {
        'audience': _audience(audience),
        'title': title,
        'body': body,
        'severity': severity.name,
        'requiresAck': requiresAck,
        if (attachmentIds.isNotEmpty) 'attachmentFileIds': attachmentIds,
      },
    ),
  );

  @override
  Future<Paged<SentMessage>> sent(int page) async => Paged.fromJson(
    await _api.getMap(
      '/notifications/messages',
      query: {'page': page, 'limit': _pageSize},
    ),
    _sent,
  );

  @override
  Future<List<MessageRecipient>> recipients(String id) async {
    final rows = await _api.getList('/notifications/messages/$id/recipients');
    return [
      for (final row in rows)
        MessageRecipient(
          name: row.str('name'),
          code: row.strOrNull('employeeCode'),
          readAt: row.instant('readAt'),
          acknowledgedAt: row.instant('acknowledgedAt'),
        ),
    ];
  }

  SentMessage _sent(JsonMap json) => SentMessage(
    id: json.str('id'),
    title: json.str('title'),
    body: json.str('body'),
    severity: MessageSeverity.parse(json.strOrNull('severity')),
    requiresAck: json.flag('requiresAck'),
    recipients: json.integer('recipients'),
    read: json.integer('read'),
    acknowledged: json.integer('acknowledged'),
    senderName: json.mapOrNull('sender')?.strOrNull('name'),
    sentAt: json.instant('createdAt'),
    attachments: json.mapList('attachments').map(AppFile.fromJson).toList(),
  );

  Map<String, Object> _audience(MessageAudience audience) => {
    'kind': audience.kind.name,
    if (audience.kind != AudienceKind.all) 'ids': audience.ids.toList(),
  };

  MessageReach _reach(JsonMap json) => MessageReach(
    recipients: json.integer('recipients'),
    withoutAccount: json.obj('withoutAccount').integer('count'),
  );
}
