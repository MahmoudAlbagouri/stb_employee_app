import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// حدود الطبقات مكتوبة كاختبار: كسرها يفشل بدل أن يتسرب بهدوء.
///
/// - `core` لا يعرف `features` ولا `app`.
/// - `features` لا تعرف `app`.
/// - `domain` لا يعرف Flutter ولا الشبكة ولا `data` ولا `presentation`.
/// - لا ميزة تستورد `data` من ميزة أخرى.
void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList();

  Iterable<(String path, String target)> imports() sync* {
    final importLine = RegExp(r'''^(?:import|export) '([^']+)';''');
    for (final file in files) {
      final path = file.path.replaceAll(r'\', '/');
      for (final line in file.readAsLinesSync()) {
        final target = importLine.firstMatch(line)?.group(1);
        if (target != null) yield (path, _resolve(path, target));
      }
    }
  }

  void expectNoViolation(
    String rule,
    bool Function(String path, String target) isViolation,
  ) {
    final violations = [
      for (final (path, target) in imports())
        if (isViolation(path, target)) '$path → $target',
    ];
    expect(violations, isEmpty, reason: rule);
  }

  test('core does not depend on features or app', () {
    expectNoViolation(
      'core مستقل عن كل ما فوقه',
      (path, target) =>
          path.startsWith('lib/core/') &&
          (target.startsWith('lib/features/') || target.startsWith('lib/app/')),
    );
  });

  test('features do not depend on app', () {
    expectNoViolation(
      'الميزات لا تعرف طبقة التجميع',
      (path, target) =>
          path.startsWith('lib/features/') && target.startsWith('lib/app/'),
    );
  });

  test('domain stays pure', () {
    const forbidden = [
      'package:flutter/',
      'package:flutter_bloc/',
      'package:dio/',
      '/data/',
      '/presentation/',
    ];
    expectNoViolation(
      'domain بلا إطار عمل ولا تفاصيل تنفيذ',
      (path, target) =>
          path.contains('/domain/') && forbidden.any(target.contains),
    );
  });

  test('no feature reaches into the data layer of another', () {
    expectNoViolation(
      'الميزات تتعامل عبر domain فقط',
      (path, target) =>
          target.contains('/data/') &&
          target.startsWith('lib/features/') &&
          path.startsWith('lib/features/') &&
          _featureOf(path) != _featureOf(target),
    );
  });

  test('lib avoids what only breaks on a real device', () {
    final grids = [
      for (final file in files)
        if (file.readAsStringSync().contains(RegExp(r'\bGridView[.(]')))
          file.path,
    ];
    expect(grids, isEmpty, reason: 'StbGrid بدل GridView: انظر تعليقه');

    final shell = File('lib/app/shell/main_shell.dart').readAsStringSync();
    expect(
      shell.contains('SafeArea('),
      isFalse,
      reason: 'كل صفحة تأخذ مسافة شريط الحالة بنفسها: لا تُضاف فوقها',
    );
  });

  test('files stay small enough to read', () {
    const limit = 350;
    final tooLong = [
      for (final file in files)
        if (file.readAsLinesSync().length > limit) file.path,
    ];
    expect(tooLong, isEmpty, reason: 'ملف أطول من $limit سطراً يُقسَّم');
  });
}

String _featureOf(String path) => path.split('/')[2];

String _resolve(String from, String target) {
  if (target.startsWith('package:stp_employee/')) {
    return 'lib/${target.substring('package:stp_employee/'.length)}';
  }
  if (target.startsWith('package:') || target.startsWith('dart:')) {
    return target;
  }
  final parts = from.split('/')..removeLast();
  for (final part in target.split('/')) {
    if (part == '..') {
      parts.removeLast();
    } else if (part != '.') {
      parts.add(part);
    }
  }
  return parts.join('/');
}
