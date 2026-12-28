import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:stb_core/session/session.dart';
import 'package:stp_employee/core/access/app_access.dart';
import 'package:stp_employee/core/access/capabilities.dart';

import '../support/fixtures.dart';

void main() {
  group('Session.fromAccessToken', () {
    test('reads the claims the backend signs', () {
      final session = Session.fromAccessToken(
        tokenWith({
          'sub': 'u1',
          'tenantId': 't1',
          'employeeId': 'e1',
          'isSuperAdmin': false,
          'isSystemAdmin': false,
          'isDisclaimerAccepted': true,
          'currency': 'KWD',
          'timezone': 'Asia/Kuwait',
          'role': {
            'name': 'محاسب',
            'permissions': [
              {'name': 'view_leaves'},
            ],
          },
        }),
      )!;

      expect(session.userId, 'u1');
      expect(session.employeeId, 'e1');
      expect(session.roleName, 'محاسب');
      expect(session.permissions, {'view_leaves'});
      expect(session.currency, 'KWD');
      expect(session.isDisclaimerAccepted, isTrue);
    });

    test('decodes Arabic payloads and treats a missing flag as false', () {
      final session = Session.fromAccessToken(
        tokenWith({
          'sub': 'u1',
          'role': {'name': 'مدير فرع'},
        }),
      )!;
      expect(session.roleName, 'مدير فرع');
      expect(session.isDisclaimerAccepted, isFalse);
    });

    test('rejects a malformed token instead of throwing', () {
      expect(Session.fromAccessToken('not-a-jwt'), isNull);
      final badPayload = base64Url.encode(utf8.encode('[]'));
      expect(Session.fromAccessToken('a.$badPayload.c'), isNull);
    });
  });

  group('Capabilities', () {
    test('an owner without an employee file gets no self-service', () {
      final capabilities = Capabilities(sessionFor(isSuperAdmin: true));

      expect(capabilities.isEmployee, isFalse);
      expect(capabilities.seesAttendance, isFalse);
      expect(capabilities.seesRequests, isFalse);
      expect(capabilities.seesApprovals, isTrue);
      expect(capabilities.seesDashboard, isTrue);
    });

    test('a request needs the permission, the plan, and an employee file', () {
      final permission = {AppPermissions.leaveRequestSelf};

      expect(
        Capabilities(
          sessionFor(employeeId: 'e1', permissions: permission),
          features: const {AppFeatures.leaves},
        ).canRequestLeave,
        isTrue,
      );
      expect(
        Capabilities(
          sessionFor(employeeId: 'e1', permissions: permission),
          features: const {},
        ).canRequestLeave,
        isFalse,
      );
      expect(
        Capabilities(sessionFor(permissions: permission)).canRequestLeave,
        isFalse,
      );
    });

    test('approving needs both view and approve', () {
      expect(
        Capabilities(
          sessionFor(permissions: {AppPermissions.leaveApprove}),
        ).approvesLeaves,
        isFalse,
      );
      expect(
        Capabilities(
          sessionFor(
            permissions: {
              AppPermissions.leaveApprove,
              AppPermissions.leaveView,
            },
          ),
        ).approvesLeaves,
        isTrue,
      );
    });

    test('unknown plan features leave the decision to the server', () {
      expect(
        Capabilities(
          sessionFor(employeeId: 'e1'),
        ).hasFeature(AppFeatures.attendance),
        isTrue,
      );
    });

    test('a team-scoped role loses company-wide actions only', () {
      const permissions = {
        AppPermissions.payrollView,
        AppPermissions.userView,
        AppPermissions.userUpdate,
        AppPermissions.leaveView,
        AppPermissions.leaveApprove,
        AppPermissions.notificationCreate,
        AppPermissions.notificationBroadcast,
      };
      final all = Capabilities(sessionFor(permissions: permissions));
      final team = Capabilities(
        sessionFor(permissions: permissions, teamScoped: true),
      );
      expect([all.seesPayrollRuns, all.managesUsers], [isTrue, isTrue]);
      expect([team.seesPayrollRuns, team.managesUsers], [isFalse, isFalse]);
      // اعتماد طلبات فريقه يبقى، والإرسال الجماعي يسري على الشركة لمن أُسند له
      expect(team.approvesLeaves, isTrue);
      expect(team.broadcasts, isTrue);
    });

    test('the access snapshot carries the scope (older servers: all)', () {
      Session? of(Map<String, dynamic> extra) => Session.fromAccessSnapshot({
        'version': 'v1',
        'user': {'id': 'u1', 'tenantId': 't1'},
        'permissions': <String>[],
        ...extra,
      });
      expect(of({'dataScope': 'team'})!.teamScoped, isTrue);
      expect(of({'dataScope': 'all'})!.teamScoped, isFalse);
      expect(of({})!.teamScoped, isFalse);
    });
  });
}
