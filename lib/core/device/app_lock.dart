import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'device_auth.dart';

class AppLockState extends Equatable {
  const AppLockState({required this.enabled, required this.locked});

  /// اختاره المستخدم من «ملفي»
  final bool enabled;
  final bool locked;

  @override
  List<Object?> get props => [enabled, locked];
}

/// قفل التطبيق ببصمة الجوال أو رمزه: عند فتحه، وبعد دقيقة في الخلفية. اختياري،
/// ولا يغني عن قفل الجوال: يحمي جوالاً مفتوحاً في يد غير صاحبه.
class AppLockCubit extends Cubit<AppLockState> {
  AppLockCubit(this._preferences, this._device, {DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(
        AppLockState(
          enabled: _preferences.getBool(_key) ?? false,
          locked: _preferences.getBool(_key) ?? false,
        ),
      );

  static const _key = 'app_lock';
  static const _grace = Duration(minutes: 1);

  final SharedPreferences _preferences;
  final DeviceAuth _device;
  final DateTime Function() _now;

  DateTime? _pausedAt;
  bool _asking = false;

  Future<bool> setEnabled({required bool enabled}) async {
    // التفعيل والإيقاف كلاهما بالبصمة: لا يوقفه من وجد الجوال مفتوحاً
    final confirmed = await _device.confirm(
      enabled ? 'تفعيل قفل التطبيق' : 'إيقاف قفل التطبيق',
    );
    if (!confirmed) return false;
    await _preferences.setBool(_key, enabled);
    emit(AppLockState(enabled: enabled, locked: false));
    return true;
  }

  void onPaused() => _pausedAt = _now();

  void onResumed() {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    if (!state.enabled || pausedAt == null || _asking) return;
    if (_now().difference(pausedAt) >= _grace) {
      emit(const AppLockState(enabled: true, locked: true));
    }
  }

  Future<void> unlock() async {
    if (!state.locked || _asking) return;
    // نافذة النظام تضع التطبيق في الخلفية: لا تُحسب غياباً
    _asking = true;
    try {
      if (await _device.confirm('افتح تطبيق STB') && !isClosed) {
        emit(AppLockState(enabled: state.enabled, locked: false));
      }
    } finally {
      _asking = false;
    }
  }
}
