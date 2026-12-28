abstract interface class AuthRepository {
  Future<void> login({required String email, required String password});

  /// يلغي الجلسة على السيرفر ثم يمسحها من الجهاز.
  Future<void> logout();

  Future<void> acceptDisclaimer();

  Future<void> forgotPassword(String email);

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  /// تغيير كلمة المرور من «ملفي» بالحالية: هذا الجهاز يبقى داخلاً وباقي
  /// الأجهزة تخرج. الحالية خاطئة ← 400، و5 أخطاء ← 429 لربع ساعة.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// مميزات باقة الشركة؛ `null` إن تعذر معرفتها الآن.
  Future<Set<String>?> planFeatures();

  /// من تحته في الهيكل ومن ينوب عنهم؛ `null` إن تعذر معرفته الآن.
  Future<int?> teamSize();

  /// هل هذا الإصدار أقدم من أقل إصدار يسمح به السيرفر؟
  Future<bool> isUpdateRequired();
}
