import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../attendance/presentation/widgets/attendance_status_ui.dart';
import '../../domain/org_node.dart';
import '../widgets/org_node_sheet.dart';

class OrgChartCubit extends ResourceCubit<OrgTree> {
  OrgChartCubit(OrgChartRepository repository) : super(repository.tree);
}

/// الهيكل التنظيمي: من يتبع من، وحالة كل واحد اليوم، والاتصال به بضغطة.
class OrgChartPage extends StatelessWidget {
  const OrgChartPage({this.focusId, super.key});

  /// موظف يُفتح مكانه وبطاقته (من إشعار)
  final String? focusId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => OrgChartCubit(getIt())..load(),
    child: _View(focusId: focusId),
  );
}

class _View extends StatefulWidget {
  const _View({this.focusId});

  final String? focusId;

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  final _expanded = <String>{};
  var _query = '';
  bool _prepared = false;

  /// أول وصول للبيانات: القمة مفتوحة، ومسار الموظف المطلوب مفتوح وبطاقته.
  void _prepare(OrgTree tree) {
    if (_prepared) return;
    _prepared = true;
    final focus = widget.focusId;
    final node = focus == null ? null : tree.find(focus);
    setState(() {
      _expanded
        ..addAll(tree.roots.map((root) => root.id))
        ..addAll(node == null ? const <String>{} : tree.pathTo(node.id));
    });
    if (node != null) unawaited(showOrgNodeSheet(context, tree, node));
  }

  void _toggle(String id) => setState(() {
    if (!_expanded.remove(id)) _expanded.add(id);
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const StbPageBar(
      title: 'الهيكل التنظيمي',
      subtitle: 'من يتبع من، وحالة اليوم',
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: StbSpace.s4,
            vertical: StbSpace.s2,
          ),
          child: TextField(
            onChanged: (value) => setState(() => _query = value.trim()),
            decoration: const InputDecoration(
              hintText: 'ابحث بالاسم أو المسمى أو القسم',
              prefixIcon: Icon(LucideIcons.search, size: 18),
            ),
          ),
        ),
        Expanded(
          child: BlocListener<OrgChartCubit, ResourceState<OrgTree>>(
            listener: (_, state) {
              final tree = state.dataOrNull;
              if (tree != null) _prepare(tree);
            },
            child: ResourceView<OrgChartCubit, OrgTree>(
              isEmpty: (tree) => tree.nodes.isEmpty,
              empty: const EmptyView(
                title: 'لا موظفين في الهيكل',
                icon: LucideIcons.network,
              ),
              builder: (context, tree) {
                final rows = _query.isEmpty
                    ? tree.rows(_expanded)
                    : [
                        for (final node in tree.nodes)
                          if (node.matches(_query)) (node: node, depth: 0),
                      ];
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: StbSpace.s8),
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final (:node, :depth) = rows[index];
                    return _NodeRow(
                      node: node,
                      depth: depth,
                      teamSize: tree.teamOf(node.id).length,
                      isExpanded: _expanded.contains(node.id),
                      canExpand: _query.isEmpty,
                      onToggle: () => _toggle(node.id),
                      onTap: () => showOrgNodeSheet(context, tree, node),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    ),
  );
}

class _NodeRow extends StatelessWidget {
  const _NodeRow({
    required this.node,
    required this.depth,
    required this.teamSize,
    required this.isExpanded,
    required this.canExpand,
    required this.onToggle,
    required this.onTap,
  });

  /// هيكل عميق لا يدفع الأسماء خارج الشاشة
  static const _maxIndent = 5;

  final OrgNode node;
  final int depth;
  final int teamSize;
  final bool isExpanded;
  final bool canExpand;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final status = node.attendance;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          StbSpace.s2 + depth.clamp(0, _maxIndent) * StbSpace.s5,
          StbSpace.s1,
          StbSpace.s4,
          StbSpace.s1,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 36,
              child: teamSize > 0 && canExpand
                  ? IconButton(
                      tooltip: isExpanded ? 'طي الفريق' : 'عرض الفريق',
                      padding: EdgeInsets.zero,
                      onPressed: onToggle,
                      icon: Icon(
                        isExpanded
                            ? LucideIcons.chevronDown
                            : LucideIcons.chevronLeft,
                        size: 18,
                        color: colors.textMuted,
                      ),
                    )
                  : null,
            ),
            StbAvatar(name: node.name, imageUrl: node.photoUrl, size: 36),
            const SizedBox(width: StbSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    node.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge,
                  ),
                  if (node.subtitle.isNotEmpty)
                    Text(
                      node.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            if (teamSize > 0)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: StbSpace.s2),
                child: Text('$teamSize', style: textTheme.labelSmall),
              ),
            ?status?.badge(isToday: true),
          ],
        ),
      ),
    );
  }
}
