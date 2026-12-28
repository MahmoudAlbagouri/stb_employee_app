import 'package:equatable/equatable.dart';

import 'request_item.dart';

/// حالة القائمة كما يفهمها السيرفر: «مكتمل» تجمع المدفوع والمكتمل والملغي.
enum RequestStatusFilter {
  pending('قيد الانتظار'),
  approved('معتمد'),
  rejected('مرفوض'),
  done('مكتمل');

  const RequestStatusFilter(this.label);

  final String label;
}

class RequestsFilter extends Equatable {
  const RequestsFilter({this.kind, this.status, this.search = ''});

  /// `null` = كل الأنواع
  final RequestKind? kind;
  final RequestStatusFilter? status;
  final String search;

  RequestsFilter withKind(RequestKind? kind) =>
      RequestsFilter(kind: kind, status: status, search: search);

  RequestsFilter withStatus(RequestStatusFilter? status) =>
      RequestsFilter(kind: kind, status: status, search: search);

  RequestsFilter withSearch(String search) =>
      RequestsFilter(kind: kind, status: status, search: search.trim());

  Map<String, Object> toQuery() => {
    'type': ?kind?.name,
    'status': ?status?.name,
    if (search.isNotEmpty) 'search': search,
  };

  @override
  List<Object?> get props => [kind, status, search];
}
