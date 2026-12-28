import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../requests/domain/request_decision.dart';
import '../../domain/delegation.dart';
import 'substitute_permissions.dart';

/// نتيجة الاختيار: بديل، أو «بلا بديل» صراحة ([choice] فارغ).
class SubstitutePick {
  const SubstitutePick(this.choice);

  final SubstituteChoice? choice;
}

class _OptionsCubit extends ResourceCubit<SubstituteOptions> {
  _OptionsCubit(super.fetch);
}

/// يفتح شاشة اختيار البديل. `null` = أُغلقت بلا تغيير.
Future<SubstitutePick?> pickSubstitute(
  BuildContext context, {
  required Future<SubstituteOptions> Function() load,
  SubstituteChoice? initial,
}) => showModalBottomSheet<SubstitutePick>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => BlocProvider(
    create: (_) => _OptionsCubit(load)..load(),
    child: FractionallySizedBox(
      heightFactor: 0.92,
      child: _Picker(initial: initial),
    ),
  ),
);

class _Picker extends StatefulWidget {
  const _Picker({this.initial});

  final SubstituteChoice? initial;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late SubstituteChoice? _choice = widget.initial;
  var _query = '';

  void _select(SubstituteCandidate? candidate, SubstituteOptions options) {
    setState(() {
      if (candidate == null) {
        _choice = null;
        return;
      }
      // الافتراضي كالويب: نفس الصلاحيات إن أمكن نسخها ومنحها
      final copies = candidate.hasAccount && options.absentCanBeCopied;
      _choice = SubstituteChoice(
        employeeId: candidate.id,
        name: candidate.name,
        mode: copies ? SubstituteMode.same : SubstituteMode.none,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final choice = _choice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: StbSpace.page,
          child: Text('الموظف البديل', style: textTheme.titleMedium),
        ),
        Expanded(
          child: ResourceView<_OptionsCubit, SubstituteOptions>(builder: _list),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(StbSpace.s4),
            child: StbButton(
              label: choice == null ? 'بلا بديل' : 'اختيار ${choice.name}',
              icon: LucideIcons.check,
              onPressed: choice != null && !choice.isComplete
                  ? null
                  : () => Navigator.pop(context, SubstitutePick(choice)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _list(BuildContext context, SubstituteOptions options) {
    final query = _query.trim();
    final matches = options.candidates
        .where((candidate) => candidate.matches(query))
        .toList();
    final choice = _choice;
    final chosen = choice == null
        ? null
        : options.candidates
              .where((candidate) => candidate.id == choice.employeeId)
              .firstOrNull;

    return ListView(
      padding: const EdgeInsets.all(StbSpace.s4),
      children: [
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(
            hintText: 'ابحث بالاسم أو الكود أو القسم',
            prefixIcon: Icon(LucideIcons.search, size: 18),
          ),
        ),
        const SizedBox(height: StbSpace.s2),
        _Row(
          title: 'بلا بديل',
          isSelected: choice == null,
          onTap: () => _select(null, options),
        ),
        for (final candidate in matches)
          _Row(
            title: candidate.name,
            subtitle: [
              ?candidate.jobTitle,
              ?candidate.departmentName,
            ].join(' · '),
            badge: switch (candidate) {
              SubstituteCandidate(onLeave: true) => const StbBadge(
                label: 'في إجازة',
                tone: StbTone.warning,
              ),
              SubstituteCandidate(hasAccount: false) => const StbBadge(
                label: 'بلا حساب',
                tone: StbTone.neutral,
              ),
              SubstituteCandidate(isManager: true) => const StbBadge(
                label: 'مديره',
                tone: StbTone.accent,
              ),
              SubstituteCandidate(isTeammate: true) => const StbBadge(
                label: 'من فريقه',
                tone: StbTone.info,
              ),
              _ => null,
            },
            isSelected: candidate.id == choice?.employeeId,
            onTap: candidate.onLeave ? null : () => _select(candidate, options),
            // صلاحياته تحت اسمه مباشرة: لا تضيع أسفل قائمة طويلة
            child: candidate.id == chosen?.id && choice != null
                ? SubstitutePermissions(
                    choice: choice,
                    candidate: candidate,
                    options: options,
                    onChanged: (next) => setState(() => _choice = next),
                  )
                : null,
          ),
        if (matches.isEmpty)
          Padding(
            padding: const EdgeInsets.all(StbSpace.s4),
            child: Text(
              'لا نتائج لهذا البحث',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.isSelected,
    required this.onTap,
    this.subtitle,
    this.badge,
    this.child,
  });

  final String title;
  final String? subtitle;
  final Widget? badge;
  final bool isSelected;
  final VoidCallback? onTap;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final subtitle = this.subtitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          enabled: onTap != null,
          onTap: onTap,
          leading: Icon(
            isSelected ? LucideIcons.circleCheck : LucideIcons.circle,
            size: 20,
            color: isSelected ? colors.accent : colors.textMuted,
          ),
          title: Text(title),
          subtitle: subtitle == null || subtitle.isEmpty
              ? null
              : Text(subtitle),
          trailing: badge,
        ),
        ?child,
      ],
    );
  }
}
