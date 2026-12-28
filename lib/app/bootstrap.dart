import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_10y.dart' as timezones;

import 'di/injector.dart';
import 'stb_app.dart';

/// تجهيز ما قبل أول إطار، ثم تشغيل التطبيق.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // الرسم من حافة الشاشة لحافتها: كل صفحة تأخذ مسافة شريط الحالة بنفسها
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  timezones.initializeTimeZones();
  await initializeDateFormatting('ar');
  // الأرقام لاتينية في كل التطبيق، مثل الويب
  DateFormat.useNativeDigitsByDefaultFor('ar', false);

  await configureDependencies();

  runApp(const StbApp());
}
