import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';
import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../domain/dashboard_overview.dart';
import '../domain/dashboard_repository.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  const DashboardRepositoryImpl(this._api);

  final ApiClient _api;

  /// أسماء طرق الدفع كما في رئيسية الويب
  static const _methods = {
    'cash': 'نقدي',
    'card': 'شبكة / بطاقة',
    'bank_transfer': 'تحويل بنكي',
    'cheque': 'شيك',
    'courier': 'تحصيل عبر التوصيل',
  };

  static final _day = DateFormat('yyyy-MM-dd');

  @override
  Future<DashboardOverview> overview(
    DashboardPeriod period, {
    String? branchId,
  }) async {
    final json = await _api.getMap(
      '/dashboard/overview',
      query: {
        if (period.isCustom) ...{
          'from': _day.format(period.from!),
          'to': _day.format(period.to!),
        } else
          'days': period.days,
        'branchId': ?branchId,
      },
    );
    final range = json.obj('range');
    return DashboardOverview(
      from: range.day('from') ?? DateTime.now(),
      to: range.day('to') ?? DateTime.now(),
      days: range.integer('days'),
      branchId: json.strOrNull('branchId'),
      branches: [
        for (final row in json.mapList('branches'))
          NamedId(row.str('id'), row.str('name')),
      ],
      sales: _mapOrNull(json, 'sales', _sales),
      purchasing: _mapOrNull(json, 'purchasing', _purchasing),
      inventory: _mapOrNull(json, 'inventory', _inventory),
      hr: _mapOrNull(json, 'hr', _hr),
      attendance: _mapOrNull(json, 'attendance', _attendance),
    );
  }

  T? _mapOrNull<T>(JsonMap json, String key, T Function(JsonMap) map) {
    final section = json.mapOrNull(key);
    return section == null ? null : map(section);
  }

  List<NamedAmount> _named(
    JsonMap json,
    String key, {
    String name = 'name',
    String total = 'total',
    String? count,
  }) => [
    for (final row in json.mapList(key))
      NamedAmount(
        row.str(name),
        row.money(total),
        count: count == null ? null : row.doubleOrNull(count),
      ),
  ];

  SalesOverview _sales(JsonMap json) {
    final cashiers = json['cashiers'] == null
        ? null
        : _named(json, 'cashiers', count: 'invoices');
    return SalesOverview(
      total: json.money('total'),
      previousTotal: json.money('previousTotal'),
      invoices: json.integer('invoices'),
      previousInvoices: json.integer('previousInvoices'),
      subtotal: json.money('subtotal'),
      grossProfit: json.money('grossProfit'),
      previousGrossProfit: json.money('previousGrossProfit'),
      returnsTotal: json.money('returnsTotal'),
      receivables: json.money('receivables'),
      daily: [
        for (final row in json.mapList('daily'))
          DailySales(row.day('date') ?? DateTime.now(), row.money('total')),
      ],
      previousDaily: _amounts(json['previousDaily']),
      byHour: [for (final row in json.mapList('byHour')) row.money('total')],
      byCategory: _named(json, 'byCategory'),
      paymentMethods: [
        for (final row in json.mapList('paymentMethods'))
          NamedAmount(
            _methods[row.str('method')] ?? row.str('method'),
            row.money('amount'),
          ),
      ],
      topProducts: _named(json, 'topProducts', count: 'quantity'),
      topCustomers: _named(json, 'topCustomers', count: 'invoices'),
      topDebtors: _named(json, 'topDebtors'),
      branches: _named(json, 'branches', count: 'invoices'),
      cashiers: cashiers,
      openShifts: json.intOrNull('openShifts'),
    );
  }

  List<Decimal> _amounts(Object? list) => [
    if (list is List)
      for (final value in list) Decimal.tryParse('$value') ?? Decimal.zero,
  ];

  PurchasingOverview _purchasing(JsonMap json) => PurchasingOverview(
    total: json.money('total'),
    previousTotal: json.money('previousTotal'),
    invoices: json.integer('invoices'),
    payables: json.money('payables'),
    topSuppliers: _named(json, 'topSuppliers'),
  );

  InventoryOverview _inventory(JsonMap json) => InventoryOverview(
    value: json.money('value'),
    items: json.integer('items'),
    low: json.integer('low'),
    negative: json.integer('negative'),
    lowStock: [
      for (final row in json.mapList('lowStock'))
        LowStockItem(
          product: row.str('product'),
          warehouse: row.str('warehouse'),
          quantity: row.doubleOrNull('quantity') ?? 0,
          minQuantity: row.doubleOrNull('minQuantity') ?? 0,
        ),
    ],
  );

  HrOverview _hr(JsonMap json) {
    final employees = json.obj('employees');
    final pending = json.obj('pending');
    final alerts = json.obj('alerts');
    List<NamedAmount> counts(String key) => [
      for (final row in json.mapList(key))
        NamedAmount(
          row.str('name'),
          Decimal.fromInt(row.integer('count')),
          count: row.integer('count'),
        ),
    ];
    return HrOverview(
      active: employees.integer('active'),
      inactive: employees.integer('inactive'),
      departments: counts('departments'),
      branches: counts('branches'),
      pending: {
        for (final key in const [
          'leaves',
          'advances',
          'loans',
          'bonuses',
          'deductions',
        ])
          key: pending.integer(key),
      },
      contractsEnding: alerts.integer('contractsEnding'),
      residencyExpiring: alerts.integer('residencyExpiring'),
      onLeaveToday: alerts.integer('onLeaveToday'),
      newHires: alerts.integer('newHires'),
      payroll: json['payroll'] == null
          ? null
          : [
              for (final row in json.mapList('payroll'))
                PayrollRunTotal(
                  month: row.integer('month'),
                  year: row.integer('year'),
                  total: row.money('total'),
                  paid: row.flag('paid'),
                ),
            ],
    );
  }

  AttendanceToday _attendance(JsonMap json) => AttendanceToday(
    present: json.integer('present'),
    late: json.integer('late'),
    onLeave: json.integer('onLeave'),
    absent: json.integer('absent'),
  );
}
