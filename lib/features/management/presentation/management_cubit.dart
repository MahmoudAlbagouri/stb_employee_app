import 'package:stb_core/state/resource_cubit.dart';

import '../../../core/access/capabilities.dart';
import '../../purchases/domain/purchase_draft.dart';
import '../../transfers/domain/stock_transfer.dart';

/// ما ينتظر في كل إجراء، لشارة عدده على بطاقته.
class ManagementCounts {
  const ManagementCounts({
    this.purchaseDrafts = 0,
    this.transfersInTransit = 0,
  });

  final int purchaseDrafts;
  final int transfersInTransit;
}

class ManagementCubit extends ResourceCubit<ManagementCounts> {
  ManagementCubit(
    PurchasesRepository purchases,
    TransfersRepository transfers,
    Capabilities Function() capabilities,
  ) : super(() async {
        final can = capabilities();
        final counts = await Future.wait([
          can.approvesPurchases ? purchases.draftsCount() : Future.value(0),
          can.receivesTransfers ? transfers.inTransitCount() : Future.value(0),
        ]);
        return ManagementCounts(
          purchaseDrafts: counts[0],
          transfersInTransit: counts[1],
        );
      });
}
