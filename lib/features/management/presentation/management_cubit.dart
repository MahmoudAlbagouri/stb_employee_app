import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/state/resource_cubit.dart';

import '../../../core/access/capabilities.dart';
import '../../hr_followup/domain/hr_followup.dart';
import '../../purchases/domain/purchase_draft.dart';
import '../../transfers/domain/stock_transfer.dart';

/// ما ينتظر في كل إجراء، لشارة عدده على بطاقته.
class ManagementCounts {
  const ManagementCounts({
    this.purchaseDrafts = 0,
    this.transfersInTransit = 0,
    this.followups = 0,
  });

  final int purchaseDrafts;
  final int transfersInTransit;
  final int followups;
}

class ManagementCubit extends ResourceCubit<ManagementCounts> {
  ManagementCubit(
    PurchasesRepository purchases,
    TransfersRepository transfers,
    HrFollowupRepository followup,
    Capabilities Function() capabilities,
  ) : super(() async {
        final can = capabilities();
        final counts = await Future.wait([
          can.approvesPurchases ? purchases.draftsCount() : Future.value(0),
          can.receivesTransfers ? transfers.inTransitCount() : Future.value(0),
          can.seesHrFollowup ? _followups(followup) : Future.value(0),
        ]);
        return ManagementCounts(
          purchaseDrafts: counts[0],
          transfersInTransit: counts[1],
          followups: counts[2],
        );
      });

  /// سيرفر لم يُحدَّث بعد لا يعرف المسار: بلا شارة، وبقية الأعداد تظهر
  static Future<int> _followups(HrFollowupRepository repository) async {
    try {
      return (await repository.followup()).total;
    } on AppFailure {
      return 0;
    }
  }
}
