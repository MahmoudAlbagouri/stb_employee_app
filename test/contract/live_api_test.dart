// اختبار عقد: طبقة البيانات في التطبيق ضد سيرفر حقيقي، لأن كل اختبار آخر يستخدم
// ردوداً كتبناها بأيدينا. يعمل فقط حين يُمرَّر عنوان سيرفر ومالك شركة عليه:
//
//   flutter test test/contract --dart-define=LIVE_API=http://localhost:3003
//     --dart-define=LIVE_OWNER=<بريد> --dart-define=LIVE_PASSWORD=<كلمة المرور>
//
// يجهّز بياناته بنفسه (`LiveCompany`) ويضيفها للشركة: لا يُشغَّل على الإنتاج.
import 'dart:async';
import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stp_employee/core/device/device_identity.dart';
import 'package:stp_employee/core/device/location_service.dart';
import 'package:stp_employee/core/routing/app_routes.dart';
import 'package:stp_employee/features/approvals/data/approvals_repository_impl.dart';
import 'package:stp_employee/features/attendance/data/attendance_repository_impl.dart';
import 'package:stp_employee/features/company_overview/data/company_overview_repository_impl.dart';
import 'package:stp_employee/features/delegations/data/delegations_repository_impl.dart';
import 'package:stp_employee/features/delegations/domain/delegation.dart';
import 'package:stp_employee/features/employees/data/employees_repository_impl.dart';
import 'package:stp_employee/features/files/data/files_repository_impl.dart';
import 'package:stp_employee/features/files/domain/app_file.dart';
import 'package:stp_employee/features/hr_followup/data/hr_followup_repository_impl.dart';
import 'package:stp_employee/features/messages/data/messages_repository_impl.dart';
import 'package:stp_employee/features/messages/domain/message.dart';
import 'package:stp_employee/features/notifications/data/notifications_repository_impl.dart';
import 'package:stp_employee/features/notifications/domain/app_notification.dart';
import 'package:stp_employee/features/notifications/presentation/notification_route.dart';
import 'package:stp_employee/features/org_chart/data/org_chart_repository_impl.dart';
import 'package:stp_employee/features/payroll_runs/data/payroll_runs_repository_impl.dart';
import 'package:stp_employee/features/payslips/data/payslips_repository_impl.dart';
import 'package:stp_employee/features/profile/data/profile_repository_impl.dart';
import 'package:stp_employee/features/requests/data/requests_repository_impl.dart';
import 'package:stp_employee/features/requests/domain/leave_types.dart';
import 'package:stp_employee/features/requests/domain/request_decision.dart';
import 'package:stp_employee/features/requests/domain/request_detail.dart';
import 'package:stp_employee/features/requests/domain/request_item.dart';
import 'package:stp_employee/features/requests/domain/requests_filter.dart';
import 'package:stp_employee/features/team_attendance/data/team_attendance_repository_impl.dart';

import 'live_client.dart';

class _FixedDevice implements DeviceIdentity {
  final _id = 'contract-${DateTime.now().millisecondsSinceEpoch}';

  @override
  Future<String> id() async => _id;

  @override
  Future<String> name() async => 'Contract Test Phone';
}

/// أصغر PDF يقبله السيرفر (يكشف النوع من المحتوى لا من الاسم).
final _pdf = utf8.encode('%PDF-1.4\n1 0 obj<</Type/Catalog>>endobj\n%%EOF');

