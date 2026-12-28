import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

/// هوية هذا التثبيت، وبها يُربط الجوال بالموظف عند البصمة.
///
/// معرّف عشوائي محفوظ في التخزين الآمن، لا رقم عتاد الجهاز: المنصتان تمنعان
/// قراءته، ولا حاجة لبيانات أكثر مما يلزم.
class DeviceIdentity {
  DeviceIdentity(this._storage, this._deviceInfo);

  static const _key = 'stb_device_id';

  final FlutterSecureStorage _storage;
  final DeviceInfoPlugin _deviceInfo;

  Future<String> id() async {
    final stored = await _storage.read(key: _key);
    if (stored != null) return stored;
    final created = const Uuid().v4();
    await _storage.write(key: _key, value: created);
    return created;
  }

  /// اسم يعرضه المدير عند فك ربط الجوال.
  Future<String> name() async {
    if (kIsWeb) return 'متصفح';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => _androidName(),
      TargetPlatform.iOS => _iosName(),
      _ => Future.value('جهاز'),
    };
  }

  Future<String> _androidName() async {
    final info = await _deviceInfo.androidInfo;
    return '${info.manufacturer} ${info.model}';
  }

  Future<String> _iosName() async =>
      (await _deviceInfo.iosInfo).utsname.machine;
}
