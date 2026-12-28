import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stp_employee/app/app_lock_gate.dart';
import 'package:stp_employee/core/access/capabilities.dart';
import 'package:stp_employee/core/device/app_lock.dart';
import 'package:stp_employee/core/device/device_auth.dart';
import 'package:stp_employee/features/auth/presentation/bloc/auth_bloc.dart';

import '../support/fixtures.dart';

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _Device implements DeviceAuth {
  bool accepts = false;

  @override
  Future<bool> confirm(String reason) async => accepts;
}

void main() {
  late _MockAuth auth;
  late _Device device;
  late AppLockCubit lock;
  var taps = 0;

  Future<void> pump(WidgetTester tester, AuthState state) async {
    SharedPreferences.setMockInitialValues({'app_lock': true});
    device = _Device();
    lock = AppLockCubit(await SharedPreferences.getInstance(), device);
    auth = _MockAuth();
    whenListen(auth, const Stream<AuthState>.empty(), initialState: state);
    taps = 0;
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider.value(value: lock),
        ],
        child: MaterialApp(
          theme: StbTheme.light,
          home: AppLockGate(
            child: Scaffold(
              body: TextButton(
                onPressed: () => taps++,
                child: const Text('راتبي'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('locked: nothing under it can be touched until opened', (
    tester,
  ) async {
    await pump(
      tester,
      Authenticated(Capabilities(sessionFor(employeeId: 'e1'))),
    );
    expect(find.text('التطبيق مقفل'), findsOneWidget);
    await tester.tap(find.text('راتبي'), warnIfMissed: false);
    expect(taps, 0);

    device.accepts = true;
    await tester.tap(find.text('فتح'));
    await tester.pump();
    expect(find.text('التطبيق مقفل'), findsNothing);
    await tester.tap(find.text('راتبي'));
    expect(taps, 1);
    await lock.close();
  });

  testWidgets('signed out: the login page is never covered', (tester) async {
    await pump(tester, const Unauthenticated());
    expect(find.text('التطبيق مقفل'), findsNothing);
    await lock.close();
  });
}
