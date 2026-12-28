import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/arabic_plural.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/request_rules.dart';
import '../../domain/requests_repository.dart';

/// مهلة ما بعد الالتحاق. فشل قراءتها لا يمنع الطلب: السيرفر يعيد التحقق.
class EligibilityCubit extends ResourceCubit<RequestEligibility> {
  EligibilityCubit(RequestsRepository repository)
    : super(repository.eligibility);

  bool get blocks => state.dataOrNull?.eligible == false;
}

/// يشرح المنع قبل ملء النموذج لا بعد إرساله.
class EligibilityNotice extends StatelessWidget {
  const EligibilityNotice({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<EligibilityCubit, ResourceState<RequestEligibility>>(
        builder: (context, state) {
          final rule = state.dataOrNull;
          if (rule == null || rule.eligible) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: StbSpace.s4),
            child: NoticeCard(
              icon: LucideIcons.calendarClock,
              tone: StbTone.warning,
              text:
                  'تُفتح لك الطلبات بعد ${daysLabel(rule.days)} من التحاقك — '
                  'من ${context.fmt.day(rule.availableFrom)}',
            ),
          );
        },
      );
}

/// تنبيه داخل نموذج: سطر بأيقونة على خلفية خفيفة من لونه.
class NoticeCard extends StatelessWidget {
  const NoticeCard({
    required this.icon,
    required this.tone,
    required this.text,
    super.key,
  });

  final IconData icon;
  final StbTone tone;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = tone.resolve(context);
    return Container(
      padding: const EdgeInsets.all(StbSpace.s3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        borderRadius: StbRadius.card,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
