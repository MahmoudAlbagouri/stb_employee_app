import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../domain/employee_profile.dart';
import '../cubit/profile_cubit.dart';
import '../widgets/bonuses_card.dart';
import '../widgets/profile_cards.dart';
import '../widgets/settings_card.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final showPayslips = context.select(
      (Capabilities capabilities) => capabilities.seesPayslips,
    );

    return Scaffold(
      appBar: const StbPageBar(title: 'ملفي الشخصي'),
      body: ResourceView<ProfileCubit, EmployeeProfile>(
        builder: (context, profile) {
          final contract = profile.contract;
          final balance = profile.leaveBalance;
          final bonuses = profile.bonuses;
          return ListView(
            padding: const EdgeInsets.all(StbSpace.s4),
            children: staggered([
              ProfileHeaderCard(profile: profile),
              if (balance != null) ...[
                const SizedBox(height: StbSpace.s4),
                LeaveBalanceCard(balance: balance),
              ],
              if (profile.salary != null) ...[
                const SizedBox(height: StbSpace.s4),
                SalaryCard(profile: profile),
              ],
              if (bonuses != null) ...[
                const SizedBox(height: StbSpace.s4),
                BonusesCard(bonuses: bonuses),
              ],
              if (contract != null) ...[
                const SizedBox(height: StbSpace.s4),
                ContractCard(contract: contract),
              ],
              const SizedBox(height: StbSpace.s4),
              SettingsCard(showPayslips: showPayslips),
            ]),
          );
        },
      ),
    );
  }
}
