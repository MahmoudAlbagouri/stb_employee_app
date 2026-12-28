import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stp_employee/core/device/app_lock.dart';
import 'package:stp_employee/core/device/device_auth.dart';

class _FakeAuth implements DeviceAuth {
  bool accepts = true;
  int asked = 0;

  @override
  Future<bool> confirm(String reason) async {
    asked++;
    return accepts;
  }
}

void main() {
  late _FakeAuth device;
  late DateTime now;

  Future<AppLockCubit> build({required bool enabled}) async {
    SharedPreferences.setMockInitialValues({'app_lock': enabled});
    return AppLockCubit(
      await SharedPreferences.getInstance(),
      device,
      now: () => now,
    );
  }

  setUp(() {
    device = _FakeAuth();
    now = DateTime.utc(2026, 12);
  });

  test('off by default, and nothing ever locks', () async {
    final cubit = await build(enabled: false);
    cubit.onPaused();
    now = now.add(const Duration(hours: 1));
    cubit.onResumed();
    expect(cubit.state.locked, isFalse);
    await cubit.close();
  });

  test('enabled: opens locked, and the owner unlocks it', () async {
    final cubit = await build(enabled: true);
    expect(cubit.state.locked, isTrue);

    device.accepts = false;
    await cubit.unlock();
    expect(cubit.state.locked, isTrue);

    device.accepts = true;
    await cubit.unlock();
    expect(cubit.state.locked, isFalse);
    await cubit.close();
  });

  test('a short trip to another app does not lock', () async {
    final cubit = await build(enabled: true);
    await cubit.unlock();

    cubit.onPaused();
    now = now.add(const Duration(seconds: 59));
    cubit.onResumed();
    expect(cubit.state.locked, isFalse);

    cubit.onPaused();
    now = now.add(const Duration(minutes: 1));
    cubit.onResumed();
    expect(cubit.state.locked, isTrue);
    await cubit.close();
  });

  test('turning it off needs the owner too', () async {
    final cubit = await build(enabled: true);
    await cubit.unlock();

    device.accepts = false;
    expect(await cubit.setEnabled(enabled: false), isFalse);
    expect(cubit.state.enabled, isTrue);

    device.accepts = true;
    expect(await cubit.setEnabled(enabled: false), isTrue);
    expect(cubit.state.enabled, isFalse);
    await cubit.close();
  });
}
