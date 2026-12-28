# STB — تطبيق الموظف والمدير

تطبيق Android وiOS لنظام STB ERP: Flutter وBLoC، عربي من اليمين لليسار، بهوية
الويب نفسها. تطبيق واحد لكل من له حساب: الموظف، المدير، ومالك الشركة، وما يظهر
لكل واحد تحدده صلاحياته وباقة شركته.

الباك إند في `back-end/erp-sass` وكتالوجه في `docs/README.md`. الويب في
`fornt-end/stb-erp`.

## ما يفعله

| المستخدم | ما يظهر له |
|---|---|
| موظف | البصمة من الجوال، سجل الحضور، طلب إجازة (بمرفقاتها ورصيده) وسلفة وقرض (بسقفه وما يتسع له راتبه) واستقالة، وتتبّع كل طلب وعند من يقف، قسائم الراتب بفروع التأمين وخطوات ضريبتها وPDF، عهدته وإقراره بها، خطاباته (تعريف، شهادة خبرة، إنذار) ومشاركتها صورة وإقرار الإنذار، تقييمات أدائه والإقرار بها ودوراته التدريبية (ميزة `talent_module`)، الإشعارات، تفويض الصلاحيات، ملفه |
| مدير | ما سبق، وتبويب «الإدارة» بما تتيحه صلاحياته **أو مكانه في الهيكل** (ومنه «تقييم فريقي»)، وملخص أرقام الشركة ومنه لوحتها كاملة |
| مالك بلا ملف موظف | رئيسيته لوحة الشركة كاملة، وتبويب «الإدارة»، والإشعارات، وملف الحساب |

**الطلبات** (`features/requests`) كلها من مركز الطلبات في السيرفر (`/requests/*`): هو يقول
من يرى ومن يقرر وبأي صفة، والتطبيق يعرض. صفحة الطلب `/request/:kind/:id` واحدة لصاحبه
ولمديره، تفتحها القوائم والإشعارات: بياناته، مرفقاته، بديله، ومن وافق حسب الهيكل. ومنها
القرار (ملاحظة، سبب رفض من القائمة، بديل للإجازة وصلاحياته)، وإلغاء الاعتماد، وتسليم
السلفة، وسحب الاستقالة.

**مدير بلا صلاحية اعتماد** له قرار فريقه: `teamSize` من `/requests/counts` (يُقرأ مع كل
تجديد للجلسة، فإنابة عن مدير في إجازته تبدأ وتنتهي بتاريخها).

**تبويب الإدارة**: ما ينتظر القرار (إجازات، سلف، قروض، استقالات، مكافآت)، وإجراءات
تظهر كل منها بصلاحيتها وميزة الباقة:

| الإجراء | الصلاحية | الميزة |
|---|---|---|
| لوحة الشركة (`/dashboard/overview`) | قسم واحد على الأقل من `view_sales` `view_purchases` `view_inventory` `view_employees` `view_payroll` `view_attendance_summary` | ميزة القسم |
| كل الطلبات ببحث وفلاتر | صلاحية عرض نوع واحد، أو فريق في الهيكل | ميزة النوع |
| حضور الموظفين في أي يوم | `view_attendance_summary` | `attendance_module` |
| الهيكل التنظيمي: من يتبع من، حالة اليوم، والاتصال | `view_org_chart` | `employees_module` |
| تسجيل طلب عن موظف (إجازة ببديلها، سلفة، قرض) | `view_employees` + `create_*_admin` | ميزة النوع |
| تفويضات الشركة وإلغاؤها | `approve_leave` | `leaves_module` |
| مسيرات الرواتب: عرض، إعداد مسودة، تأكيد الصرف | `view_payroll`، `generate_payroll` | `payroll_module` |
| حذف مسودة مسير لإعادة إعدادها | `delete_payroll` | `payroll_module` |
| اعتماد فواتير الشراء المسودة | `view_purchases` + `post_purchases` | `purchasing_module` |
| استلام التحويلات بين المخازن (بالعجز إن وُجد) | `view_inventory` + `receive_stock_transfers` | `inventory_module` |
| سند صرف بصورة الإيصال | `view_accounting` + `manage_expense_vouchers` | `accounting_module` |
| رسالة بمرفقاتها للجميع أو لفروع أو أقسام، ومن قرأها وأكّدها | `create_notification` + `broadcast_notification` (والأقسام `view_departments`) | — |
| رسالة لموظفين بعينهم | `create_notification` + `view_employees` | — |
| إيقاف حساب مستخدم أو إعادة تفعيله | `view_users` + `update_user` | `employees_module` |