void main() {
  group('live API contract', skip: liveApi.isEmpty, () {
    final owner = LiveClient();
    final company = LiveCompany(owner);
    final employee = company.employee;
    final manager = company.manager;

    final requests = RequestsRepositoryImpl(employee.api);
    final managerRequests = RequestsRepositoryImpl(manager.api);
    final approvals = ApprovalsRepositoryImpl(manager.api, managerRequests);
    final notifications = NotificationsRepositoryImpl(employee.api);
    final soon = DateTime.now().add(const Duration(days: 30));

    late List<RequestItem> pending;

    RequestItem of(List<RequestItem> items, RequestKind kind) =>
        items.firstWhere((item) => item.kind == kind);

    Future<List<RequestItem>> mine() async =>
        (await requests.mine(const RequestsFilter(), 1)).items;

    setUpAll(() async {
      await owner.login(liveOwner, livePassword);
      await company.prepare();
    });

    test('an employee and a manager by hierarchy alone', () async {
      final worker = await employee.capabilities();
      expect(worker.isEmployee, isTrue);
      expect(worker.canRequestLeave, isTrue);
      expect(worker.decidesRequests, isFalse);

      final boss = await manager.capabilities();
      expect(boss.approvesLeaves, isFalse);
      expect(boss.teamSize, 1);
      expect(boss.seesManagement, isTrue);
    });

    test('profile with the labels of the company country', () async {
      final profile = await ProfileRepositoryImpl(employee.api).me();

      expect(profile.displayName, company.employeeName);
      expect(profile.managerName, company.managerName);
      expect(profile.branchName, isNotNull);
      expect(profile.nationalityLabel, isNotEmpty);
      expect(profile.salary?.total, Decimal.fromInt(10500));
      expect(profile.leaveBalance?.totalAllowance, 30);
    });

    test('today, punch, and month', () async {
      final attendance = AttendanceRepositoryImpl(employee.api, _FixedDevice());
      final before = await attendance.today();
      expect(before.mobilePunch.blockedReason, isNull);

      final after = await attendance.punch(
        const DeviceLocation(
          latitude: 24.7137,
          longitude: 46.6753,
          accuracy: 10,
          isMocked: false,
        ),
      );
      expect(after.hasCheckedIn, isTrue);

      final now = DateTime.now();
      final month = await attendance.month(month: now.month, year: now.year);
      expect(month.days, isNotEmpty);
    });

    test('rules are known before the form is filled', () async {
      expect((await requests.eligibility()).eligible, isTrue);

      final limits = await requests.loanLimits();
      // الشركة تحدد رقمها، وبعض الدول بلا حد
      expect(limits.minAmount, greaterThanOrEqualTo(Decimal.zero));
      expect(limits.monthlyRoom, greaterThan(Decimal.zero));
      expect(limits.installmentsFor(limits.monthlyRoom), 2);
    });

    test('every request type goes through, with an attachment', () async {
      final file = await FilesRepositoryImpl(
        employee.api,
      ).upload(FileCategory.request, bytes: _pdf, filename: 'تقرير طبي.pdf');
      expect(file.name, 'تقرير طبي.pdf');

      final options = await requests.leaveOptions();
      final unpaid = options.types.firstWhere((t) => t.kind == 'unpaid');
      expect(options.initial?.isAnnual, isTrue);
      await requests.requestLeave(
        LeaveDraft(
          leaveTypeId: unpaid.id,
          startDate: soon,
          endDate: soon.add(const Duration(days: 2)),
          attachmentIds: [file.id],
          reason: 'سفر عائلي',
        ),
      );
      await requests.requestAdvance(
        amount: Decimal.fromInt(1000),
        repaymentDate: soon,
      );
      await requests.requestLoan(
        totalAmount: Decimal.fromInt(6000),
        installmentsCount: 12,
        startDate: soon,
      );
      await requests.submitResignation(
        lastWorkingDay: soon,
        reason: 'الانتقال إلى مدينة أخرى',
      );

      final items = await mine();
      expect(
        items.map((item) => item.kind).toSet(),
        {...RequestKind.center}..remove(RequestKind.attendance),
      );
      expect(of(items, RequestKind.leave).days, 3);
      expect(of(items, RequestKind.loan).installmentsCount, 12);
      expect(
        items.map((item) => item.awaiting).toSet(),
        {company.managerName},
        reason: 'كل طلب عند مديرها المباشر',
      );
      final loans = await requests.mine(
        const RequestsFilter(kind: RequestKind.loan),
        1,
      );
      expect(loans.items, hasLength(1));
    });

    test('the employee opens the request and its attachment', () async {
      final leave = of(await mine(), RequestKind.leave);
      final detail = await requests.detail(RequestKind.leave, leave.id);

      expect(detail.canDecide, isFalse, reason: 'لا أحد يقرر في طلب نفسه');
      expect(detail.reason, 'سفر عائلي');
      expect(detail.steps.first.isSubmission, isTrue);
      expect(detail.steps[1].who, 'بانتظار ${company.managerName}');

      final url = detail.attachments.single.url!;
      final response = await Dio().get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes),
      );
      expect(response.data, _pdf, reason: 'الرابط الموقَّع يكفي بلا توكن');
    });

    test('the employee withdraws the resignation', () async {
      await requests.cancelResignation();
      expect(
        of(await mine(), RequestKind.resignation).status,
        RequestStatus.cancelled,
      );
    });

    test('the manager sees what awaits, and who can substitute', () async {
      pending = await approvals.pending(await manager.capabilities());
      expect(pending.map((item) => item.kind).toSet(), {
        RequestKind.leave,
        RequestKind.advance,
        RequestKind.loan,
      });
      expect(pending.first.employee.name, company.employeeName);
      expect((await managerRequests.counts()).inbox, 3);

      final leave = of(pending, RequestKind.leave);
      final options = await DelegationsRepositoryImpl(manager.api).substitutes(
        employeeId: leave.employee.id,
        from: leave.startDate!,
        to: leave.endDate!,
      );
      expect(
        options.candidates.map((candidate) => candidate.id),
        contains(company.managerId),
      );
    });

    test(
      'a decision reaches the employee live, and opens the request',
      () async {
        final received = Completer<AppNotification>();
        final subscription = notifications.events().listen((event) {
          if (event is NotificationReceived && !received.isCompleted) {
            received.complete(event.notification);
          }
        });
        await Future<void>.delayed(const Duration(milliseconds: 800));

        final leave = of(pending, RequestKind.leave);
        await approvals.decide(
          leave,
          RequestDecision(
            approve: true,
            notes: 'سفر موفق',
            substitute: SubstituteChoice(
              employeeId: company.managerId,
              name: company.managerName,
            ),
            setsSubstitute: true,
          ),
        );

        final notification = await received.future.timeout(
          const Duration(seconds: 10),
        );
        expect(
          routeOfLink(notification.link, await employee.capabilities()),
          AppRoutes.request('leave', leave.id),
        );
        await subscription.cancel();

        final detail = await requests.detail(RequestKind.leave, leave.id);
        expect(detail.status, RequestStatus.approved);
        expect(detail.substitute?.name, company.managerName);
        final step = detail.steps[1];
        expect(step.status, ApprovalStepStatus.approved);
        expect(step.capacity, 'manager');
        expect(step.notes, 'سفر موفق');
      },
    );

    test(
      'a rejection keeps its reason, and a second decision is refused',
      () async {
        final advance = of(pending, RequestKind.advance);
        await approvals.decide(
          advance,
          const RequestDecision(approve: false, reason: RejectReason.budget),
        );
        final detail = await requests.detail(RequestKind.advance, advance.id);
        expect(detail.steps[1].reason, RejectReason.budget);

        await expectLater(
          approvals.decide(advance, const RequestDecision(approve: true)),
          throwsA(isA<AppFailure>()),
        );
      },
    );

    test('the owner registers, approves, pays, and cancels', () async {
      final ownerRequests = RequestsRepositoryImpl(owner.api);
      final employees = await EmployeesRepositoryImpl(owner.api).active();
      final picked = employees.firstWhere((e) => e.id == company.employeeId);
      expect(picked.hasAccount, isTrue);

      await ownerRequests.requestAdvance(
        amount: Decimal.fromInt(700),
        repaymentDate: soon,
        employeeId: picked.id,
      );
      final found = await ownerRequests.all(
        RequestsFilter(
          kind: RequestKind.advance,
          status: RequestStatusFilter.pending,
          search: company.employeeName,
        ),
        1,
      );
      final advance = found.items.single;
      var detail = await ownerRequests.decide(
        RequestKind.advance,
        advance.id,
        const RequestDecision(approve: true),
      );
      expect(detail.isUnpaidAdvance, isTrue);
      expect(detail.canReopen, isTrue);

      await ownerRequests.disburseAdvance(advance.id);
      detail = await ownerRequests.detail(RequestKind.advance, advance.id);
      expect(detail.isUnpaidAdvance, isFalse);
      expect(detail.canReopen, isFalse, reason: 'سُلّمت فلا تُلغى');
    });

    test(
      'a leave registered with a substitute delegates and is revoked',
      () async {
        final ownerRequests = RequestsRepositoryImpl(owner.api);
        final delegations = DelegationsRepositoryImpl(owner.api);
        final from = soon.add(const Duration(days: 20));
        final unpaid = (await ownerRequests.leaveOptions(
          employeeId: company.employeeId,
        )).types.firstWhere((t) => t.kind == 'unpaid');
        await ownerRequests.requestLeave(
          LeaveDraft(
            leaveTypeId: unpaid.id,
            startDate: from,
            endDate: from.add(const Duration(days: 1)),
          ),
          employeeId: company.employeeId,
          substitute: SubstituteChoice(
            employeeId: company.managerId,
            name: company.managerName,
            mode: SubstituteMode.same,
          ),
        );
        final leave = (await ownerRequests.all(
          RequestsFilter(
            kind: RequestKind.leave,
            status: RequestStatusFilter.pending,
            search: company.employeeName,
          ),
          1,
        )).items.single;
        await ownerRequests.decide(
          RequestKind.leave,
          leave.id,
          const RequestDecision(approve: true),
        );

        final mine = await DelegationsRepositoryImpl(manager.api).mine();
        final delegation = mine.single;
        expect(delegation.fromName, company.employeeName);
        expect(delegation.statusOn(DateTime.now()), DelegationStatus.upcoming);
        await delegations.revoke(delegation.id);
        expect(
          (await delegations.all())
              .firstWhere((item) => item.id == delegation.id)
              .statusOn(DateTime.now()),
          DelegationStatus.revoked,
        );
      },
    );

    test('a message to one employee, with its file and who read it', () async {
      final messages = MessagesRepositoryImpl(owner.api);
      final file = await FilesRepositoryImpl(
        owner.api,
      ).upload(FileCategory.message, bytes: _pdf, filename: 'تعميم.pdf');
      final audience = MessageAudience(AudienceKind.employees, {
        company.employeeId,
      });
      expect((await messages.preview(audience)).recipients, 1);
      await messages.send(
        audience: audience,
        title: 'تعميم ${company.employeeName}',
        body: 'اطلع على المرفق',
        severity: MessageSeverity.warning,
        requiresAck: true,
        attachmentIds: [file.id],
      );

      final inbox = await notifications.inbox(group: 'messages');
      final received = inbox.items.single;
      expect(received.needsAck, isTrue);
      expect(received.hasUnresolvedFiles, isFalse);
      expect(
        (await notifications.detail(received.id)).attachments.single.name,
        'تعميم.pdf',
      );
      await notifications.acknowledge(received.id);

      final sent = (await messages.sent(1)).items.first;
      expect(sent.attachments, hasLength(1));
      expect(sent.acknowledged, 1);
      final recipients = await messages.recipients(sent.id);
      expect(recipients.single.name, company.employeeName);
      expect(recipients.single.acknowledgedAt, isNotNull);
    });

    test('muting, hiding, and the unread filter', () async {
      final catalog = await notifications.catalog();
      expect(catalog.mutableIn('messages'), isEmpty);
      expect(await notifications.setMutedTypes({'leave_decision'}), {
        'leave_decision',
      });
      expect(await notifications.mutedTypes(), {'leave_decision'});
      await notifications.setMutedTypes({});

      final page = await notifications.inbox(unreadOnly: true);
      expect(page.items.every((item) => !item.isRead), isTrue);
      await notifications.markAllRead();
      expect((await notifications.inbox()).unread, 0);

      final first = (await notifications.inbox()).items.first;
      await notifications.hide(first.id);
      expect(
        (await notifications.inbox()).items.map((item) => item.id),
        isNot(contains(first.id)),
      );
      await notifications.hideRead();
      expect((await notifications.inbox()).items, isEmpty);
    });

    test('payslip, its insurance, and the PDF', () async {
      final payslips = PayslipsRepositoryImpl(employee.api);
      final list = await payslips.list();
      expect(list, isNotEmpty);

      final detail = await payslips.detail(list.first.id);
      expect(
        detail.totalEarnings - detail.totalDeductions,
        detail.summary.netSalary,
      );
      expect(detail.insuranceName, isNotEmpty);
      final pdf = await payslips.pdf(list.first.id);
      expect(utf8.decode(pdf.take(4).toList()), '%PDF');
    });

    test(
      'org chart, team attendance, and the overview for the owner',
      () async {
        final tree = await OrgChartRepositoryImpl(owner.api).tree();
        expect(tree.find(company.employeeId)?.managerId, company.managerId);
        expect(tree.sizeUnder(company.managerId), 1);

        final rows = await TeamAttendanceRepositoryImpl(
          owner.api,
        ).day(DateTime.now());
        expect(rows.map((row) => row.name), contains(company.employeeName));

        final overview = await CompanyOverviewRepositoryImpl(owner.api).today();
        expect(overview.activeEmployees, greaterThanOrEqualTo(2));
      },
    );

    test('follow-up names people whose files open', () async {
      final followup = await HrFollowupRepositoryImpl(owner.api).followup();
      final employees = EmployeesRepositoryImpl(owner.api);
      final people = await employees.active();
      expect(people, isNotEmpty);
      final id =
          followup.groups.firstOrNull?.items.firstOrNull?.employeeId ??
          people.first.id;
      final file = await employees.file(id);
      expect(file.id, id);
      expect(file.name, isNotEmpty);
      expect(file.nationalityLabel, isNotNull);
    });

    test('a payroll run opens with its review', () async {
      final runs = PayrollRunsRepositoryImpl(owner.api);
      final run = (await runs.runs()).first;
      final detail = await runs.run(run.id);
      expect(detail.lines, hasLength(run.employees));
      await runs.review(run.id);
    });

    test('logout ends the session on the server', () async {
      final refreshToken = employee.sessions.refreshToken!;
      await employee.auth.logout();

      expect(employee.sessions.current, isNull);
      final response =
          await Dio(
            // ignore: avoid_redundant_argument_values
            BaseOptions(baseUrl: liveApi),
          ).post<Object?>(
            '/auth/refresh',
            options: Options(
              headers: {'Authorization': 'Bearer $refreshToken'},
              validateStatus: (_) => true,
            ),
          );
      expect(response.statusCode, 401);
    });
  });
}
