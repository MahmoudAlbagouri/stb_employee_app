/// مسارات التطبيق: المصدر الوحيد لأسمائها، ولا يُكتب مسار نصاً في أي شاشة.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const updateRequired = '/update-required';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const disclaimer = '/disclaimer';

  // تبويبات الشريط السفلي
  static const home = '/home';
  static const attendance = '/attendance';
  static const requests = '/requests';
  static const manage = '/manage';
  static const profile = '/profile';

  static const notifications = '/notifications';
  static const payslips = '/payslips';
  static const newLeave = '/new-request/leave';
  static const newAdvance = '/new-request/advance';
  static const newLoan = '/new-request/loan';
  static const newResignation = '/new-request/resignation';
  static const newAttendance = '/new-request/attendance';

  static const delegations = '/delegations';
  static const custody = '/custody';
  static const letters = '/letters';
  static const myReviews = '/reviews';
  static const teamReviews = '/team-reviews';
  static const training = '/training';
  static const notificationSettings = '/notification-settings';
  static const changePassword = '/change-password';

  static String payslip(String id) => '$payslips/$id';
  static String letter(String id) => '$letters/$id';

  /// تقييم أداء: لصاحبه أو لمقيّمه (الصفحة تعرف أيهما من التقييم)
  static String review(String id) => '$myReviews/$id';

  /// طلب بنوعه في السيرفر (`leave`، `loan`…)
  static String request(String kind, String id) => '/request/$kind/$id';

  // الإدارة: لمالك الشركة ومن له الصلاحية
  static const dashboard = '/dashboard';
  static const payrollRuns = '/payroll-runs';
  static const message = '/message';
  static const users = '/users';
  static const purchases = '/purchases';
  static const transfers = '/transfers';
  static const newExpense = '/new-expense';
  static const companyRequests = '/company-requests';
  static const companyDelegations = '/company-delegations';
  static const sentMessages = '/sent-messages';
  static const teamAttendance = '/team-attendance';
  static const orgChart = '/org-chart';
  static const hrFollowup = '/hr-followup';
  static const employees = '/employees';

  /// موظف في الهيكل التنظيمي
  static String employee(String id) => '$orgChart?open=$id';
  static String employeeFile(String id) => '$employees/$id';
  static String payrollRun(String id) => '$payrollRuns/$id';
  static String purchase(String id) => '$purchases/$id';
  static String transfer(String id) => '$transfers/$id';
}
