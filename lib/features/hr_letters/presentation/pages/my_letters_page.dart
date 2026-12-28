import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/bidi.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/routing/app_routes.dart';
import '../../domain/hr_letter.dart';
import '../../domain/hr_letters_repository.dart';

class MyLettersCubit extends ResourceCubit<List<HrLetter>> {
  MyLettersCubit(HrLettersRepository repository) : super(repository.mine);
}

/// خطاباتي: ما أصدرته الموارد البشرية لي (تعريف، شهادة خبرة، إنذار). الإنذار
/// يُقرّ باستلامه من صفحته.
class MyLettersPage extends StatelessWidget {
  const MyLettersPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MyLettersCubit(getIt())..load(),
    child: Scaffold(
      appBar: const StbPageBar(
        title: 'خطاباتي',
        subtitle: 'ما صدر لك من الموارد البشرية',
      ),
      body: ResourceView<MyLettersCubit, List<HrLetter>>(
        isEmpty: (letters) => letters.isEmpty,
        empty: const EmptyView(
          title: 'لا خطابات صادرة لك',
          subtitle: 'تظهر هنا خطابات التعريف وشهادات الخبرة حين تصدر لك',
          icon: LucideIcons.fileSignature,
        ),
        builder: (context, letters) => ListView.separated(
          padding: const EdgeInsets.all(StbSpace.s4),
          itemCount: letters.length,
          separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s3),
          itemBuilder: (context, index) =>
              entrance(index, _LetterCard(letter: letters[index])),
        ),
      ),
    ),
  );
}

class _LetterCard extends StatelessWidget {
  const _LetterCard({required this.letter});

  final HrLetter letter;

  Future<void> _open(BuildContext context) async {
    final cubit = context.read<MyLettersCubit>();
    await context.push(AppRoutes.letter(letter.id));
    // الإقرار من صفحة الخطاب يغيّر شارته هنا
    await cubit.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return StbCard(
      onTap: () => _open(context),
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Row(
        children: [
          StbIconTile(
            icon: letter.isWarning
                ? LucideIcons.triangleAlert
                : LucideIcons.fileSignature,
            color: letter.isWarning
                ? StbTone.warning.resolve(context)
                : StbTone.accent.resolve(context),
          ),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(letter.title, style: textTheme.labelLarge),
                Text(
                  '${ltrValue(letter.number)} · ${context.fmt.day(letter.issuedOn)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (letter.isWarning)
            StbBadge(
              label: letter.needsAcknowledgement
                  ? 'بانتظار إقرارك'
                  : 'أقررت باستلامه',
              tone: letter.needsAcknowledgement
                  ? StbTone.warning
                  : StbTone.success,
            ),
        ],
      ),
    );
  }
}
