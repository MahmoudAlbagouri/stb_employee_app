// يكتب صور integration_test/screens_test.dart (تصل base64 من الجهاز) في SHOTS_DIR
import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    final dir = Platform.environment['SHOTS_DIR'] ?? 'build/shots';
    await Directory(dir).create(recursive: true);
    for (final entry in (data ?? const <String, dynamic>{}).entries) {
      await File(
        '$dir/${entry.key}.png',
      ).writeAsBytes(base64Decode(entry.value as String));
    }
  },
);
