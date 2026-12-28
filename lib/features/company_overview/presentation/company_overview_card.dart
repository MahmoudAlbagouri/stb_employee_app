import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../core/routing/app_routes.dart';
import '../domain/company_overview.dart';

class CompanyOverviewCubit extends ResourceCubit<CompanyOverview> {
  CompanyOverviewCubit(CompanyOverviewRepository repository)
    : super(repository.today);
}

/// أرقام الشركة السريعة. لا يظهر شيء إن لم يصل منها شيء.
class CompanyOverviewCard extends StatelessWidget {
  const CompanyOverviewCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CompanyOverviewCubit, ResourceState<CompanyOverview>>(
      builder: (context, state) {
        final overview = state.dataOrNull;
        if (overview == null || overview.isEmpty) {
          return const SizedBox.shrink();
        }
        final colors = context.colors;
        final tiles = <Widget>[
          if (overview.recentSales != null)
            StatTile(
              label: 'مبيعات 7 أيام',
              value: context.fmt.number(overview.recentSales!),
              icon: LucideIcons.chartColumn,
              color: colors.accent,
            ),
          if (overview.presentToday != null)
            StatTile(
              label: 'حاضرون اليوم',
              value: '${overview.presentToday}',
              count: overview.presentToday,
              icon: LucideIcons.userCheck,
              color: colors.success,
            ),
          if (overview.absentToday != null)
            StatTile(
              label: 'غياب اليوم',
              value: '${overview.absentToday}',
              count: overview.absentToday,
              icon: LucideIcons.userX,
              color: colors.danger,
            ),
          if (overview.activeEmployees != null)
            StatTile(
              label: 'موظف نشط',
              value: '${overview.activeEmployees}',
              count: overview.activeEmployees,
              icon: LucideIcons.users,
              color: colors.info,
            ),
        ];

        return Padding(
          padding: const EdgeInsets.only(bottom: StbSpace.s5),
          child: FadeSlideIn(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(
                  'نظرة على الشركة',
                  action: TextButton.icon(
                    onPressed: () => context.push(AppRoutes.dashboard),
                    icon: const Icon(LucideIcons.chartPie, size: 16),
                    label: const Text('اللوحة كاملة'),
                  ),
                ),
                StbGrid(columns: 2, children: tiles),
              ],
            ),
          ),
        );
      },
    );
  }
}
