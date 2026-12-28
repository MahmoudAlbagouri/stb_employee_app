import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/state/paged_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/request_item.dart';
import '../cubit/requests_list_cubit.dart';
import 'request_tile.dart';

/// قائمة طلبات تُكمل صفحاتها مع التمرير.
class RequestsList<C extends RequestsListCubit> extends StatelessWidget {
  const RequestsList({
    required this.emptyTitle,
    this.emptySubtitle,
    this.showEmployee = false,
    super.key,
  });

  final String emptyTitle;
  final String? emptySubtitle;
  final bool showEmployee;

  @override
  Widget build(BuildContext context) => ResourceView<C, Paged<RequestItem>>(
    isEmpty: (data) => data.items.isEmpty,
    empty: EmptyView(
      title: emptyTitle,
      subtitle: emptySubtitle,
      icon: LucideIcons.clipboardList,
    ),
    builder: (context, data) {
      final cubit = context.read<C>();
      return NotificationListener<ScrollNotification>(
        onNotification: (scroll) {
          if (scroll.metrics.extentAfter < 300) cubit.loadMore();
          return false;
        },
        child: ListView.separated(
          padding: const EdgeInsetsDirectional.fromSTEB(
            StbSpace.s4,
            StbSpace.s2,
            StbSpace.s4,
            96,
          ),
          itemCount: data.items.length + (data.hasMore ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s3),
          itemBuilder: (context, index) {
            if (index >= data.items.length) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(StbSpace.s3),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }
            final item = data.items[index];
            return KeyedSubtree(
              key: ValueKey(item.id),
              child: entrance(
                index,
                RequestTile(
                  item: item,
                  showEmployee: showEmployee,
                  onClosed: cubit.refresh,
                ),
              ),
            );
          },
        ),
      );
    },
  );
}
