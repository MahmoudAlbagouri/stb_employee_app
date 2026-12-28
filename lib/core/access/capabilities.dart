import 'package:equatable/equatable.dart';
import 'package:stb_core/session/session.dart';

import 'app_access.dart';

/// ما يستطيع المستخدم فعله في التطبيق: يجمع صلاحيات دوره ومميزات باقة شركته
/// في مكان واحد، فلا تتكرر الشروط في الشاشات.
///
/// مدير الشركة قد لا يكون له ملف موظف: كل ما يخص الموظف يُشترط بـ [isEmployee].
class Capabilities extends Equatable {
  const Capabilities(this.session, {this.features, this.teamSize = 0});

  final Session session;

  /// مميزات الباقة. `null` = لم تُعرف بعد (انقطاع)، فيُترك الحكم للسيرفر.
  final Set<String>? features;

  /// من تحته في الهيكل (ومن ينوب عنهم): مدير بلا صلاحية اعتماد له القرار في
  /// طلبات فريقه.
  final int teamSize;

  bool hasFeature(String feature) => features?.contains(feature) ?? true;

  bool can(String permission) =>
      session.isSuperAdmin ||
      (session.permissions.contains(permission) &&
          !(session.teamScoped &&
              AppPermissions.companyWide.contains(permission)));

  bool _canAll(List<String> permissions, String feature) =>
      permissions.every(can) && hasFeature(feature);

  bool get isEmployee => session.employeeId != null;

  bool get seesAttendance => isEmployee && hasFeature(AppFeatures.attendance);
  bool get seesPayslips => isEmployee && hasFeature(AppFeatures.payroll);
  bool get seesCustody => isEmployee && hasFeature(AppFeatures.employees);
  bool get seesLetters => isEmployee && hasFeature(AppFeatures.employees);

  /// تقييماتي ودوراتي: للموظف نفسه بلا صلاحية، بميزة الباقة
  bool get seesTalent => isEmployee && hasFeature(AppFeatures.talent);

  /// تقييم فريقي: المقيّم هو المدير المباشر يوم فتح الدورة
  bool get reviewsTeam => seesTalent && teamSize > 0;
  bool get seesNotifications => can(AppPermissions.notificationView);

  bool get canRequestLeave =>
      isEmployee &&
      _canAll([AppPermissions.leaveRequestSelf], AppFeatures.leaves);
  bool get canRequestAdvance =>
      isEmployee &&
      _canAll([AppPermissions.advanceRequestSelf], AppFeatures.advances);
  bool get canRequestLoan =>
      isEmployee &&
      _canAll([AppPermissions.loanRequestSelf], AppFeatures.loans);
  bool get canResign =>
      isEmployee &&
      _canAll([
        AppPermissions.resignationRequestSelf,
      ], AppFeatures.resignations);

  bool get seesRequests =>
      canRequestLeave || canRequestAdvance || canRequestLoan || canResign;

  bool get approvesLeaves => _canAll([
    AppPermissions.leaveView,
    AppPermissions.leaveApprove,
  ], AppFeatures.leaves);
  bool get approvesAdvances => _canAll([
    AppPermissions.advanceView,
    AppPermissions.advanceApprove,
  ], AppFeatures.advances);
  bool get approvesLoans => _canAll([
    AppPermissions.loanView,
    AppPermissions.loanApprove,
  ], AppFeatures.loans);
  bool get approvesResignations => _canAll([
    AppPermissions.resignationViewAll,
    AppPermissions.resignationApprove,
  ], AppFeatures.resignations);

  bool get approvesBonuses => _canAll([
    AppPermissions.bonusView,
    AppPermissions.bonusUpdate,
  ], AppFeatures.bonuses);

  /// له صندوق طلبات: بصلاحية اعتماد نوع منها، أو بمكانه في الهيكل.
  bool get decidesRequests =>
      teamSize > 0 ||
      approvesLeaves ||
      approvesAdvances ||
      approvesLoans ||
      approvesResignations;

  bool get seesApprovals => decidesRequests || approvesBonuses;

  /// كل الطلبات: ما يملك عرض نوعه، وفريقه في الهيكل
  bool get seesCompanyRequests =>
      teamSize > 0 ||
      _canAll([AppPermissions.leaveView], AppFeatures.leaves) ||
      _canAll([AppPermissions.advanceView], AppFeatures.advances) ||
      _canAll([AppPermissions.loanView], AppFeatures.loans) ||
      _canAll([AppPermissions.resignationViewAll], AppFeatures.resignations);

