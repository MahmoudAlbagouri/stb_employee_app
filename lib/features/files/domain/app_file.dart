import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

/// ملف على السيرفر. رابطه موقَّع ويصلح ساعة، ولا يُحفظ على الجهاز.
class AppFile extends Equatable {
  const AppFile({
    required this.id,
    required this.name,
    required this.mimeType,
    this.size,
    this.url,
  });

  factory AppFile.fromJson(JsonMap json) => AppFile(
    id: json.str('id'),
    name: json.str('name', 'ملف'),
    mimeType: json.str('mimeType'),
    size: json.intOrNull('size'),
    url: json.strOrNull('url'),
  );

  final String id;
  final String name;
  final String mimeType;
  final int? size;

  /// `null` في البث اللحظي: يُطلب عند الفتح
  final String? url;

  bool get isImage => mimeType.startsWith('image/');

  @override
  List<Object?> get props => [id, name, mimeType, size, url];
}

/// غرض الرفع: مسار الرفع في السيرفر، وما يقبله كل غرض يقرره هو.
enum FileCategory {
  request,
  message,

  /// صورة الموظف مع بصمة الجوال (صور فقط)
  attendance;

  static const maxFiles = 5;
  static const maxBytes = 5 * 1024 * 1024;
}
