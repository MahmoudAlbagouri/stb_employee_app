import 'package:intl/intl.dart';
import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../domain/expense.dart';

class ExpensesRepositoryImpl implements ExpensesRepository {
  const ExpensesRepositoryImpl(this._api);

  final ApiClient _api;

  /// حسابات لها دفاتر مساعدة: تتحرك بمستنداتها لا بسند صرف (كالويب)
  static const _subledgers = {
    'receivables',
    'payables',
    'inventory',
    'courier_receivable',
    'employee_advances',
    'employee_loans',
    'vat_input',
    'vat_output',
  };

  @override
  Future<bool> accountingActive() async =>
      (await _api.getMap('/accounting/status')).flag('active');

  @override
  Future<ExpenseAccounts> accounts() async {
    final rows = await _api.getList('/accounting/accounts');
    final postable = rows.where(
      (row) =>
          !row.flag('isGroup') &&
          row.flag('isActive') &&
          !_subledgers.contains(row.strOrNull('systemKey')),
    );
    LedgerAccount map(JsonMap row) => LedgerAccount(
      id: row.str('id'),
      code: row.str('code'),
      name: row.str('name'),
      systemKey: row.strOrNull('systemKey'),
    );
    return ExpenseAccounts(
      expenses: [
        for (final row in postable)
          if (row.str('type') == 'expense') map(row),
      ],
      paidFrom: [
        for (final row in postable)
          if (row.str('type') == 'asset') map(row),
      ],
    );
  }

  @override
  Future<String> uploadReceipt(List<int> bytes, String filename) async {
    final files = await _api.upload(
      '/files/expense',
      bytes: bytes,
      filename: filename,
    );
    return files.first.str('id');
  }

  @override
  Future<String> record(NewExpense expense) async {
    final json = await _api.postMap(
      '/accounting/expenses',
      body: {
        'date': DateFormat('yyyy-MM-dd').format(expense.date),
        'paidFromAccountId': expense.paidFromAccountId,
        'payee': expense.payee,
        'description': expense.description,
        'reference': ?expense.reference,
        'receiptFileId': ?expense.receiptFileId,
        'lines': [
          {
            'accountId': expense.accountId,
            // الحد مع السيرفر رقم JSON، كبقية النماذج
            'amount': expense.amount.toDouble(),
            'taxRate': ?expense.taxRate?.toDouble(),
          },
        ],
      },
    );
    return json.str('number');
  }
}