**الدولة**: لا كلمة ولا رقم يخص دولة بعينها في التطبيق. العملة والمنطقة من الجلسة،
ومسميات الجنسية والوثيقة من `GET /hr-settings/labor`، واسم التأمينات وفروعها
والضريبة وخطواتها من القسيمة، وأقل قرض من `/loans/my-limits` (0 = أي مبلغ).

**قفل التطبيق** (اختياري، من «ملفي»): بصمة الجوال أو رمزه عند الفتح وبعد دقيقة في الخلفية
(`core/device/app_lock.dart`). لا يغطي شاشات ما قبل الدخول.

**البث اللحظي**: `NotificationsRepository.events` متحكم لا مولّد `async*` — إلغاء المولّد وهو
ينتظر حدثاً يعلّق حتى يصل التالي، فكان البث لا يعود بعد رجوع التطبيق من الخلفية.

تأكيد صرف المسير يمر بنافذة تأكيد تعرض الشهر وعدد الموظفين والصافي، ثم ببصمة
الجوال أو قفله (`DeviceAuth` في `core/device`). جوال بلا قفل أصلاً يكتفي بالنافذة.
السيرفر يبقى الحاكم: البصمة تمنع الضغطة الخاطئة، لا تمنح صلاحية.

## التشغيل

```bash
flutter pub get
flutter run --dart-define-from-file=env/dev.json    # أو "STB (dev)" من VS Code
flutter test
flutter analyze
```

- `env/dev.json`: السيرفر المحلي من محاكي أندرويد (`10.0.2.2` هو جهازك من داخله).
- `env/phone.json`: السيرفر المحلي من موبايل حقيقي بكابل USB. يحتاج مرة بعد كل
  توصيل للكابل: `adb reverse tcp:3003 tcp:3003`.
- `env/hotspot.json`: السيرفر المحلي من موبايل متصل بنقطة اتصال الكمبيوتر (Mobile Hotspot)
  بلا كابل. يحتاج مرة واحدة قاعدة في جدار حماية ويندوز تسمح بالمنفذ 3003 من شبكة
  `192.168.137.0/24`.
- `env/prod.json`: سيرفر الإنتاج، وهو الافتراضي إن لم يُمرَّر شيء. لا يعمل التطبيق
  عليه قبل رفع الباك إند: الدخول يرسل `client`، والنسخة الأقدم ترفض الحقل.

تغيير الأيقونة أو شاشة البداية: عدّل الصور في `assets/images` ثم
`dart run flutter_launcher_icons` و`dart run flutter_native_splash:create`.

## البنية

```
lib/
  main.dart
  app/                  التجميع: لا منطق عمل هنا
    bootstrap.dart      تجهيز ما قبل أول إطار
    stb_app.dart        الجذر: الثيم، اللغة، الموجّه
    session_scope.dart  ما يعيش بعمر جلسة المستخدم
    di/injector.dart    تسجيل التبعيات
    router/             المسارات وقواعد التوجيه
    shell/              الشريط السفلي
  core/                 خاص بهذا التطبيق، ولا يعرف أي ميزة
    access/             الصلاحيات والمميزات و Capabilities
    device/             هوية الجوال والموقع والبصمة
    routing/            أسماء المسارات
  features/<feature>/
    <feature>_module.dart   تسجيل تبعيات الميزة
    domain/                 الكيانات وعقد المستودع: Dart خالص
    data/                   تنفيذ المستودع وقراءة JSON
    presentation/           bloc أو cubit، pages، widgets
```

