import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';

import '../../domain/app_file.dart';
import '../file_opening.dart';

IconData fileIcon(AppFile file) =>
    file.isImage ? LucideIcons.image : LucideIcons.fileText;

/// `120 ك.ب`، `1.4 م.ب`
String? fileSizeLabel(int? bytes) => switch (bytes) {
  null => null,
  < 1024 * 1024 => '${(bytes / 1024).ceil()} ك.ب',
  _ => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} م.ب',
};

/// مرفقات للعرض: الضغط يفتح المرفق.
class AttachmentsList extends StatelessWidget {
  const AttachmentsList(this.files, {super.key});

  final List<AppFile> files;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final file in files)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            onTap: () => openFile(context, file),
            leading: file.isImage && file.url != null
                ? ClipRRect(
                    borderRadius: StbRadius.field,
                    child: Image.network(
                      file.url!,
                      width: 40,
                      height: 40,
                      cacheWidth: 120,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Icon(fileIcon(file), color: colors.textMuted),
                    ),
                  )
                : Icon(fileIcon(file), color: colors.accent),
            title: Text(
              file.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelLarge,
            ),
            subtitle: switch (fileSizeLabel(file.size)) {
              null => null,
              final label => Text(label, style: textTheme.bodySmall),
            },
            trailing: Icon(
              LucideIcons.externalLink,
              size: 16,
              color: colors.textMuted,
            ),
          ),
      ],
    );
  }
}
