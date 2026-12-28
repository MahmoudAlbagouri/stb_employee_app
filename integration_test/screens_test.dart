// صور الشاشات الحقيقية بمقاس جوال، على الباك إند المحلي:
//   flutter drive --profile -d windows \
//     --driver=test_driver/screens_driver.dart \
//     --target=integration_test/screens_test.dart \
//     --dart-define=API_BASE=http://localhost:3003 \
//     --dart-define=DEMO_EMAIL=... --dart-define=DEMO_PASSWORD=... \
//     --dart-define=SHOTS_DIR=<مجلد مطلق>
// الحساب من --dart-define (لا يُكتب هنا). الصور PNG في SHOTS_DIR، وما لا يملك
// الحساب صلاحيته لا يُصوَّر. التبويبات بالوضعين، وباقي الصفحات بالفاتح.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:stb_core/theme/stb_theme_crossfade.dart';
import 'package:stb_core/theme/theme_cubit.dart';
import 'package:stb_core/widgets/stb_card.dart';
import 'package:stp_employee/app/shell/main_shell.dart';
import 'package:stp_employee/core/access/capabilities.dart';
import 'package:stp_employee/core/routing/app_routes.dart';
import 'package:stp_employee/features/approvals/presentation/widgets/approval_card.dart';
import 'package:stp_employee/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:stp_employee/features/notifications/presentation/widgets/notification_tile.dart';
import 'package:stp_employee/features/payslips/presentation/pages/payslips_page.dart';
import 'package:stp_employee/features/requests/presentation/widgets/request_tile.dart';
import 'package:stp_employee/main.dart' as app;