النواة المشتركة بين تطبيقي STB (هذا وتطبيق الكاشير `stb_pos`) في حزمة
`mobile-developer/stb_core`، ويُستورد منها بـ `package:stb_core/...`:

```
stb_core/lib/
  config/    AppConfig (عنوان السيرفر)
  error/     AppFailure: كل خطأ يصل الواجهة
  format/    المبالغ والأوقات بعملة الشركة ومنطقتها
  motion/    الحركة: الظهور، الضغط، العدّادات، انتقال الصفحات
  network/   ApiClient، التجديد، البث اللحظي
  session/   التوكنات والجلسة
  state/     ResourceCubit و SubmitCubit
  theme/     ألوان الهوية وأحجامها
  widgets/   مكتبة الواجهة والخلفية المتحركة
```

تعديل في `stb_core` يصل التطبيقين معاً: شغّل `flutter analyze` و`flutter test` في
كليهما بعده.

### قواعد لا تُكسر

يفرضها `test/architecture_test.dart`، فكسرها يفشل الاختبار:

- `core` لا يعرف `features` ولا `app`.
- `features` لا تعرف `app`.
- `domain` بلا Flutter ولا Dio ولا `data` ولا `presentation`.
- لا ميزة تستورد `data` من ميزة أخرى؛ تتعامل عبر `domain`.
- لا ملف فوق 350 سطراً.
- لا `GridView` في `lib`: استخدم `StbGrid`.
- لا `SafeArea` في `main_shell.dart`: كل شاشة تتولى حافتها العلوية.

وقواعد أخرى:

- **لون أو مسافة**: من `context.colors` و`StbSpace`، لا قيمة مكتوبة في شاشة.
  القيم مرآة لـ `_themes.scss` في الويب.
- **مال**: `Decimal` دائماً، ويُعرض بـ `context.fmt.money`. لا `double` لمبلغ.
- **وقت**: UTC من السيرفر، ويُعرض بـ `context.fmt` بمنطقة الشركة لا الجوال.
- **صلاحية**: شرط جديد يُكتب في `Capabilities`، لا في الشاشة. السيرفر هو الحاكم،
  والتطبيق يخفي ويوضّح فقط. الشاشة تقرأها بـ `context.watch<Capabilities>()` من
  `SessionScope`، لا من `AuthBloc`: بعد الخروج يصبح `AuthBloc` بلا صلاحيات، والصفحة
  ما زالت معروضة طوال انتقال شاشة الدخول فوقها.
- **مسار جديد**: في `app_router.dart` بـ `_page` لشاشات ما قبل الدخول، وبـ
  `_sessionPage` لما بعده. كلاهما يضع خلفية الهوية خلف الصفحة، فالصفحات شفافة ولا
  تضع خلفية لنفسها. و`_sessionPage` يبقي الجلسة حيّة ما دامت الصفحة معروضة؛ صفحة
  بعد الدخول بدونه قد تفقد بياناتها وهي تخرج عند تسجيل الخروج.
- **خطأ**: المستودع يرمي `AppFailure` برسالة عربية جاهزة، ولا يخرج نص تقني للمستخدم.
- **الشراء**: لا سعر ولا زر تجديد ولا تسجيل شركة في التطبيق. الاشتراكات تُباع خارجه.
- **هوامش**: `EdgeInsetsDirectional` لأي هامش يختلف يميناً عن يسار. `fromLTRB` ينعكس
  خطأً في العربية.
- **شيت سفلي**: `useRootNavigator: true` ليغطي الشريط السفلي، مع مسافة لشريط الإيماءات.
- **جرّب على محاكي أو جوال**: Chrome بلا شريط حالة، فأخطاء الحواف لا تظهر فيه.

