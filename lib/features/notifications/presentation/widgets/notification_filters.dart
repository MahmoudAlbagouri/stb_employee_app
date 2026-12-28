import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../requests/presentation/widgets/requests_filters.dart';
import '../bloc/notifications_bloc.dart';

/// فلاتر الصندوق: غير المقروء، وأشهر المجموعات (مفاتيحها من السيرفر).
enum _Filter {
  unread('غير المقروء', null),
  messages('رسائل الإدارة', 'messages'),
  requests('الطلبات', 'requests'),
  payroll('الرواتب', 'payroll'),
  attendance('الحضور', 'attendance'),
  hr('شؤون الموظفين', 'hr');

  const _Filter(this.label, this.group);

  final String label;
  final String? group;
}

class NotificationFilters extends StatelessWidget {
  const NotificationFilters({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<NotificationsBloc>();
    return BlocSelector<NotificationsBloc, NotificationsState, _Filter?>(
      selector: (state) => state.unreadOnly
          ? _Filter.unread
          : state.group == null
          ? null
          : _Filter.values
                .where((filter) => filter.group == state.group)
                .firstOrNull,
      builder: (context, selected) => FilterChips<_Filter>(
        values: _Filter.values,
        label: (filter) => filter.label,
        selected: selected,
        onChanged: (filter) => bloc.add(
          NotificationsFiltered(
            group: filter?.group,
            unreadOnly: filter == _Filter.unread,
          ),
        ),
      ),
    );
  }
}
