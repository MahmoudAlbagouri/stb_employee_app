/// مرآة لأسماء الصلاحيات في `common/constants/permissions.ts` بالباك إند —
/// ما يحتاجه التطبيق فقط.
abstract final class AppPermissions {
  static const leaveRequestSelf = 'request_leave_self';
  static const leaveView = 'view_leaves';
  static const leaveApprove = 'approve_leave';
  static const leaveCreateAdmin = 'create_leave_admin';

  static const advanceRequestSelf = 'request_advance_self';
  static const advanceView = 'view_advances';
  static const advanceApprove = 'approve_advance';
  static const advanceCreateAdmin = 'create_advance_admin';

  static const loanRequestSelf = 'request_loan_self';
  static const loanView = 'view_loans';
  static const loanApprove = 'approve_loan';
  static const loanCreateAdmin = 'create_loan_admin';

  static const resignationRequestSelf = 'request_resignation_self';
  static const resignationViewAll = 'view_all_resignations';
  static const resignationApprove = 'approve_resignation';

  static const notificationView = 'view_notifications';
  static const notificationCreate = 'create_notification';
  static const notificationBroadcast = 'broadcast_notification';
  static const notificationDelete = 'delete_notification';

  // أقسام لوحة الشركة (`/dashboard/overview`)
  static const salesView = 'view_sales';
  static const purchaseView = 'view_purchases';
  static const inventoryView = 'view_inventory';
  static const employeeView = 'view_employees';
  static const orgChartView = 'view_org_chart';
  static const attendanceSummaryView = 'view_attendance_summary';

  static const contractView = 'view_contracts';
  static const salaryView = 'view_salaries';

  static const payrollView = 'view_payroll';
  static const payrollGenerate = 'generate_payroll';
  static const payrollDelete = 'delete_payroll';

  static const bonusView = 'view_bonuses';
  static const bonusUpdate = 'update_bonus';

  static const departmentView = 'view_departments';

  static const userView = 'view_users';
  static const userUpdate = 'update_user';

  static const purchasePost = 'post_purchases';
  static const transferReceive = 'receive_stock_transfers';

  static const accountingView = 'view_accounting';
  static const expenseManage = 'manage_expense_vouchers';

  /// مرآة `@CompanyWide` في الباك إند (ما يخص التطبيق منها): تكشف بيانات
  /// الشركة كلها أو تتحكم في الحسابات، فلا تعمل لدور نطاقه «فريقه فقط» —
  /// السيرفر يردها 403، فتُعامل كأنها غير ممنوحة. الإرسال الجماعي ليس منها:
  /// يسري على الشركة لمن أُسند له.
  static const companyWide = {
    payrollView,
    payrollGenerate,
    payrollDelete,
    userView,
    userUpdate,
  };
}

/// مرآة لمفاتيح مميزات الباقات في `common/constants/features.ts`.
abstract final class AppFeatures {
  static const attendance = 'attendance_module';
  static const mobileAttendance = 'mobile_attendance';
  static const payroll = 'payroll_module';
  static const contracts = 'contracts_module';
  static const leaves = 'leaves_module';
  static const advances = 'advances_module';
  static const loans = 'loans_module';
  static const resignations = 'resignations_module';
  static const employees = 'employees_module';
  static const talent = 'talent_module';
  static const bonuses = 'bonuses_module';
  static const sales = 'sales_module';
  static const purchasing = 'purchasing_module';
  static const inventory = 'inventory_module';
  static const accounting = 'accounting_module';
}
