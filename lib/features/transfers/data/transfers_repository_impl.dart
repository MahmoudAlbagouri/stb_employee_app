import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../domain/stock_transfer.dart';

class TransfersRepositoryImpl implements TransfersRepository {
  const TransfersRepositoryImpl(this._api);

  final ApiClient _api;

  static const _inTransit = 'in_transit';

  @override
  Future<List<StockTransfer>> inTransit() async {
    final page = await _api.getMap(
      '/inventory/transfers',
      query: {'status': _inTransit, 'limit': 100},
    );
    return page.mapList('data').map(_map).toList();
  }

  @override
  Future<int> inTransitCount() async {
    final page = await _api.getMap(
      '/inventory/transfers',
      query: {'status': _inTransit, 'limit': 1},
    );
    return page.integer('total');
  }

  @override
  Future<TransferDetail> transfer(String id) async {
    final json = await _api.getMap('/inventory/transfers/$id');
    final lines = json.mapList('lines');
    return TransferDetail(
      transfer: _map({...json, 'linesCount': lines.length}),
      lines: [
        for (final line in lines)
          TransferLine(
            productId: line.str('productId'),
            product: line.obj('product').str('name', 'صنف'),
            unit: line.obj('product').obj('baseUnit').str('name'),
            quantity: line.doubleOrNull('quantity') ?? 0,
          ),
      ],
    );
  }

  @override
  Future<void> receive(
    String id, {
    Map<String, num> received = const {},
    TransferShortageReason? shortageReason,
  }) => _api.post(
    '/inventory/transfers/$id/receive',
    body: {
      if (received.isNotEmpty)
        'lines': [
          for (final entry in received.entries)
            {
              'productId': entry.key,
              'receivedQuantity': entry.value,
              if (shortageReason != null) 'shortageReason': shortageReason.wire,
            },
        ],
    },
  );

  StockTransfer _map(JsonMap json) => StockTransfer(
    id: json.str('id'),
    number: json.str('number'),
    from: json.obj('fromWarehouse').str('name'),
    to: json.obj('toWarehouse').str('name'),
    linesCount: json.integer('linesCount'),
    sentAt: json.instant('sentAt'),
    note: json.strOrNull('note'),
  );
}
