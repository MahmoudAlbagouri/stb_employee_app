import '../../../core/access/capabilities.dart';
import '../../../core/routing/app_routes.dart';
import '../../requests/domain/request_item.dart';

/// أين يفتح الإشعار في التطبيق: يحوّل رابط الويب (`notification-links.ts`) لمسار
/// هنا. `null` = لا شاشة له في التطبيق، أو ليست من صلاحيته.
String? routeOfLink(String? link, Capabilities capabilities) {
  final uri = link == null ? null : Uri.tryParse(link);
  if (uri == null) return null;
  final open = uri.queryParameters['open'];
  final path = uri.path;

  if (path == '/dashboard/requests') return _request(open);
  if (path == '/dashboard/profile') {
    return switch (uri.queryParameters['tab']) {
      'payslips' ||
      'payroll' when capabilities.seesPayslips => AppRoutes.payslips,
      'delegations' => AppRoutes.delegations,
      'custody' when capabilities.seesCustody => AppRoutes.custody,
      'letters' when capabilities.seesLetters => AppRoutes.letters,
      'reviews' when capabilities.seesTalent => AppRoutes.myReviews,
      'training' when capabilities.seesTalent => AppRoutes.training,
      _ => AppRoutes.profile,
    };
  }
  final org = uri.queryParameters['org'];
  if (org != null && capabilities.seesOrgChart) return AppRoutes.employee(org);
  if (path.startsWith('/dashboard/employees/') && capabilities.seesOrgChart) {
    return AppRoutes.employee(uri.pathSegments.last);
  }
  if (path == '/dashboard/inventory/transfers' &&
      open != null &&
      capabilities.receivesTransfers) {
    return AppRoutes.transfer(open);
  }
  if (path == '/dashboard/purchasing' &&
      open != null &&
      capabilities.approvesPurchases) {
    return AppRoutes.purchase(open);
  }
  if (path.startsWith('/dashboard/payroll') && capabilities.seesPayrollRuns) {
    return AppRoutes.payrollRuns;
  }
  return null;
}

/// `leave:<id>`
String? _request(String? open) {
  final parts = open?.split(':');
  if (parts == null || parts.length != 2 || parts[1].isEmpty) return null;
  final kind = RequestKind.parse(parts[0]);
  return kind == null ? null : AppRoutes.request(kind.name, parts[1]);
}
