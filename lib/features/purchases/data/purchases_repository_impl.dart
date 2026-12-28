import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../domain/purchase_draft.dart';

class PurchasesRepositoryImpl implements PurchasesRepository {
  const PurchasesRepositoryImpl(this._api);

  final ApiClient _api;

  static const _draft = 'draft';

  @override
  Future<List<PurchaseDraft>> drafts() async {
    final page = await _api.getMap(
      '/purchasing/invoices',
      query: {'status': _draft, 'limit': 100},
    );
    return page.mapList('data').map(_map).toList();
  }

  @override
  Future<int> draftsCount() async {
    final page = await _api.getMap(
      '/purchasing/invoices',
      query: {'status': _draft, 'limit': 1},
    );
    return page.integer('total');
  }

  @override
  Future<PurchaseDraftDetail> draft(String id) async {
    final json = await _api.getMap('/purchasing/invoices/$id');
    final lines = json.mapList('lines');
    return PurchaseDraftDetail(
      draft: _map({...json, 'linesCount': lines.length}),
      lines: [
        for (final line in lines)
          PurchaseLine(
            product: line.obj('product').str('name', 'صنف'),
            unit: line.obj('unit').str('name'),
            quantity: line.doubleOrNull('quantity') ?? 0,
            unitPrice: line.money('unitPrice'),
            total: line.money('total'),
          ),
      ],
      subtotal: json.money('subtotal'),
      discountTotal: json.money('discountTotal'),
      taxTotal: json.money('taxTotal'),
    );
  }

  @override
  Future<void> approve(String id) => _api.post('/purchasing/invoices/$id/post');

  PurchaseDraft _map(JsonMap json) => PurchaseDraft(
    id: json.str('id'),
    number: json.str('number'),
    supplier: json.obj('supplier').str('name', 'مورد'),
    warehouse: json.obj('warehouse').str('name'),
    total: json.money('total'),
    linesCount: json.integer('linesCount'),
    invoiceDate: json.day('invoiceDate'),
    supplierReference: json.strOrNull('supplierReference'),
    note: json.strOrNull('note'),
  );
}
