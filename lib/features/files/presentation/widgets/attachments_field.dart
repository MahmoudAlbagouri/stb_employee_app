import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../cubit/attachments_cubit.dart';

enum _Source {
  camera('تصوير', LucideIcons.camera),
  gallery('من الصور', LucideIcons.image),
  document('ملف PDF', LucideIcons.fileText);

  const _Source(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// حقل المرفقات في أي نموذج: حتى 5 صور أو ملفات PDF، تُرفع فور اختيارها.
class AttachmentsField extends StatelessWidget {
  const AttachmentsField({required this.label, super.key});

  final String label;

  Future<void> _pick(BuildContext context) async {
    final cubit = context.read<AttachmentsCubit>();
    final source = await showModalBottomSheet<_Source>(
      context: context,
      useRootNavigator: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final source in _Source.values)
              ListTile(
                leading: Icon(source.icon, color: sheetContext.colors.accent),
                title: Text(source.label),
                onTap: () => Navigator.pop(sheetContext, source),
              ),
          ],
        ),
      ),
    );
    switch (source) {
      case null:
        return;
      case _Source.camera:
        await _image(cubit, ImageSource.camera);
      case _Source.gallery:
        await _image(cubit, ImageSource.gallery);
      case _Source.document:
        await _document(cubit);
    }
  }

  /// تصغير على الجهاز: صورة مستند مقروءة بأقل من حد السيرفر (5MB).
  Future<void> _image(AttachmentsCubit cubit, ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (file != null) await cubit.add(await file.readAsBytes(), file.name);
  }

  Future<void> _document(AttachmentsCubit cubit) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      withData: true,
    );
    final file = result?.files.firstOrNull;
    final bytes = file?.bytes;
    if (file != null && bytes != null) await cubit.add(bytes, file.name);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AttachmentsCubit, AttachmentsState>(
      listenWhen: (_, current) => current.error != null,
      listener: (context, state) => context.showError(state.error!.message),
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StbFieldLabel(label),
          for (final item in state.items) _DraftRow(item),
          if (!state.isFull)
            StbButton(
              label: 'إرفاق صورة أو PDF',
              icon: LucideIcons.paperclip,
              variant: StbButtonVariant.secondary,
              onPressed: () => unawaited(_pick(context)),
            ),
        ],
      ),
    );
  }
}

class _DraftRow extends StatelessWidget {
  const _DraftRow(this.item);

  final AttachmentDraft item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: StbSpace.s2),
      child: Row(
        children: [
          if (item.file == null)
            const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(LucideIcons.circleCheck, size: 18, color: colors.success),
          const SizedBox(width: StbSpace.s2),
          Expanded(
            child: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          IconButton(
            tooltip: 'إزالة',
            onPressed: () => context.read<AttachmentsCubit>().remove(item),
            icon: Icon(LucideIcons.x, size: 18, color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}
