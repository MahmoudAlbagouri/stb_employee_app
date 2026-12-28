import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';

import '../core/access/capabilities.dart';
import '../core/device/app_lock.dart';
import '../features/approvals/presentation/cubit/approvals_cubit.dart';
import '../features/attendance/presentation/cubit/attendance_cubits.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/company_overview/presentation/company_overview_card.dart';
import '../features/notifications/presentation/bloc/notifications_bloc.dart';
import '../features/profile/presentation/cubit/profile_cubit.dart';
import '../features/requests/presentation/cubit/requests_list_cubit.dart';

/// ما يعيش بعمر جلسة المستخدم: صلاحياته، وتنسيق شركته، والبيانات التي تتشاركها
/// الشاشات. الشاشات تقرأ صلاحياتها من هنا (`context.watch<Capabilities>()`).
///
/// يوضع فوق الـ Navigator ليصل كل الصفحات، ومفتاحه معرّف المستخدم: تغيّر
/// المستخدم ينشئ كل شيء من جديد، فلا تبقى بيانات شركة سابقة في الذاكرة.
///
/// الخروج لا يهدم الجلسة فوراً: صفحاتها تبقى معروضة طوال انتقال شاشة الدخول
/// فوقها، ولو هُدمت قبلها لبحثت عن صلاحياتها وبياناتها فلم تجدها. كل صفحة منها
/// تُبنى داخل [SessionPage]، والجلسة تُهدم بعد إغلاق آخرها.
class SessionScope extends StatefulWidget {
  const SessionScope({required this.child, super.key});

  final Widget child;

  @override
  State<SessionScope> createState() => _SessionScopeState();
}

class _SessionScopeState extends State<SessionScope> {
  /// التطبيق تحت الجلسة يُنقل ولا يُعاد إنشاؤه حين تبدأ أو تنتهي
  final _app = GlobalKey();

  late final AuthBloc _auth = context.read<AuthBloc>();
  late final StreamSubscription<AuthState> _subscription;

  /// الجلسة المعروضة، وقد تكون انتهت وصفحاتها لم تُغلق بعد.
  Capabilities? _capabilities;
  CompanyFormat _format = CompanyFormat();
  int _openPages = 0;
  bool _endScheduled = false;

  @override
  void initState() {
    super.initState();
    _show(_auth.capabilities);
    _subscription = _auth.stream.listen((_) => _onAuthChanged());
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }

  void _show(Capabilities? capabilities) {
    final session = capabilities?.session;
    if (session != _capabilities?.session) {
      _format = CompanyFormat(
        currency: session?.currency,
        timezone: session?.timezone,
      );
    }
    _capabilities = capabilities;
  }

  void _onAuthChanged() {
    final next = _auth.capabilities;
    if (next == null) {
      _maybeEnd();
    } else if (next != _capabilities) {
      setState(() => _show(next));
    }
  }

  void _retain() => _openPages++;

  void _release() {
    _openPages--;
    _maybeEnd();
  }

  bool get _isOver =>
      _capabilities != null && _auth.capabilities == null && _openPages == 0;

  void _maybeEnd() {
    if (_endScheduled || !_isOver) return;
    // قد يُستدعى والشجرة مقفلة (صفحة تُغلق): الهدم بعد الإطار
    _endScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _endScheduled = false;
      if (mounted && _isOver) setState(() => _show(null));
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = KeyedSubtree(key: _app, child: widget.child);
    final capabilities = _capabilities;
    return CompanyFormatScope(
      format: _format,
      child: capabilities == null
          ? app
          : _SessionProviders(
              key: ValueKey(capabilities.session.userId),
              capabilities: () => _capabilities,
              child: RepositoryProvider.value(
                value: capabilities,
                child: _LifecycleObserver(child: app),
              ),
            ),
    );
  }
}

/// صفحة من صفحات الجلسة: الجلسة لا تُهدم ما دامت معروضة، ولو وهي تخرج.
class SessionPage extends StatefulWidget {
  const SessionPage({required this.child, super.key});

  final Widget child;

  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  late final _scope = context.findAncestorStateOfType<_SessionScopeState>();

  @override
  void initState() {
    super.initState();
    _scope?._retain();
  }

  @override
  void dispose() {
    _scope?._release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// بيانات الجلسة المشتركة. تُنشأ مرة لكل مستخدم، وتُغلق بانتهاء جلسته.
class _SessionProviders extends StatelessWidget {
  const _SessionProviders({
    required this.capabilities,
    required this.child,
    super.key,
  });

  /// صلاحيات اللحظة، تُقرأ وقت الطلب لا وقت الإنشاء.
  final Capabilities? Function() capabilities;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final initial = capabilities()!;
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<ProfileCubit>()..load()),
        BlocProvider(
          create: (_) {
            final cubit = getIt<TodayAttendanceCubit>();
            if (initial.seesAttendance) cubit.load();
            return cubit;
          },
        ),
        BlocProvider(
          create: (_) {
            final cubit = MyRequestsCubit(getIt());
            if (initial.isEmployee) cubit.load();
            return cubit;
          },
        ),
        BlocProvider(
          create: (_) => ApprovalsCubit(getIt(), capabilities)..load(),
        ),
        BlocProvider(
          create: (_) {
            final cubit = getIt<CompanyOverviewCubit>();
            // الملخص لمدير هو موظف أيضاً؛ المالك رئيسيته اللوحة كاملة
            if (initial.seesDashboard && initial.isEmployee) cubit.load();
            return cubit;
          },
        ),
        BlocProvider(
          create: (_) {
            final bloc = getIt<NotificationsBloc>();
            if (initial.seesNotifications) {
              bloc.add(const NotificationsStarted());
            }
            return bloc;
          },
        ),
      ],
      child: child,
    );
  }
}

/// يوقف بث الإشعارات والتطبيق في الخلفية، ويحدّث البيانات عند عودته.
class _LifecycleObserver extends StatefulWidget {
  const _LifecycleObserver({required this.child});

  final Widget child;

  @override
  State<_LifecycleObserver> createState() => _LifecycleObserverState();
}

class _LifecycleObserverState extends State<_LifecycleObserver>
    with WidgetsBindingObserver {
  bool _decides = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _decides = context.read<Capabilities>().decidesRequests;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // حجم الفريق يصل بعد فتح الشاشة، وقد تبدأ إنابته عن مدير أثناء الجلسة:
    // صندوق طلباته يُقرأ حين يُعرف أن له قراراً
    final decides = context.watch<Capabilities>().decidesRequests;
    if (decides && !_decides) context.read<ApprovalsCubit>().load();
    _decides = decides;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // جلسة انتهت وتنتظر إغلاق صفحاتها: لا طلبات جديدة باسمها
    if (context.read<AuthBloc>().capabilities == null) return;
    final capabilities = context.read<Capabilities>();

    if (state == AppLifecycleState.paused) getIt<AppLockCubit>().onPaused();
    if (state == AppLifecycleState.resumed) getIt<AppLockCubit>().onResumed();

    final notifications = context.read<NotificationsBloc>();
    if (state == AppLifecycleState.paused && capabilities.seesNotifications) {
      notifications.add(const NotificationsPaused());
    }
    if (state == AppLifecycleState.resumed) {
      if (capabilities.seesNotifications) {
        notifications.add(const NotificationsResumed());
      }
      if (capabilities.seesAttendance) {
        context.read<TodayAttendanceCubit>().refresh();
      }
      // طلب وصل والتطبيق في الخلفية: العدّاد على التبويب يلحق به
      if (capabilities.seesApprovals) context.read<ApprovalsCubit>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
