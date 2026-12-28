import 'package:package_info_plus/package_info_plus.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/network/access_sync.dart';
import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/session/auth_tokens.dart';
import 'package:stb_core/session/session.dart';
import 'package:stb_core/session/session_manager.dart';
import 'package:stb_core/utils/json.dart';

import '../domain/auth_repository.dart';
import 'version_compare.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._api, this._session, this._access);

  final ApiClient _api;
  final SessionManager _session;
  final AccessSync _access;

  @override
  Future<void> login({required String email, required String password}) async {
    final body = await _api.postMap(
      '/auth/login',
      // client: جلسة الموبايل أطول من الويب (انظر auth-sessions في الباك إند)
      body: {'email': email, 'password': password, 'client': 'mobile'},
      auth: false,
      headers: thinTokenHeaders,
    );
    final tokens = _tokensFrom(body);
    final session = Session.fromAccessToken(tokens.accessToken);
    if (session == null) throw const UnexpectedFailure();
    if (session.isSystemAdmin || session.tenantId == null) {
      throw const ApiFailure(
        'هذا التطبيق لمستخدمي الشركات — ادخل من لوحة التحكم',
        statusCode: 403,
      );
    }
    await _session.establish(tokens);
    // الصلاحيات من السيرفر قبل أن تقرر الواجهة ما تعرضه (التوكن هوية فقط)
    await _access.load();
  }

  @override
  Future<void> logout() async {
    final refreshToken = _session.refreshToken;
    try {
      if (refreshToken != null) {
        await _api.post('/auth/logout', auth: false, bearer: refreshToken);
      }
    } on AppFailure {
      // بلا إنترنت: الجلسة تنتهي وحدها بانتهاء عمر توكنها
    }
    await _session.clear();
  }

  @override
  Future<void> acceptDisclaimer() async {
    final body = await _api.postMap('/auth/accept-disclaimer', body: const {});
    await _session.establish(_tokensFrom(body));
    await _access.load();
  }

  @override
  Future<void> forgotPassword(String email) =>
      _api.post('/auth/forgot-password', body: {'email': email}, auth: false);

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => _api.post(
    '/auth/reset-password',
    body: {'email': email, 'code': code, 'newPassword': newPassword},
    auth: false,
  );

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _api.post(
    '/auth/change-password',
    body: {'currentPassword': currentPassword, 'newPassword': newPassword},
  );

  @override
  Future<Set<String>?> planFeatures() async {
    try {
      final access = await _api.getMap('/subscriptions/me/access');
      return access.strList('features').toSet();
    } on AppFailure {
      return null;
    }
  }

  @override
  Future<int?> teamSize() async {
    try {
      return (await _api.getMap('/requests/counts')).integer('team');
    } on AppFailure {
      return null;
    }
  }

  @override
  Future<bool> isUpdateRequired() async {
    try {
      final config = await _api.getMap('/auth/app-config');
      final minimum = config.strOrNull('minMobileVersion');
      if (minimum == null) return false;
      final current = (await PackageInfo.fromPlatform()).version;
      return isVersionOlder(current, minimum);
    } on AppFailure {
      // بلا إنترنت أو سيرفر أقدم: لا نحجب التطبيق
      return false;
    }
  }

  AuthTokens _tokensFrom(JsonMap body) =>
      AuthTokens.tryParse(body) ?? (throw const UnexpectedFailure());
}
