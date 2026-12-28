import 'dart:convert';

import 'package:stb_core/session/auth_tokens.dart';
import 'package:stb_core/session/session.dart';
import 'package:stb_core/session/token_storage.dart';

/// توكن بالحمولة المطلوبة، بلا توقيع حقيقي: التطبيق لا يتحقق من التوقيع.
String tokenWith(Map<String, dynamic> claims) {
  String encode(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${encode({'alg': 'none'})}.${encode(claims)}.signature';
}

AuthTokens tokensFor(
  String userId, {
  bool disclaimerAccepted = true,
  String refresh = 'refresh',
}) => AuthTokens(
  accessToken: tokenWith({
    'sub': userId,
    'tenantId': 't1',
    'employeeId': 'e1',
    'isDisclaimerAccepted': disclaimerAccepted,
  }),
  refreshToken: refresh,
);

Session sessionFor({
  String? employeeId,
  bool isSuperAdmin = false,
  Set<String> permissions = const {},
  bool teamScoped = false,
}) => Session(
  userId: 'u1',
  tenantId: 't1',
  employeeId: employeeId,
  isSuperAdmin: isSuperAdmin,
  isSystemAdmin: false,
  isDisclaimerAccepted: true,
  permissions: permissions,
  teamScoped: teamScoped,
);

class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage([this.tokens]);

  AuthTokens? tokens;

  @override
  Future<AuthTokens?> read() async => tokens;

  @override
  Future<void> write(AuthTokens tokens) async => this.tokens = tokens;

  @override
  Future<void> clear() async => tokens = null;
}
