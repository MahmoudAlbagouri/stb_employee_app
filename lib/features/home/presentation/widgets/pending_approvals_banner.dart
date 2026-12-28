import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/arabic_plural.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../approvals/presentation/cubit/approvals_cubit.dart';
import '../../../requests/domain/request_item.dart';

/// تنبيه المدير بما ينتظر قراره. لا يظهر حين لا يوجد شيء.
class PendingApprovalsBanner extends StatelessWidget {
  const PendingApprovalsBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ApprovalsCubit, ResourceState<List<RequestItem>>>(
      builder: (context, state) {
        final count = state.dataOrNull?.length ?? 0;
        if (count == 0) return const SizedBox.shrink();

        final colors = context.colors;
        final textTheme = Theme.of(context).textTheme;
        return Padding(
          padding: const EdgeInsets.only(bottom: StbSpace.s5),
          child: FadeSlideIn(
            child: StbCard(
              gradient: colors.gradientPrimary,
              onTap: () => context.go(AppRoutes.manage),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.clipboardList,
                    color: Colors.white,
                    size: 28,
                  ),
                  const SizedBox(width: StbSpace.s3),
                  Expanded(
                    child: Text(
                      '${requestsLabel(count)} بانتظار قرارك',
                      style: textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const Icon(
                    LucideIcons.chevronLeft,
                    color: Colors.white,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
