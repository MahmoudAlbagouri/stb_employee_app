import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:stb_core/error/app_failure.dart';

class DeviceLocation {
  const DeviceLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.isMocked,
  });

  final double latitude;
  final double longitude;

  /// دقة القراءة بالمتر
  final double accuracy;

  /// قراءة من تطبيق تزوير موقع (أندرويد). السيرفر يرفض البصمة بها.
  final bool isMocked;
}

/// يحتاج التطبيق الموقع لحظة البصمة فقط، ولا يتتبعه في الخلفية.
abstract interface class LocationService {
  Future<DeviceLocation> current();
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  static const _timeout = Duration(seconds: 20);

  /// ما يُنتظر فيه GPS قبل قبول موقع الشبكة
  static const _gpsGrace = Duration(seconds: 4);

  @override
  Future<DeviceLocation> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const UnexpectedFailure(
        'فعّل خدمة الموقع في جوالك ثم أعد المحاولة',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const UnexpectedFailure(
        'البصمة تحتاج إذن الموقع للتأكد من وجودك في الفرع',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const UnexpectedFailure(
        'إذن الموقع مغلق — افتحه من إعدادات الجوال',
      );
    }

    // داخل المباني قد لا يلتقط GPS إشارة أبداً، وطلب الدقة العالية وحده على
    // أندرويد ينتظره حتى المهلة. موقع الشبكة (Wi-Fi) يصل في ثوانٍ.
    // iOS يعطي موقع الشبكة ضمن الطلب نفسه، ولا يقبل طلبين معاً.
    final precise = _fix(LocationAccuracy.high);
    final position = defaultTargetPlatform == TargetPlatform.android
        ? await preferPrecise(
            precise,
            _fix(LocationAccuracy.medium),
            grace: _gpsGrace,
          )
        : await precise;

    if (position == null) {
      throw const UnexpectedFailure(
        'تعذر تحديد موقعك — اقترب من مكان مفتوح وأعد المحاولة',
      );
    }
    return DeviceLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      isMocked: position.isMocked,
    );
  }

  /// قراءة واحدة، أو null إن فشلت أو انتهت المهلة.
  Future<Position?> _fix(LocationAccuracy accuracy) =>
      Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: accuracy,
          timeLimit: _timeout,
        ),
      ).then<Position?>((position) => position, onError: (Object _) => null);
}

/// يعيد [precise] إن وصل خلال [grace]، وإلا أول قراءة تصل من الاثنين،
/// أو null إن فشلا معاً. القراءتان لا ترميان خطأ: الفشل null.
Future<T?> preferPrecise<T extends Object>(
  Future<T?> precise,
  Future<T?> fallback, {
  required Duration grace,
}) async {
  final early = await precise.timeout(grace, onTimeout: () => null);
  if (early != null) return early;

  final first = Completer<T?>();
  var pending = 2;
  for (final reading in [precise, fallback]) {
    unawaited(
      reading.then((value) {
        if (first.isCompleted) return;
        if (value != null) {
          first.complete(value);
        } else if (--pending == 0) {
          first.complete(null);
        }
      }),
    );
  }
  return first.future;
}
