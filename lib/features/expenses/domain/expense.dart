import 'package:decimal/decimal.dart';

/// حساب من شجرة الحسابات يصلح للقيد عليه (فرعي فعّال).
class LedgerAccount {
  const LedgerAccount({
    required this.id,
    required this.code,
    required this.name,
    this.systemKey,
  });

  final String id;
  final String code;
  final String name;
  final String? systemKey;

  String get label => '$code — $name';
}

/// حسابات سند الصرف: المصروفات، وما يُدفع منه (صندوق، بنك...).
class ExpenseAccounts {
  const ExpenseAccounts({required this.expenses, required this.paidFrom});

  final List<LedgerAccount> expenses;
  final List<LedgerAccount> paidFrom;

  /// الصندوق إن وُجد
  LedgerAccount? get defaultPaidFrom =>
      paidFrom.where((a) => a.systemKey == 'cash').firstOrNull ??
      paidFrom.firstOrNull;
}

class NewExpense {
  const NewExpense({
    required this.date,
    required this.paidFromAccountId,
    required this.accountId,
    required this.payee,
    required this.description,
    required this.amount,
    this.taxRate,
    this.reference,
    this.receiptFileId,
  });

  final DateTime date;
  final String paidFromAccountId;
  final String accountId;
  final String payee;
  final String description;

  /// قبل الضريبة
  final Decimal amount;

  /// نسبة مئوية
  final Decimal? taxRate;
  final String? reference;
  final String? receiptFileId;
}

abstract interface class ExpensesRepository {
  /// سند الصرف يُقيَّد فوراً: لا يُسجَّل قبل تفعيل المحاسبة.
  Future<bool> accountingActive();

  Future<ExpenseAccounts> accounts();

  /// يرفع صورة الإيصال ويعيد معرّفها.
  Future<String> uploadReceipt(List<int> bytes, String filename);

  /// يعيد رقم السند (PV-…).
  Future<String> record(NewExpense expense);
}
