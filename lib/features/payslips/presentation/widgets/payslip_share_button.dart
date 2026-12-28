import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/payslips_repository.dart';
import '../pages/payslip_detail_page.dart';

/// ينزّل القسيمة PDF ويفتح قائمة المشاركة: حفظ، طباعة، أو إرسال للبنك.
class PayslipShareButton extends StatefulWidget {
  const PayslipShareButton({required this.id, super.key});

  final String id;

  @override
  State<PayslipShareButton> createState() => _PayslipShareButtonState();
}

class _PayslipShareButtonState extends State<PayslipShareButton> {
  bool _loading = false;

  Future<void> _share() async {
    final summary = context
        .read<PayslipDetailCubit>()
        .state
        .dataOrNull
        ?.summary;
    // مكان الزر: قائمة المشاركة على الآيباد تحتاج نقطة تخرج منها
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? Rect.zero
        : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _loading = true);
    try {
      final bytes = await getIt<PayslipsRepository>().pdf(widget.id);
      final name = summary == null
          ? 'payslip.pdf'
          : 'payslip_${summary.year}_${summary.month}.pdf';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              Uint8List.fromList(bytes),
              mimeType: 'application/pdf',
              name: name,
            ),
          ],
          fileNameOverrides: [name],
          sharePositionOrigin: origin,
        ),
      );
    } on Object catch (error) {
      if (mounted) context.showError(toFailure(error).message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'القسيمة PDF',
    onPressed: _loading ? null : _share,
    icon: _loading
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(LucideIcons.share2, size: 20),
  );
}
