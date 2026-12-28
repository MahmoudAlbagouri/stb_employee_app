import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/notification_catalog.dart';
import '../../domain/notifications_repository.dart';

class NotificationSettings {
  const NotificationSettings({required this.catalog, required this.muted});

  final NotificationCatalog catalog;
  final Set<String> muted;
}

class NotificationSettingsCubit extends ResourceCubit<NotificationSettings> {
  NotificationSettingsCubit(this._repository)
    : super(() async {
        final (catalog, muted) = await (
          _repository.catalog(),
          _repository.mutedTypes(),
        ).wait;
        return NotificationSettings(catalog: catalog, muted: muted);
      });

  final NotificationsRepository _repository;

  /// يكتم نوعاً أو يعيده. يعيد الخطأ إن رفضه السيرفر، وتعود الحالة كما كانت.
  Future<AppFailure?> toggle(String type, {required bool receive}) async {
    final current = state.dataOrNull;
    if (current == null) return null;
    final next = {...current.muted};
    receive ? next.remove(type) : next.add(type);
    replace(NotificationSettings(catalog: current.catalog, muted: next));
    try {
      final saved = await _repository.setMutedTypes(next);
      replace(NotificationSettings(catalog: current.catalog, muted: saved));
      return null;
    } on Object catch (error) {
      replace(current);
      return toFailure(error);
    }
  }
}

/// ما يصل المستخدم من الإشعارات: كل نوع يُكتم وحده، إلا رسائل الإدارة.
class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => NotificationSettingsCubit(getIt())..load(),
    child: Scaffold(
      appBar: const StbPageBar(
        title: 'ما يصلني',
        subtitle: 'أوقف ما لا تريده من الإشعارات',
      ),
      body: ResourceView<NotificationSettingsCubit, NotificationSettings>(
        builder: (context, settings) {
          final catalog = settings.catalog;
          return ListView(
            padding: const EdgeInsets.all(StbSpace.s4),
            children: [
              for (final group in catalog.groups.entries)
                if (catalog.mutableIn(group.key).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: StbSpace.s4),
                    child: _GroupCard(
                      title: group.value,
                      types: catalog.mutableIn(group.key),
                      muted: settings.muted,
                    ),
                  ),
            ],
          );
        },
      ),
    ),
  );
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.title,
    required this.types,
    required this.muted,
  });

  final String title;
  final List<NotificationTypeInfo> types;
  final Set<String> muted;

  Future<void> _toggle(
    BuildContext context,
    NotificationTypeInfo type,
    bool receive,
  ) async {
    final failure = await context.read<NotificationSettingsCubit>().toggle(
      type.key,
      receive: receive,
    );
    if (failure != null && context.mounted) context.showError(failure.message);
  }

  @override
  Widget build(BuildContext context) => StbCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(title),
        for (final type in types)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: !muted.contains(type.key),
            onChanged: (receive) => _toggle(context, type, receive),
            title: Text(
              type.label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
      ],
    ),
  );
}
