import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/request_item.dart';
import '../../domain/requests_filter.dart';
import '../cubit/requests_list_cubit.dart';
import '../widgets/requests_filters.dart';
import '../widgets/requests_list.dart';

/// كل الطلبات التي أملك عرضها: ما تتيحه صلاحياتي، وفريقي في الهيكل.
class CompanyRequestsPage extends StatelessWidget {
  const CompanyRequestsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CompanyRequestsCubit(getIt())..load(),
    child: const _View(),
  );
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _search(String text) {
    final cubit = context.read<CompanyRequestsCubit>();
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => cubit.setFilter(cubit.filter.withSearch(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<CompanyRequestsCubit>();
    return Scaffold(
      appBar: const StbPageBar(
        title: 'كل الطلبات',
        subtitle: 'طلبات الشركة وفريقك',
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: StbSpace.s4,
              vertical: StbSpace.s2,
            ),
            child: TextField(
              onChanged: _search,
              decoration: const InputDecoration(
                hintText: 'ابحث باسم الموظف أو كوده',
                prefixIcon: Icon(LucideIcons.search, size: 18),
              ),
            ),
          ),
          FilterChips<RequestKind>(
            values: RequestKind.center,
            label: (kind) => kind.label,
            selected: cubit.filter.kind,
            onChanged: (kind) => cubit.setFilter(cubit.filter.withKind(kind)),
          ),
          FilterChips<RequestStatusFilter>(
            values: RequestStatusFilter.values,
            label: (status) => status.label,
            selected: cubit.filter.status,
            allLabel: 'كل الحالات',
            onChanged: (status) =>
                cubit.setFilter(cubit.filter.withStatus(status)),
          ),
          const Expanded(
            child: RequestsList<CompanyRequestsCubit>(
              showEmployee: true,
              emptyTitle: 'لا طلبات بهذه الفلاتر',
            ),
          ),
        ],
      ),
    );
  }
}
