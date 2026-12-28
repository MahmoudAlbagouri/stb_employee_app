import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/dashboard_overview.dart';
import '../cubit/dashboard_cubit.dart';
import 'dashboard_filters.dart';
import 'people_section.dart';
import 'sales_section.dart';
import 'stock_section.dart';

/// اللوحة بلا هيكل صفحة: تُعرض في صفحتها، وفي رئيسية المالك داخل قائمتها.
/// لذا لا تتمرر بنفسها، والتحميل والخطأ بارتفاع ثابت.
class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DashboardCubit, ResourceState<DashboardOverview>>(
      listenWhen: (_, current) =>
          current is ResourceLoaded<DashboardOverview> &&
          current.refreshError != null,
      listener: (context, state) => context.showError(
        (state as ResourceLoaded<DashboardOverview>).refreshError!.message,
      ),
      builder: (context, state) {
        final cubit = context.read<DashboardCubit>();
        final data = state.dataOrNull;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DashboardFilters(
              cubit: cubit,
              branches: data?.branches ?? const [],
            ),
            if (data != null) _RangeCaption(overview: data),
            switch (state) {
              ResourceLoading() => const SizedBox(
                height: 460,
                child: LoadingSkeleton(itemCount: 5, itemHeight: 76),
              ),
              ResourceFailed(:final failure) => SizedBox(
                height: 360,
                child: ErrorView(failure: failure, onRetry: cubit.load),
              ),
              ResourceLoaded(:final data) => _Sections(overview: data),
            },
          ],
        );
      },
    );
  }
}

class _RangeCaption extends StatelessWidget {
  const _RangeCaption({required this.overview});

  final DashboardOverview overview;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    return Padding(
      padding: const EdgeInsets.only(top: StbSpace.s1),
      child: Text(
        'من ${fmt.shortDay(overview.from)} إلى ${fmt.shortDay(overview.to)}'
        '${overview.sales == null ? '' : ' · مقارنةً بما قبلها'}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections({required this.overview});

  final DashboardOverview overview;

  @override
  Widget build(BuildContext context) {
    if (overview.isEmpty) {
      return const SizedBox(
        height: 320,
        child: EmptyView(
          title: 'لا أرقام تخصك هنا',
          subtitle: 'أقسام اللوحة تظهر حسب صلاحياتك وباقة الشركة',
          icon: LucideIcons.chartPie,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: staggered([
        if (overview.hr != null || overview.attendance != null)
          PeopleSection(hr: overview.hr, attendance: overview.attendance),
        if (overview.sales != null) SalesSection(sales: overview.sales!),
        if (overview.purchasing != null || overview.inventory != null)
          StockSection(
            purchasing: overview.purchasing,
            inventory: overview.inventory,
          ),
      ]),
    );
  }
}
