import 'package:flutter/material.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../requests/domain/request_decision.dart';
import '../../domain/delegation.dart';

/// صلاحيات البديل المختار: نفسها، أو قائمة محددة، أو بلا صلاحيات.
class SubstitutePermissions extends StatefulWidget {
  const SubstitutePermissions({
    required this.choice,
    required this.candidate,
    required this.options,
    required this.onChanged,
    super.key,
  });

  final SubstituteChoice choice;
  final SubstituteCandidate candidate;
  final SubstituteOptions options;
  final ValueChanged<SubstituteChoice> onChanged;

  @override
  State<SubstitutePermissions> createState() => _SubstitutePermissionsState();
}

class _SubstitutePermissionsState extends State<SubstitutePermissions> {
  var _query = '';

  /// لماذا لا يُختار هذا الوضع؛ `null` = متاح
  String? _blocked(SubstituteMode mode) {
    if (mode == SubstituteMode.none) return null;
    if (!widget.candidate.hasAccount) {
      return '${widget.candidate.name} بلا حساب دخول';
    }
    if (mode == SubstituteMode.same && !widget.options.absentCanBeCopied) {
      return 'صلاحيات ${widget.options.absentName} لا تُنسخ';
    }
    if (mode == SubstituteMode.custom && widget.options.permissions.isEmpty) {
      return 'لا تملك صلاحيات تمنحها';
    }
    return null;
  }

  Set<String> get _held => {
    for (final option in widget.options.permissions)
      if (option.held) option.name,
  };

  void _toggle(String name) {
    final next = {...widget.choice.permissions};
    if (!next.remove(name)) next.add(name);
    widget.onChanged(widget.choice.copyWith(permissions: next));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final choice = widget.choice;
    return Container(
      margin: const EdgeInsets.only(bottom: StbSpace.s3),
      padding: const EdgeInsets.all(StbSpace.s3),
      decoration: BoxDecoration(
        color: colors.surface2,
        border: Border.all(color: colors.border),
        borderRadius: StbRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StbFieldLabel('صلاحياته خلال الإجازة'),
          RadioGroup<SubstituteMode>(
            groupValue: choice.mode,
            onChanged: (mode) {
              if (mode != null) widget.onChanged(choice.copyWith(mode: mode));
            },
            child: Column(
              children: [
                for (final mode in SubstituteMode.values)
                  RadioListTile<SubstituteMode>(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: mode,
                    enabled: _blocked(mode) == null,
                    title: Text(mode.label),
                    subtitle: Text(_blocked(mode) ?? mode.hint),
                  ),
              ],
            ),
          ),
          if (choice.mode == SubstituteMode.custom) ..._custom(context),
        ],
      ),
    );
  }

  List<Widget> _custom(BuildContext context) {
    final query = _query.trim();
    final chosen = widget.choice.permissions;
    final matches = widget.options.permissions
        .where((option) => option.label.contains(query))
        .toList();
    return [
      TextField(
        onChanged: (value) => setState(() => _query = value),
        decoration: const InputDecoration(hintText: 'ابحث في الصلاحيات'),
      ),
      const SizedBox(height: StbSpace.s2),
      Row(
        children: [
          Expanded(
            child: Text(
              '${chosen.length} من ${widget.options.permissions.length}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton(
            onPressed: _held.isEmpty
                ? null
                : () => widget.onChanged(
                    widget.choice.copyWith(permissions: _held),
                  ),
            child: Text('صلاحيات الغائب (${_held.length})'),
          ),
          TextButton(
            onPressed: chosen.isEmpty
                ? null
                : () => widget.onChanged(
                    widget.choice.copyWith(permissions: const {}),
                  ),
            child: const Text('مسح'),
          ),
        ],
      ),
      for (final option in matches)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          value: chosen.contains(option.name),
          onChanged: (_) => _toggle(option.name),
          title: Text(option.label),
        ),
    ];
  }
}
