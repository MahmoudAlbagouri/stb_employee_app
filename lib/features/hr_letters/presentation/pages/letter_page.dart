import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/hr_letter.dart';
import '../../domain/hr_letters_repository.dart';
import '../widgets/letter_paper.dart';
import '../widgets/letter_share_button.dart';

class LetterCubit extends ResourceCubit<HrLetter> {
  LetterCubit(HrLettersRepository repository, String id)
    : super(() => repository.detail(id));
}

/// خطاب من خطاباتي كما صدر، ومشاركته صورة (للبنك أو السفارة)، والإقرار
/// باستلام الإنذار مرة واحدة.
class LetterPage extends StatefulWidget {
  const LetterPage({required this.id, super.key});

  final String id;

  @override
  State<LetterPage> createState() => _LetterPageState();
}

class _LetterPageState extends State<LetterPage> {
  /// حدود الورقة: منها تُلتقط صورة المشاركة
  final _paperKey = GlobalKey();

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LetterCubit(getIt(), widget.id)..load(),
    child: Scaffold(
      appBar: StbPageBar(
        title: 'الخطاب',
        actions: [LetterShareButton(paperKey: _paperKey)],
      ),
      body: ResourceView<LetterCubit, HrLetter>(
        builder: (context, letter) => SingleChildScrollView(
          padding: const EdgeInsets.all(StbSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (letter.content case final content?)
                RepaintBoundary(
                  key: _paperKey,
                  child: LetterPaper(content: content),
                ),
              if (letter.isWarning) ...[
                const SizedBox(height: StbSpace.s4),
                _Acknowledgement(letter: letter),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _Acknowledgement extends StatefulWidget {
  const _Acknowledgement({required this.letter});

  final HrLetter letter;

  @override
  State<_Acknowledgement> createState() => _AcknowledgementState();
}

class _AcknowledgementState extends State<_Acknowledgement> {
  bool _busy = false;

  Future<void> _acknowledge() async {
    final cubit = context.read<LetterCubit>();
    final confirmed = await showConfirmSheet(
      context,
      title: 'إقرار باستلام إنذار',
      message:
          'أقرّ باستلام «${widget.letter.title}» والاطلاع على ما فيه. الإقرار '
          'بالاستلام لا يعني الموافقة على مضمونه.',
      confirmLabel: 'أقرّ بالاستلام',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final submit = SubmitCubit();
    await submit.run(
      () => getIt<HrLettersRepository>().acknowledge(widget.letter.id),
    );
    final failure = submit.state.failure;
    await submit.close();
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure != null) {
      context.showError(failure.message);
      return;
    }
    context.showSuccess('سُجّل إقرارك بالاستلام');
    await cubit.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final acknowledgedAt = widget.letter.acknowledgedAt;
    if (acknowledgedAt != null) {
      return StbCard(
        padding: const EdgeInsets.all(StbSpace.s3),
        child: Row(
          children: [
            Icon(
              LucideIcons.circleCheck,
              size: 18,
              color: StbTone.success.resolve(context),
            ),
            const SizedBox(width: StbSpace.s2),
            Expanded(
              child: Text(
                'أقررت باستلامه ${context.fmt.dateTime(acknowledgedAt)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }
    return StbButton(
      label: 'أقرّ بالاستلام',
      icon: LucideIcons.fileSignature,
      isLoading: _busy,
      onPressed: _busy ? null : _acknowledge,
    );
  }
}
