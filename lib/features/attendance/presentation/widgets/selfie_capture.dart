import 'package:image_picker/image_picker.dart';

/// صورة الموظف مع البصمة: الكاميرا الأمامية، مصغّرة على الجهاز (أقل بكثير من
/// حد السيرفر 5MB). `null` = أغلق الكاميرا بلا صورة.
Future<List<int>?> captureSelfie() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.camera,
    preferredCameraDevice: CameraDevice.front,
    maxWidth: 720,
    imageQuality: 70,
  );
  return file?.readAsBytes();
}