  /// تسجيل طلب عن موظف يحتاج اختياره من القائمة
  bool get _picksEmployees =>
      _canAll([AppPermissions.employeeView], AppFeatures.employees);
  bool get registersLeaves =>
      _picksEmployees &&
      _canAll([AppPermissions.leaveCreateAdmin], AppFeatures.leaves);
  bool get registersAdvances =>
      _picksEmployees &&
      _canAll([AppPermissions.advanceCreateAdmin], AppFeatures.advances);
  bool get registersLoans =>
      _picksEmployees &&
      _canAll([AppPermissions.loanCreateAdmin], AppFeatures.loans);
  bool get registersRequests =>
      registersLeaves || registersAdvances || registersLoans;

  /// تفويضات الشركة وإلغاؤها
  bool get managesDelegations =>
      _canAll([AppPermissions.leaveApprove], AppFeatures.leaves);

  bool get seesOrgChart =>
      _canAll([AppPermissions.orgChartView], AppFeatures.employees);
  bool get seesTeamAttendance =>
      _canAll([AppPermissions.attendanceSummaryView], AppFeatures.attendance);

  /// لوحة الشركة: قسم واحد منها على الأقل، بشرط قسمه في الباك إند
  /// (`DashboardService.accessOf`). السيرفر يُسقط ما لا يحق له.
  bool get seesDashboard =>
      _canAll([AppPermissions.salesView], AppFeatures.sales) ||
      _canAll([AppPermissions.purchaseView], AppFeatures.purchasing) ||
      _canAll([AppPermissions.inventoryView], AppFeatures.inventory) ||
      _canAll([AppPermissions.employeeView], AppFeatures.employees) ||
      _canAll([AppPermissions.payrollView], AppFeatures.payroll) ||
      _canAll([AppPermissions.attendanceSummaryView], AppFeatures.attendance);

  /// دليل الموظفين وملفاتهم
  bool get seesEmployees => _picksEmployees;
  bool get seesContracts =>
      _canAll([AppPermissions.contractView], AppFeatures.contracts);
  bool get seesSalaries =>
      _canAll([AppPermissions.salaryView], AppFeatures.payroll);
  bool get seesLeaves =>
      _canAll([AppPermissions.leaveView], AppFeatures.leaves);

  /// «محتاج متابعة»: كل قسم فيها بصلاحيته، وتكفي واحدة لتظهر
  bool get seesHrFollowup =>
      hasFeature(AppFeatures.employees) &&
      [
        AppPermissions.employeeView,
        AppPermissions.contractView,
        AppPermissions.salaryView,
        AppPermissions.payrollView,
        AppPermissions.advanceView,
        AppPermissions.bonusView,
      ].any(can);

  bool get seesPayrollRuns =>
      _canAll([AppPermissions.payrollView], AppFeatures.payroll);

  /// إعداد المسودة وتأكيد صرفها صلاحية واحدة في الباك إند
  bool get preparesPayroll => _canAll([
    AppPermissions.payrollView,
    AppPermissions.payrollGenerate,
  ], AppFeatures.payroll);
  bool get deletesPayrollDrafts => _canAll([
    AppPermissions.payrollView,
    AppPermissions.payrollDelete,
  ], AppFeatures.payroll);

  bool get hidesNotifications => can(AppPermissions.notificationDelete);

  /// رسالة لموظفين بعينهم (يختارهم من القائمة).
  bool get messagesEmployees =>
      can(AppPermissions.notificationCreate) && _picksEmployees;

  /// رسالة جماعية: للجميع أو لموظفي فروع، ولأقسام إن رأى الأقسام.
  bool get broadcasts =>
      can(AppPermissions.notificationCreate) &&
      can(AppPermissions.notificationBroadcast);
  bool get sendsMessages => messagesEmployees || broadcasts;
  bool get seesDepartments => can(AppPermissions.departmentView);

  bool get managesUsers => _canAll([
    AppPermissions.userView,
    AppPermissions.userUpdate,
  ], AppFeatures.employees);
  bool get approvesPurchases => _canAll([
    AppPermissions.purchaseView,
    AppPermissions.purchasePost,
  ], AppFeatures.purchasing);
  bool get receivesTransfers => _canAll([
    AppPermissions.inventoryView,
    AppPermissions.transferReceive,
  ], AppFeatures.inventory);
  bool get recordsExpenses => _canAll([
    AppPermissions.accountingView,
    AppPermissions.expenseManage,
  ], AppFeatures.accounting);

  /// تبويب الإدارة: ما ينتظر قراره، أو إجراء واحد على الأقل.
  bool get seesManagement =>
      seesApprovals ||
      seesCompanyRequests ||
      seesOrgChart ||
      seesTeamAttendance ||
      seesEmployees ||
      seesHrFollowup ||
      registersRequests ||
      seesPayrollRuns ||
      sendsMessages ||
      managesUsers ||
      approvesPurchases ||
      receivesTransfers ||
      recordsExpenses;

  @override
  List<Object?> get props => [session, features, teamSize];
}
