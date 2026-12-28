import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/network/access_sync.dart';
import 'package:stb_core/session/session_manager.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stp_employee/features/auth/data/auth_repository_impl.dart';
import 'package:stp_employee/features/auth/domain/auth_repository.dart';
import 'package:stp_employee/features/auth/presentation/pages/change_password_page.dart';

import '../support/fake_api.dart';
import '../support/fixtures.dart';

class _MockAuth extends Mock implements AuthRepository {}

void main() {
  late _MockAuth repository;

  setUp(() {
    repository = _MockAuth();
    getIt.registerSingleton<AuthRepository>(repository);
  });

  tearDown(getIt.reset);

  /// «ملفي» ← الشاشة: الرجوع بعد النجاح يعيد لـ «ملفي»
  Future<void> open(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/change-password'),
              child: const Text('ملفي'),
            ),
          ),
        ),
        GoRoute(
          path: '/change-password',
          builder: (_, _) => const ChangePasswordPage(),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: StbTheme.light, routerConfig: router),
    );
    await tester.tap(find.text('ملفي'));
    await tester.pumpAndSettle();
  }

  Future<void> fill(
    WidgetTester tester, {
    required String current,
    required String next,
    required String confirm,
  }) async {
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), current);
    await tester.enterText(fields.at(1), next);
    await tester.enterText(fields.at(2), confirm);
    await tester.tap(find.text('حفظ كلمة المرور'));
    await tester.pumpAndSettle();
  }

  testWidgets('a mismatched confirmation never reaches the server', (
    tester,
  ) async {
    await open(tester);
    await fill(
      tester,
      current: 'secret123',
      next: 'newSecret456',
      confirm: 'newSecret457',
    );

    expect(find.text('لا يطابق كلمة المرور الجديدة'), findsOneWidget);
    verifyNever(
      () => repository.changePassword(
        currentPassword: any(named: 'currentPassword'),
        newPassword: any(named: 'newPassword'),
      ),
    );
  });

  testWidgets('the same password as the current one is refused here', (
    tester,
  ) async {
    await open(tester);
    await fill(
      tester,
      current: 'secret123',
      next: 'secret123',
      confirm: 'secret123',
    );

    expect(
      find.text('هي نفس كلمة المرور الحالية — اختر غيرها'),
      findsOneWidget,
    );
  });

  testWidgets('a valid change is sent, and the page closes', (tester) async {
    when(
      () => repository.changePassword(
        currentPassword: any(named: 'currentPassword'),
        newPassword: any(named: 'newPassword'),
      ),
    ).thenAnswer((_) async {});

    await open(tester);
    await fill(
      tester,
      current: 'secret123',
      next: 'newSecret456',
      confirm: 'newSecret456',
    );

    verify(
      () => repository.changePassword(
        currentPassword: 'secret123',
        newPassword: 'newSecret456',
      ),
    ).called(1);
    expect(find.byType(ChangePasswordPage), findsNothing);
    expect(find.text('ملفي'), findsOneWidget);
  });

  test('the repository posts both passwords to the server', () async {
    final adapter = FakeAdapter(
      (_) => jsonResponse(
        200,
        envelope({'message': 'تم تغيير كلمة المرور', 'signedOutSessions': 1}),
      ),
    );
    final api = fakeApi(adapter);
    final sessions = SessionManager(MemoryTokenStorage(tokensFor('u1')));
    await AuthRepositoryImpl(
      api,
      sessions,
      AccessSync(sessions, api),
    ).changePassword(currentPassword: 'secret123', newPassword: 'newSecret456');

    final sent = adapter.requests.single;
    expect(sent.method, 'POST');
    expect(sent.path, endsWith('/auth/change-password'));
    final body = sent.data is String
        ? jsonDecode(sent.data as String)
        : sent.data;
    expect(body, {
      'currentPassword': 'secret123',
      'newPassword': 'newSecret456',
    });
  });
}
