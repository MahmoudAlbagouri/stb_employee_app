import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/talent_repository.dart';
import '../../domain/training_enrollment.dart';

class MyTrainingCubit extends ResourceCubit<List<TrainingEnrollment>> {
  MyTrainingCubit(TalentRepository repository) : super(repository.myTraining);
}

/// دوراتي التدريبية: موعد كل دورة ومكانها، ونتيجتي فيها كما سجّلتها الموارد
/// البشرية.
class MyTrainingPage extends StatelessWidget {
  const MyTrainingPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MyTrainingCubit(getIt())..load(),
    child: Scaffold(
      appBar: const StbPageBar(
        title: 'دوراتي التدريبية',
        subtitle: 'الدورات المسجّل فيها ونتيجتك',
      ),
      body: ResourceView<MyTrainingCubit, List<TrainingEnrollment>>(
        isEmpty: (items) => items.isEmpty,
        empty: const EmptyView(
          title: 'لا دورات مسجّلة لك',
          subtitle: 'تظهر هنا الدورات حين تسجّلك فيها الموارد البشرية',
          icon: LucideIcons.graduationCap,
        ),
        builder: (context, items) => ListView.separated(
          padding: const EdgeInsets.all(StbSpace.s4),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s3),
          itemBuilder: (context, index) =>
              entrance(index, _EnrollmentCard(item: items[index])),
        ),
      ),
    ),
  );
}

class _EnrollmentCard extends StatelessWidget {
  const _EnrollmentCard({required this.item});

  final TrainingEnrollment item;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;
    final sameDay = item.startsOn == item.endsOn;
    return StbCard(
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(item.title, style: textTheme.labelLarge)),
              if (item.courseCancelled)
                const StbBadge(label: 'أُلغيت الدورة', tone: StbTone.neutral)
              else
                StbBadge(
                  label: item.outcome.label,
                  tone: switch (item.outcome) {
                    EnrollmentOutcome.enrolled => StbTone.info,
                    EnrollmentOutcome.completed => StbTone.success,
                    EnrollmentOutcome.failed ||
                    EnrollmentOutcome.noShow => StbTone.danger,
                    EnrollmentOutcome.withdrawn => StbTone.neutral,
                  },
                ),
            ],
          ),
          const SizedBox(height: StbSpace.s1),
          Text(
            [item.modeLabel, ?item.provider, ?item.location].join(' · '),
            style: textTheme.bodySmall,
          ),
          Text(
            sameDay
                ? fmt.day(item.startsOn)
                : '${fmt.day(item.startsOn)} — ${fmt.day(item.endsOn)}',
            style: textTheme.bodySmall,
          ),
          if (item.hours != null)
            Text(
              item.attendedHours == null
                  ? '${fmt.number(item.hours!)} ساعة'
                  : 'حضرت ${fmt.number(item.attendedHours!)} من ${fmt.number(item.hours!)} ساعة',
              style: textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}
