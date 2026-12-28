import 'package:flutter_test/flutter_test.dart';
import 'package:stp_employee/core/device/location_service.dart';

Future<String?> _after(int ms, String? value) =>
    Future.delayed(Duration(milliseconds: ms), () => value);

void main() {
  const grace = Duration(milliseconds: 100);

  test('GPS wins when it lands within the grace period', () async {
    final result = await preferPrecise(
      _after(50, 'gps'),
      _after(10, 'network'),
      grace: grace,
    );
    expect(result, 'gps');
  });

  test('indoors, the network fix is taken once GPS is late', () async {
    final result = await preferPrecise(
      _after(1000, 'gps'),
      _after(10, 'network'),
      grace: grace,
    );
    expect(result, 'network');
  });

  test('a GPS fix after the grace still beats a slower network', () async {
    final result = await preferPrecise(
      _after(150, 'gps'),
      _after(300, 'network'),
      grace: grace,
    );
    expect(result, 'gps');
  });

  test('a failed GPS falls back to the network fix', () async {
    final result = await preferPrecise(
      _after(10, null),
      _after(50, 'network'),
      grace: grace,
    );
    expect(result, 'network');
  });

  test('nothing when both readings fail', () async {
    final result = await preferPrecise(
      _after(10, null),
      _after(200, null),
      grace: grace,
    );
    expect(result, isNull);
  });
}
