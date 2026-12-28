import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stb_core/session/session_manager.dart';
import 'package:stp_employee/app/router/app_router.dart';
import 'package:stp_employee/core/access/capabilities.dart';
import 'package:stp_employee/core/routing/app_routes.dart';
import 'package:stp_employee/features/auth/data/version_compare.dart';
import 'package:stp_employee/features/auth/domain/auth_repository.dart';
import 'package:stp_employee/features/auth/presentation/bloc/auth_bloc.dart';

import '../support/fixtures.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;

  setUp(() {
    repository = MockAuthRepository();
    when(repository.isUpdateRequired).thenAnswer((_) async => false);
    when(repository.planFeatures).thenAnswer((_) async => {'leaves_module'});
    when(repository.teamSize).thenAnswer((_) async => 0);
  });

  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'no saved session goes to login',
      build: () => AuthBloc(repository, SessionManager(MemoryTokenStorage())),
      act: (bloc) => bloc.add(const AuthStarted()),
      wait: const Duration(milliseconds: 20),
      expect: () => const [Unauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'an outdated app stops before touching the session',
      setUp: () =>
          when(repository.isUpdateRequired).thenAnswer((_) async => true),
      build: () => AuthBloc(
        repository,
        SessionManager(MemoryTokenStorage(tokensFor('u1'))),
      ),
      act: (bloc) => bloc.add(const AuthStarted()),
      wait: const Duration(milliseconds: 20),
      expect: () => const [AuthUpdateRequired()],
    );

    test(
      'a saved session opens at once, then gains the plan features',
      () async {
        final bloc = AuthBloc(
          repository,
          SessionManager(MemoryTokenStorage(tokensFor('u1'))),
        );
        final states = <AuthState>[];
        final subscription = bloc.stream.listen(states.add);

        bloc.add(const AuthStarted());
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(states, hasLength(2));
        expect((states[0] as Authenticated).capabilities.features, isNull);
        expect((states[1] as Authenticated).capabilities.features, {
          'leaves_module',
        });
        await subscription.cancel();
        await bloc.close();
      },
    );

    test('a hierarchy manager is known once the team size arrives', () async {
      when(repository.teamSize).thenAnswer((_) async => 4);
      final bloc = AuthBloc(
        repository,
        SessionManager(MemoryTokenStorage(tokensFor('u1'))),
      )..add(const AuthStarted());

      final state = await bloc.stream.firstWhere(
        (state) => state is Authenticated && state.capabilities.decidesRequests,
      );
      expect((state as Authenticated).capabilities.teamSize, 4);
      expect(state.capabilities.seesManagement, isTrue);
      await bloc.close();
    });

    test('an unreachable server does not hide the team it knew', () async {
      when(repository.teamSize).thenAnswer((_) async => null);
      final bloc = AuthBloc(
        repository,
        SessionManager(MemoryTokenStorage(tokensFor('u1'))),
      )..add(const AuthStarted());
      final state = await bloc.stream.firstWhere(
        (state) =>
            state is Authenticated && state.capabilities.features != null,
      );
      expect((state as Authenticated).capabilities.teamSize, 0);
      await bloc.close();
    });

    test('a user who did not accept the disclaimer goes there first', () async {
      final bloc = AuthBloc(
        repository,
        SessionManager(
          MemoryTokenStorage(tokensFor('u1', disclaimerAccepted: false)),
        ),
      )..add(const AuthStarted());

      await expectLater(bloc.stream, emits(const DisclaimerRequired()));
      await bloc.close();
    });

    test('a session the server ended reaches the UI by itself', () async {
      final sessions = SessionManager(MemoryTokenStorage(tokensFor('u1')));
      final bloc = AuthBloc(repository, sessions)..add(const AuthStarted());
      await bloc.stream.firstWhere((state) => state is Authenticated);

      await sessions.clear();

      await expectLater(bloc.stream, emitsThrough(const Unauthenticated()));
      await bloc.close();
    });
  });

  group('redirectFor', () {
    final authenticated = Authenticated(
      Capabilities(sessionFor(employeeId: 'e1')),
    );

    test('waits on the splash until the session is known', () {
      expect(
        redirectFor(const AuthInitial(), AppRoutes.home),
        AppRoutes.splash,
      );
      expect(redirectFor(const AuthInitial(), AppRoutes.splash), isNull);
    });

    test('guests reach only the public pages', () {
      const state = Unauthenticated();
      expect(redirectFor(state, AppRoutes.home), AppRoutes.login);
      expect(redirectFor(state, AppRoutes.forgotPassword), isNull);
      expect(redirectFor(state, AppRoutes.resetPassword), isNull);
    });

    test('the disclaimer blocks every page until accepted', () {
      expect(
        redirectFor(const DisclaimerRequired(), AppRoutes.home),
        AppRoutes.disclaimer,
      );
    });

    test('signed-in users leave the entry pages and stay elsewhere', () {
      expect(redirectFor(authenticated, AppRoutes.login), AppRoutes.home);
      expect(redirectFor(authenticated, AppRoutes.splash), AppRoutes.home);
      expect(redirectFor(authenticated, AppRoutes.payslips), isNull);
    });
  });

  test('versions compare as numbers, not text', () {
    expect(isVersionOlder('1.2.0', '1.10.0'), isTrue);
    expect(isVersionOlder('1.10.0', '1.2.0'), isFalse);
    expect(isVersionOlder('1.0.0', '1.0.0'), isFalse);
    expect(isVersionOlder('1.0', '1.0.1'), isTrue);
    expect(isVersionOlder('2.0.0+5', '1.9.9'), isFalse);
  });
}
