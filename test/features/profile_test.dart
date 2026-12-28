import 'package:flutter_test/flutter_test.dart';
import 'package:stp_employee/features/profile/domain/employee_profile.dart';

LeaveBalance _balance({required double total, required double remaining}) =>
    LeaveBalance(
      year: 2026,
      totalAllowance: total,
      consumedDays: total - remaining,
      remaining: remaining,
    );

void main() {
  test('the balance ring follows what is left, not what was used', () {
    expect(_balance(total: 30, remaining: 30).remainingShare, 1);
    expect(_balance(total: 30, remaining: 7.5).remainingShare, 0.25);
    expect(_balance(total: 30, remaining: 0).remainingShare, 0);
  });

  test('no allowance means an empty ring, not a division by zero', () {
    expect(_balance(total: 0, remaining: 0).remainingShare, 0);
  });
}
