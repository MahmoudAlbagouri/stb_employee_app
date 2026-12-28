import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../domain/employee_ref.dart';

class EmployeesCubit extends ResourceCubit<List<EmployeeRef>> {
  EmployeesCubit(EmployeesRepository repository) : super(repository.active);
}

/// يختار موظفاً واحداً. `null` = أُغلقت بلا اختيار.
Future<EmployeeRef?> pickEmployee(BuildContext context) async {
  final picked = await _open(context, multiple: false, selected: const []);
  return picked?.firstOrNull;
}

/// يختار أكثر من موظف. `null` = أُغلقت بلا تغيير.
Future<List<EmployeeRef>?> pickEmployees(
  BuildContext context,
  List<EmployeeRef> selected,
) => _open(context, multiple: true, selected: selected);

Future<List<EmployeeRef>?> _open(
  BuildContext context, {
  required bool multiple,
  required List<EmployeeRef> selected,
}) => showModalBottomSheet<List<EmployeeRef>>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => BlocProvider(
    create: (_) => EmployeesCubit(getIt())..load(),
    child: FractionallySizedBox(
      heightFactor: 0.9,
      child: _Picker(multiple: multiple, initial: selected),
    ),
  ),
);

class _Picker extends StatefulWidget {
  const _Picker({required this.multiple, required this.initial});

  final bool multiple;
  final List<EmployeeRef> initial;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late final _selected = {for (final e in widget.initial) e.id: e};
  var _query = '';

  void _tap(EmployeeRef employee) {
    if (!widget.multiple) {
      Navigator.pop(context, [employee]);
      return;
    }
    setState(() {
      if (_selected.remove(employee.id) == null) {
        _selected[employee.id] = employee;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: StbSpace.s4),
          child: TextField(
            onChanged: (value) => setState(() => _query = value.trim()),
            decoration: const InputDecoration(
              hintText: 'ابحث بالاسم أو الكود أو القسم',
              prefixIcon: Icon(LucideIcons.search, size: 18),
            ),
          ),
        ),
        Expanded(
          child: ResourceView<EmployeesCubit, List<EmployeeRef>>(
            builder: (context, employees) {
              final matches = employees
                  .where((employee) => employee.matches(_query))
                  .toList();
              if (matches.isEmpty) {
                return const EmptyView(
                  title: 'لا موظف بهذا البحث',
                  icon: LucideIcons.userSearch,
                );
              }
              return ListView.builder(
                itemCount: matches.length,
                itemBuilder: (context, index) {
                  final employee = matches[index];
                  final isSelected = _selected.containsKey(employee.id);
                  return ListTile(
                    onTap: () => _tap(employee),
                    leading: StbAvatar(
                      name: employee.name,
                      imageUrl: employee.photoUrl,
                      size: 40,
                    ),
                    title: Text(employee.name),
                    subtitle: employee.subtitle.isEmpty
                        ? null
                        : Text(employee.subtitle),
                    trailing: widget.multiple
                        ? Icon(
                            isSelected
                                ? LucideIcons.squareCheck
                                : LucideIcons.square,
                            size: 20,
                            color: isSelected
                                ? colors.accent
                                : colors.textMuted,
                          )
                        : null,
                  );
                },
              );
            },
          ),
        ),
        if (widget.multiple)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(StbSpace.s4),
              child: StbButton(
                label: 'اختيار (${_selected.length})',
                icon: LucideIcons.check,
                onPressed: () =>
                    Navigator.pop(context, _selected.values.toList()),
              ),
            ),
          ),
      ],
    );
  }
}
