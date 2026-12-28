import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/expense.dart';

/// حقل اختيار حساب: يفتح قائمة بحث بالاسم أو الكود.
class AccountField extends StatelessWidget {
  const AccountField({
    required this.label,
    required this.accounts,
    required this.value,
    required this.onChanged,
    this.errorText,
    super.key,
  });

  final String label;
  final List<LedgerAccount> accounts;
  final LedgerAccount? value;
  final ValueChanged<LedgerAccount> onChanged;
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final picked = await showModalBottomSheet<LedgerAccount>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (_) => _AccountSearch(title: label, accounts: accounts),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StbFieldLabel(label),
        InkWell(
          onTap: () => _pick(context),
          borderRadius: StbRadius.field,
          child: InputDecorator(
            decoration: InputDecoration(
              errorText: errorText,
              suffixIcon: Icon(
                LucideIcons.chevronDown,
                size: 18,
                color: colors.textMuted,
              ),
            ),
            child: Text(
              value?.label ?? 'اختر الحساب',
              style: textTheme.bodyMedium?.copyWith(
                color: value == null ? colors.textMuted : null,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AccountSearch extends StatefulWidget {
  const _AccountSearch({required this.title, required this.accounts});

  final String title;
  final List<LedgerAccount> accounts;

  @override
  State<_AccountSearch> createState() => _AccountSearchState();
}

class _AccountSearchState extends State<_AccountSearch> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim();
    final matches = widget.accounts
        .where((a) => a.name.contains(query) || a.code.startsWith(query))
        .toList();
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: StbSpace.s4),
              child: TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'ابحث في ${widget.title}',
                  prefixIcon: const Icon(LucideIcons.search, size: 18),
                ),
              ),
            ),
            Expanded(
              child: matches.isEmpty
                  ? const EmptyView(title: 'لا حساب بهذا الاسم')
                  : ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (context, index) => ListTile(
                        title: Text(matches[index].name),
                        subtitle: Text(matches[index].code),
                        onTap: () => Navigator.pop(context, matches[index]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// صورة الإيصال: تصوير أو اختيار من الصور، ومعاينتها قبل الحفظ.
class ReceiptPicker extends StatelessWidget {
  const ReceiptPicker({
    required this.image,
    required this.onChanged,
    super.key,
  });

  final Uint8List? image;
  final ValueChanged<({Uint8List bytes, String name})?> onChanged;

  Future<void> _pick(ImageSource source) async {
    // تصغير على الجهاز: إيصال مقروء بأقل من حد السيرفر (5MB)
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (file == null) return;
    onChanged((bytes: await file.readAsBytes(), name: file.name));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final image = this.image;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StbFieldLabel('صورة الإيصال (اختيارية)'),
        if (image != null)
          Stack(
            children: [
              ClipRRect(
                borderRadius: StbRadius.card,
                child: Image.memory(
                  image,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              PositionedDirectional(
                top: StbSpace.s2,
                end: StbSpace.s2,
                child: IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: colors.scrim),
                  onPressed: () => onChanged(null),
                  icon: const Icon(
                    LucideIcons.x,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(
                child: StbButton(
                  label: 'تصوير',
                  icon: LucideIcons.camera,
                  variant: StbButtonVariant.secondary,
                  onPressed: () => _pick(ImageSource.camera),
                ),
              ),
              const SizedBox(width: StbSpace.s2),
              Expanded(
                child: StbButton(
                  label: 'من الصور',
                  icon: LucideIcons.image,
                  variant: StbButtonVariant.secondary,
                  onPressed: () => _pick(ImageSource.gallery),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