const _email = String.fromEnvironment('DEMO_EMAIL');
const _password = String.fromEnvironment('DEMO_PASSWORD');
const _shots = String.fromEnvironment('SHOTS_DIR');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('الشاشات', (tester) async {
    // مقاس جوال (390×844) حتى على نافذة Windows
    tester.view
      ..physicalSize = const Size(780, 1688)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    Future<void> wait(int ms) async {
      for (var t = 0; t < ms; t += 200) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        await tester.pump();
      }
    }

    final images = <String, String>{};
    Future<void> shot(String name) async {
      await wait(600);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find
            .descendant(
              of: find.byType(StbThemeCrossfade),
              matching: find.byType(RepaintBoundary),
            )
            .first,
      );
      final image = await boundary.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = png!.buffer.asUint8List();
      if (_shots.isNotEmpty && !Platform.isAndroid) {
        await File('$_shots/$name.png').writeAsBytes(bytes);
      }
      // على Android تعود للمضيف عبر reportData (test_driver يكتبها)
      images[name] = base64Encode(bytes);
    }

    BuildContext shell() =>
        tester.element(find.byType(MainShell, skipOffstage: false).first);

    Future<void> tab(String label) async {
      final target = find.text(label);
      if (target.evaluate().isEmpty) return;
      await tester.tap(target.last);
      await wait(2000);
    }

    /// يفتح صفحة، يصورها، وينفذ [then] عليها قبل العودة.
    Future<void> page(
      String route,
      String name, {
      Future<void> Function()? then,
    }) async {
      final router = GoRouter.of(shell());
      unawaited(router.push(route));
      await wait(2400);
      await shot(name);
      await then?.call();
      if (router.canPop()) router.pop();
      await wait(600);
    }

    /// يفتح نافذة بالضغط، يصورها، ثم يغلقها.
    Future<void> sheet(Finder target, String name) async {
      if (target.evaluate().isEmpty) return;
      await tester.tap(target.first);
      await wait(1800);
      await shot(name);
      await tester.tapAt(const Offset(195, 30));
      await wait(800);
    }

    void toggleTheme() => BlocProvider.of<ThemeCubit>(
      tester.element(find.byType(StbThemeCrossfade)),
    ).toggle();

    await app.main();
    await wait(4000);
    // جلسة محفوظة من تشغيل سابق: اللقطات بالحساب المطلوب لا بصاحبها
    if (find.byType(MainShell).evaluate().isNotEmpty) {
      shell().read<AuthBloc>().add(const AuthLogoutRequested());
      await wait(3000);
    }
    await shot('01-login');

    // الكتابة الوهمية (enterText) لا تصل للحقل على نافذة Windows: نكتب في
    // متحكم الحقل، وTextFormField يسمع تغيّره ويتحقق منه كالكتابة
    for (final (i, value) in [(0, _email), (1, _password)]) {
      tester
              .widget<EditableText>(find.byType(EditableText).at(i))
              .controller
              .text =
          value;
      await wait(200);
    }
    await tester.tap(find.text('تسجيل الدخول').last);
    await wait(6000);
    final accept = find.text('أوافق');
    if (accept.evaluate().isNotEmpty) {
      await tester.tap(accept.last);
      await wait(4000);
    }
    await shot('02-home');
    final can = shell().read<Capabilities>();

    if (can.seesRequests) {
      await tab('طلباتي');
      await shot('03-requests');
      if (find.byType(RequestTile).evaluate().isNotEmpty) {
        await tester.tap(find.byType(RequestTile).first);
        await wait(2000);
        await shot('04-request');
        GoRouter.of(shell()).pop();
        await wait(600);
      }
    }
    if (can.canRequestLeave) await page(AppRoutes.newLeave, '05-new-leave');
    if (can.canRequestLoan) await page(AppRoutes.newLoan, '06-new-loan');

    if (can.seesManagement) {
      await tab('الإدارة');
      await shot('07-manage');
      final card = find.byType(ApprovalCard);
      if (card.evaluate().isNotEmpty) {
        await tester.ensureVisible(find.text('رفض').first);
        await wait(400);
        await sheet(find.text('رفض'), '08-reject');
        await sheet(find.text('اعتماد'), '09-approve');
        final item = tester.widget<ApprovalCard>(card.first).item;
        await page(
          AppRoutes.request(item.kind.name, item.id),
          '10-request-manager',
        );
      }
    }
    if (can.seesCompanyRequests) {
      await page(AppRoutes.companyRequests, '11-company-requests');
    }
    if (can.seesTeamAttendance) {
      await page(AppRoutes.teamAttendance, '12-team-attendance');
    }
    if (can.seesOrgChart) {
      await page(
        AppRoutes.orgChart,
        '13-org-chart',
        then: () => sheet(find.byType(InkWell).at(2), '14-org-node'),
      );
    }
    if (can.sendsMessages) {
      await page(AppRoutes.message, '15-message');
      await page(AppRoutes.sentMessages, '16-sent');
    }
    if (can.managesDelegations) {
      await page(AppRoutes.companyDelegations, '17-delegations');
    }
    await page(AppRoutes.delegations, '18-my-delegations');
    if (can.seesNotifications) {
      await page(
        AppRoutes.notifications,
        '19-notifications',
        then: () => sheet(find.byType(NotificationTile), '20-notification'),
      );
      await page(AppRoutes.notificationSettings, '21-notification-settings');
    }
    if (can.seesPayslips) {
      await page(
        AppRoutes.payslips,
        '22-payslips',
        then: () async {
          final slip = find.descendant(
            of: find.byType(PayslipsPage),
            matching: find.byType(StbCard),
          );
          if (slip.evaluate().isEmpty) return;
          await tester.tap(slip.first);
          await wait(2000);
          await shot('23-payslip');
          GoRouter.of(shell()).pop();
          await wait(600);
        },
      );
    }
    await tab('ملفي');
    await shot('24-profile');
    await tester.drag(find.byType(ListView).last, const Offset(0, -900));
    await shot('25-profile-bottom');

    toggleTheme();
    await wait(800);
    await shot('26-profile-dark');
    await tab('الإدارة');
    await shot('27-manage-dark');
    await tab('الرئيسية');
    await shot('28-home-dark');
    toggleTheme();
    await wait(400);
    binding.reportData = images;
  });
}
