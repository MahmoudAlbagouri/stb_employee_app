import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../pages/letter_page.dart';

/// يلتقط الخطاب كما يظهر صورةً ويفتح قائمة المشاركة: حفظ، طباعة، أو إرسال.
/// يعمل بلا إنترنت بعد فتح الخطاب.
class LetterShareButton extends StatefulWidget {
  const LetterShareButton({required this.paperKey, super.key});

  final GlobalKey paperKey;

  @override
  State<LetterShareButton> createState() => _LetterShareButtonState();
}

class _LetterShareButtonState extends State<LetterShareButton> {
  bool _busy = false;

  Future<void> _share() async {
    final letter = context.read<LetterCubit>().state.dataOrNull;
    final boundary = widget.paperKey.currentContext?.findRenderObject();
    if (letter == null || boundary is! RenderRepaintBoundary) return;
    // مكان الزر: قائمة المشاركة على الآيباد تحتاج نقطة تخرج منها
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? Rect.zero
        : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _busy = true);
    try {
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) throw StateError('png');
      final name = 'letter_${letter.number}.png';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              data.buffer.asUint8List(),
              mimeType: 'image/png',
              name: name,
            ),
          ],
          fileNameOverrides: [name],
          sharePositionOrigin: origin,
        ),
      );
    } on Object {
      if (mounted) context.showError('تعذّر تجهيز صورة الخطاب، حاول مجدداً');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = context.select(
      (LetterCubit cubit) => cubit.state.dataOrNull?.content != null,
    );
    return IconButton(
      tooltip: 'مشاركة الخطاب صورة',
      onPressed: _busy || !ready ? null : _share,
      icon: _busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(LucideIcons.share2, size: 20),
    );
  }
}
