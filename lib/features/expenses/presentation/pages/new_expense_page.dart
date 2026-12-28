import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/utils/validators.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/expense.dart';
import 'expense_widgets.dart';

/// الحسابات، أو null إن لم تُفعَّل المحاسبة بعد.
class ExpenseSetupCubit extends ResourceCubit<ExpenseAccounts?> {
  ExpenseSetupCubit(ExpensesRepository repository)
    : super(() async {
        if (!await repository.accountingActive()) return null;
        return repository.accounts();
      });
}

/// سند صرف من الجوال لحظة الدفع، ومعه صورة إيصاله.
class NewExpensePage extends StatelessWidget {
  const NewExpensePage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => ExpenseSetupCubit(getIt())..load()),
      BlocProvider(create: (_) => SubmitCubit()),
    ],
    child: Scaffold(
      appBar: const StbPageBar(
        title: 'سند صرف',
        subtitle: 'يُقيَّد فور حفظه في دفتر اليومية',
      ),
      body: ResourceView<ExpenseSetupCubit, ExpenseAccounts?>(
        builder: (context, accounts) => accounts == null
            ? const EmptyView(
                title: 'المحاسبة غير مفعّلة',
                subtitle: 'فعّلها من لوحة التحكم ثم سجّل المصروفات من هنا',
                icon: LucideIcons.bookOpen,
              )
            : _ExpenseForm(accounts: accounts),
      ),
    ),
  );
}

class _ExpenseForm extends StatefulWidget {
  const _ExpenseForm({required this.accounts});

  final ExpenseAccounts accounts;

  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<_ExpenseForm> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _tax = TextEditingController();
  final _payee = TextEditingController();
  final _description = TextEditingController();
  final _reference = TextEditingController();

  LedgerAccount? _account;
  late LedgerAccount? _paidFrom = widget.accounts.defaultPaidFrom;
  DateTime _date = DateTime.now();
  ({Uint8List bytes, String name})? _receipt;
  bool _showAccountErrors = false;

  @override
  void dispose() {
    for (final field in [_amount, _tax, _payee, _description, _reference]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _showAccountErrors = true);
    final valid = _formKey.currentState!.validate();
    final account = _account;
    final paidFrom = _paidFrom;
    if (!valid || account == null || paidFrom == null) return;

    final repository = getIt<ExpensesRepository>();
    final receipt = _receipt;
    final reference = _reference.text.trim();
    final tax = Decimal.tryParse(_tax.text.trim());
    final submit = context.read<SubmitCubit>();
    late String number;

    await submit.run(() async {
      final receiptId = receipt == null
          ? null
          : await repository.uploadReceipt(receipt.bytes, receipt.name);
      number = await repository.record(
        NewExpense(
          date: _date,
          paidFromAccountId: paidFrom.id,
          accountId: account.id,
          payee: _payee.text.trim(),
          description: _description.text.trim(),
          amount: Decimal.parse(_amount.text.trim()),
          taxRate: tax == null || tax == Decimal.zero ? null : tax,
          reference: reference.isEmpty ? null : reference,
          receiptFileId: receiptId,
        ),
      );
    });
    if (submit.state.status != SubmitStatus.succeeded || !mounted) return;
    context
      ..showSuccess('سُجّل السند $number')
      ..pop();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    return BlocConsumer<SubmitCubit, SubmitState>(
      listener: (context, state) {
        final failure = state.failure;
        if (failure != null) context.showError(failure.message);
      },
      builder: (context, submit) => Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(StbSpace.s4),
          children: [
            StbTextField(
              label: 'المبلغ قبل الضريبة',
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: decimal,
              validator: Validators.minAmount(0.01, 'أدخل المبلغ'),
              isLtr: true,
            ),
            const SizedBox(height: StbSpace.s4),
            AccountField(
              label: 'حساب المصروف',
              accounts: widget.accounts.expenses,
              value: _account,
              errorText: _showAccountErrors && _account == null
                  ? 'اختر حساب المصروف'
                  : null,
              onChanged: (account) => setState(() => _account = account),
            ),
            const SizedBox(height: StbSpace.s4),
            AccountField(
              label: 'يُدفع من',
              accounts: widget.accounts.paidFrom,
              value: _paidFrom,
              errorText: _showAccountErrors && _paidFrom == null
                  ? 'اختر الصندوق أو البنك'
                  : null,
              onChanged: (account) => setState(() => _paidFrom = account),
            ),
            const SizedBox(height: StbSpace.s4),
            StbTextField(
              label: 'المستفيد',
              controller: _payee,
              icon: LucideIcons.store,
              validator: Validators.minLength(2, 'اكتب اسم المستفيد'),
            ),
            const SizedBox(height: StbSpace.s4),
            StbTextField(
              label: 'البيان',
              controller: _description,
              validator: Validators.minLength(2, 'اكتب بيان المصروف'),
            ),
            const SizedBox(height: StbSpace.s4),
            StbDateField(
              label: 'التاريخ',
              value: _date,
              firstDate: DateTime(now.year - 1),
              lastDate: now,
              onChanged: (date) => setState(() => _date = date),
            ),
            const SizedBox(height: StbSpace.s4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: StbTextField(
                    label: 'الضريبة % (اختياري)',
                    controller: _tax,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: decimal,
                    isLtr: true,
                  ),
                ),
                const SizedBox(width: StbSpace.s3),
                Expanded(
                  child: StbTextField(
                    label: 'رقم الإيصال (اختياري)',
                    controller: _reference,
                    isLtr: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: StbSpace.s4),
            ReceiptPicker(
              image: _receipt?.bytes,
              onChanged: (receipt) => setState(() => _receipt = receipt),
            ),
            const SizedBox(height: StbSpace.s6),
            StbButton(
              label: 'حفظ السند',
              icon: LucideIcons.receipt,
              shine: true,
              isLoading: submit.isSubmitting,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