### Bloc أم Cubit؟

- **`ResourceCubit`** لأي شاشة تقرأ بيانات: يكفي سطر واحد، و`ResourceView` يتولى
  التحميل والخطأ وسحب التحديث.
- **`SubmitCubit`** لأي زر إرسال: يمنع الإرسال المزدوج ويوحّد عرض الخطأ.
- **`Bloc`** لما له خطوات أو أحداث من أكثر من مصدر: `AuthBloc`، `PunchBloc`،
  `NotificationsBloc`.

لا طبقة Use Cases: القواعد على السيرفر، والطبقة هنا كانت ستكرر المستودع.

### الحركة

المدد والمنحنيات في `StbMotion` (`stb_core/lib/theme/stb_tokens.dart`)، والأدوات في
`stb_core/lib/motion`:

- **`entrance` / `staggered` / `FadeSlideIn`**: ظهور العناصر تباعاً. أول 8 عناصر فقط،
  فالقوائم الطويلة لا تتأخر.
- **`Pressable`**: انكماش خفيف عند الضغط، وهو داخل `StbCard` و`StbButton` أصلاً.
- **`CountUp` / `CountUpMoney`**: عدّ الأرقام والمبالغ.
- **`StbPageTransitionsBuilder`**: انتقال الصفحات. انزلاق iOS الأصلي يبقى على iOS.
- **الرسوم** (`fl_chart`) في `features/dashboard/presentation/widgets/dashboard_charts.dart`:
  المبالغ تبقى `Decimal`، وتصير `double` لمواضع النقاط فقط، وتُعرض بـ `context.fmt`.
- **`OrbitRing`**: حلقة رفيعة **ساكنة** حول الشعار وزر البصمة والحالات الفارغة.

### الهوية: بلا حركة دائمة (Design System «STB ERP»)

المرجع https://claude.ai/artifact/KaUosqH4uSi4sNxgQ9TMVT والقيم في
`stb_core/lib/theme/stb_colors.dart` مطابقة لـ `_themes.scss` في الويب: "أداة عمل
هادئة"، لون فعل واحد (أزرق STB)، كروت بخط 1px بلا ظل ولا زجاج، بلا تدرجات ولا توهج،
خط IBM Plex Sans Arabic (400/500/600)، والفاتح افتراضي.

- **لا شيء يطلب إطارات والشاشة واقفة.** `StbBackground` لون ثابت، والإطار الدوّار
  والنبض والبريق أُزيلت (المعاملات `ring` و`pulse` و`shine` باقية بلا أثر). كانت
  الخلفية المتحركة تُرسم كل إطار خلف كل صفحة. يحرسها `test/core/ambient_test.dart`.
- **`StbStrands`** (خطوط البيانات): الحركة الوحيدة، في شاشات الدخول ورأس الرئيسية
  فقط. كل خط يُرسم مرة في `RepaintBoundary` والحركة إزاحة `Transform`، 30 تحديثاً
  في الثانية، وتقف مع `TickerMode` والتطبيق في الخلفية وتقليل الحركة. لا تضعها في
  شاشات العمل.
- **تبديل الوضع**: `StbThemeCrossfade` في `MaterialApp.builder` يلتقط صورة الشاشة
  (`toImageSync`) ويمزجها فوق الوضع الجديد في 180ms، و`themeAnimationStyle:
  AnimationStyle.noAnimation` يمنع lerp الثيم كل إطار.
- زر البصمة ينبض 3 مرات حين يُتاح ثم يسكن.

وأثناء التحميل: `LoadingSkeleton` من `stb_core` بدل دائرة التحميل.

أي حركة جديدة تحترم `MediaQuery.disableAnimationsOf`، ولا توضع حركة لا تنتهي في
نافذة أو شيت: `pumpAndSettle` في الاختبارات لا ينتهي معها. والمنطق لا ينتظر نهاية حركة قد لا تكتمل: كارت الاعتماد يزيل الطلب
حتى لو هُدم قبل نهاية خروجه.

