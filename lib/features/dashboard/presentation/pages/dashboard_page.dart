import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../cubit/dashboard_cubit.dart';
import '../widgets/dashboard_view.dart';

/// لوحة الشركة كاملة: ما يظهر منها يحدده السيرفر بصلاحيات المستخدم.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<DashboardCubit>()..load(),
    child: Builder(
      builder: (context) => Scaffold(
        appBar: const StbPageBar(
          title: 'لوحة الشركة',
          subtitle: 'المبيعات والمخزون والموظفون',
        ),
        body: RefreshIndicator(
          onRefresh: context.read<DashboardCubit>().refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              StbSpace.s4,
              StbSpace.s2,
              StbSpace.s4,
              StbSpace.s8,
            ),
            children: const [DashboardView()],
          ),
        ),
      ),
    ),
  );
}
