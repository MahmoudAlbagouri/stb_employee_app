import 'package:local_auth/local_auth.dart';

/// يتأكد أن صاحب الجوال هو من يضغط، قبل إجراء لا رجوع فيه (صرف المسير): بصمة
/// أو وجه أو رمز قفل الجوال، أيها ضبطه. ليس صلاحية: السيرفر يبقى الحاكم، وهذا
/// يمنع الضغطة الخاطئة والجوال المفتوح في يد غير صاحبه.
abstract interface class DeviceAuth {
  /// `true` = تأكد، أو الجوال بلا قفل أصلاً فلا شيء يُتحقق به.
  Future<bool> confirm(String reason);
}

class LocalDeviceAuth implements DeviceAuth {
  LocalDeviceAuth([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> confirm(String reason) async {
    try {
      if (!await _auth.isDeviceSupported()) return true;
      return await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException catch (error) {
      // جوال بلا قفل: نافذة التأكيد قبلها هي الحاجز الوحيد
      return error.code == LocalAuthExceptionCode.noCredentialsSet;
    }
  }
}
