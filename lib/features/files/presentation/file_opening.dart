import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/widgets/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/app_file.dart';

/// يفتح مرفقاً: الصورة داخل التطبيق، وغيرها بتطبيق الجوال المناسب. الرابط
/// الموقَّع هو الإذن، فلا يُرسل توكن لتطبيق آخر.
Future<void> openFile(BuildContext context, AppFile file) async {
  final url = file.url;
  if (url == null) {
    context.showError('حدّث الصفحة ثم افتح الملف من جديد');
    return;
  }
  if (file.isImage) {
    await showDialog<void>(
      context: context,
      builder: (_) => _ImageViewer(url: url, name: file.name),
    );
    return;
  }
  await openExternal(context, Uri.parse(url));
}

/// رابط خارج التطبيق (ملف، هاتف، بريد)، برسالة واضحة إن لم يوجد ما يفتحه.
Future<void> openExternal(BuildContext context, Uri uri) async {
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    opened = false;
  }
  if (!opened && context.mounted) {
    context.showError('لا يوجد تطبيق على الجوال يفتح هذا');
  }
}

class _ImageViewer extends StatelessWidget {
  const _ImageViewer({required this.url, required this.name});

  final String url;
  final String name;

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    backgroundColor: Colors.black,
    child: Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            maxScale: 5,
            child: Image.network(
              url,
              fit: BoxFit.contain,
              semanticLabel: name,
              loadingBuilder: (_, child, progress) => progress == null
                  ? child
                  : const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
              errorBuilder: (_, _, _) => const Center(
                child: Text(
                  'تعذر تحميل الصورة',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: AlignmentDirectional.topEnd,
            child: IconButton(
              tooltip: 'إغلاق',
              onPressed: () => unawaited(Navigator.maybePop(context)),
              icon: const Icon(LucideIcons.x, color: Colors.white),
            ),
          ),
        ),
      ],
    ),
  );
}
