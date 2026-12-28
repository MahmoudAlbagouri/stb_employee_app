import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stb_core/widgets/widgets.dart';
import 'package:stp_employee/features/requests/domain/requests_repository.dart';
import 'package:stp_employee/features/requests/presentation/widgets/request_form_scaffold.dart';

class _Requests implements RequestsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => Completer<Never>().future;
}

void main() {
  setUp(() => getIt.registerSingleton<RequestsRepository>(_Requests()));
  tearDown(getIt.reset);

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: StbTheme.dark,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RequestFormScaffold(
                  title: 'طلب',
                  formKey: GlobalKey<FormState>(),
                  submitLabel: 'إرسال',
                  successMessage: 'تم',
                  onSubmit: () => null,
                  children: const [StbTextField(label: 'السبب')],
                ),
              ),
            ),
            child: const Text('افتح'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
  }

  testWidgets('an untouched form closes at once', (tester) async {
    await open(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('افتح'), findsOneWidget);
  });

  testWidgets('a written form asks before losing what was typed', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(find.byType(TextFormField), 'ظرف عائلي');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('الخروج بلا إرسال؟'), findsOneWidget);

    await tester.tap(find.text('خروج بلا إرسال'));
    await tester.pumpAndSettle();
    expect(find.text('افتح'), findsOneWidget);
  });
}
