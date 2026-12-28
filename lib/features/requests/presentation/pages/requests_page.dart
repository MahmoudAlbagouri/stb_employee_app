import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../domain/request_item.dart';
import '../cubit/requests_list_cubit.dart';
import '../widgets/new_request.dart';
import '../widgets/requests_filters.dart';
import '../widgets/requests_list.dart';

/// تبويب «طلباتي»: كل ما قدّمه، وعند من يقف كل طلب.
class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final kinds = availableRequestKinds(context.watch<Capabilities>());
    final cubit = context.watch<MyRequestsCubit>();

    return Scaffold(
      appBar: const StbPageBar(
        title: 'طلباتي',
        subtitle: 'طلباتك وعند من يقف كل منها',
      ),
      floatingActionButton: kinds.isEmpty
          ? null
          : FloatingActionButton.extended(
              backgroundColor: context.colors.accent,
              foregroundColor: context.colors.onAccent,
              icon: const Icon(LucideIcons.plus, size: 20),
              label: const Text('طلب جديد'),
              onPressed: () => showNewRequestSheet(context, kinds),
            ),
      body: Column(
        children: [
          FilterChips<RequestKind>(
            values: RequestKind.center,
            label: (kind) => kind.label,
            selected: cubit.filter.kind,
            onChanged: (kind) => cubit.setFilter(cubit.filter.withKind(kind)),
          ),
          const Expanded(
            child: RequestsList<MyRequestsCubit>(
              emptyTitle: 'لا توجد طلبات',
              emptySubtitle: 'طلباتك ستظهر هنا مع حالتها',
            ),
          ),
        ],
      ),
    );
  }
}