## إضافة ميزة

مثال: «كشف المكافآت».

1. `features/bonuses/domain/`: الكيان وعقد `BonusesRepository`.
2. `features/bonuses/data/`: تنفيذ المستودع بـ `ApiClient` و`JsonRead`.
3. `features/bonuses/presentation/`: `BonusesCubit extends ResourceCubit` والصفحة
   بـ `ResourceView`.
4. `features/bonuses/bonuses_module.dart` وسطر في `app/di/injector.dart`.
5. المسار في `core/routing/app_routes.dart`، وفي `app/router/app_router.dart` بـ
   `_sessionPage`.
6. شرط الظهور في `Capabilities`، والصلاحية والميزة في `core/access/app_access.dart`
   بنفس أسمائها في الباك إند.

تطبيق الطيار لاحقاً: انقل `core` إلى حزمة مشتركة (Pub workspace). `core` لا يعرف
شيئاً عن الميزات، فالنقل آلي.

## الاختبارات

```bash
flutter test                      # وحدات، حدود الطبقات، الـ BLoCs
```

**اختبار العقد** يشغّل طبقة البيانات الفعلية ضد سيرفر حقيقي، لأن باقي الاختبارات
تستخدم ردوداً مكتوبة باليد:

```bash
flutter test test/contract --dart-define=LIVE_API=http://localhost:3003 \
  --dart-define=LIVE_OWNER=<بريد مالك شركة> --dart-define=LIVE_PASSWORD=<كلمة المرور>
```

يحتاج شركة باقتها فيها `mobile_attendance` وموديولات الموارد البشرية، ويجهّز الباقي
بنفسه (`live_client.dart`): مدير بالهيكل وموظفة تحته ومسير مصروف. **يضيف ويغيّر في
الشركة**: شغّله على نسخة من القاعدة، ولا يُشغَّل على الإنتاج. و`API_BASE_URL` في بيئة
السيرفر يجب أن يكون عنوانه هو: روابط المرفقات تُبنى منه.

## قبل الرفع على المتاجر

- **بصمة الجوال** (`local_auth`): `MainActivity` يرث `FlutterFragmentActivity`، وثيم
  `LaunchTheme` في `values` و`values-night` أصله AppCompat (أندرويد 8 وما قبله
  يتعطل بدونه). `dart run flutter_native_splash:create` يعيد كتابة هذه الملفات:
  راجع أصل الثيم بعده.

- **توقيع أندرويد**: ضع `android/key.properties` (`storeFile`، `storePassword`،
  `keyAlias`، `keyPassword`) ومفتاحه، وهما خارج git. بدونه يُوقَّع الإصدار بمفتاح debug
  ليعمل على جهازك، ولا يقبله متجر.
- **iOS**: لم يُبنَ بعد (يحتاج Mac). المعرّف `com.stblink.employee` يجب تسجيله في
  حساب Apple، وكذلك في Google Play.
- **الإشعارات والتطبيق مغلق**: تحتاج Firebase. حالياً الإشعارات لحظية والتطبيق
  مفتوح فقط، وتُحدَّث عند فتحه.
- **حساب تجريبي** للمراجعين في المتجرين.
- **سياسة الخصوصية**: التطبيق يقرأ الموقع لحظة البصمة ويحفظه مع البصمة.
- `MOBILE_MIN_VERSION` على السيرفر: يجبر الإصدارات الأقدم على التحديث، فلا تحذف
  حقلاً من الـ API قبل رفعه.

الخط IBM Plex Sans Arabic برخصة SIL OFL (`assets/fonts/plex/OFL.txt`).

**صور الشاشات الحقيقية** بالوضعين (Windows أو محاكي، على الباك إند المحلي):
`integration_test/screens_test.dart` — الأمر والمعاملات في رأس الملف.
