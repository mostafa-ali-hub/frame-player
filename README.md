# Frame — كود المصدر

مشغّل فيديو أوفلاين لأندرويد، مكتوب بـ Flutter (Dart) مع طبقة أندرويد أصلية بـ Kotlin على Media3 / ExoPlayer.

- **النسخة في هذا الأرشيف:** 1.4.3 (versionCode 143) — وهي نفس النسخة اللي اتبنت منها الـAPK اللي على تليفونك.
- **الحزمة:** `com.frame.player`
- **أقل إصدار أندرويد:** 8.0 (API 26)، وبيتبني على targetSdk 36.
- **مفيش إنترنت:** التطبيق مالوش صلاحية `INTERNET` خالص، وكل حاجة بتشتغل على الجهاز.

## اللي جوه المشروع

```
lib/                 كود التطبيق (Dart)
  core/              الإعدادات، قاعدة البيانات (Drift)، الثيم والتصميم، الراوتر، المشغل
  features/          الشاشات: الرئيسية، المكتبة، المشغل، البحث، الإعدادات، السجل، الإشارات
android/             طبقة أندرويد الأصلية (Kotlin، Media3، خدمة التشغيل في الخلفية)
pigeons/             تعريف قناة الاتصال بين Dart وKotlin (Pigeon)
assets/              الخطوط (Noto Sans Arabic + Roboto) والشعار
design/              مادة التصميم: لقطات المعاينة، سكتش الـ٢٠ صفحة، ملف حالات القبول
test/                الاختبارات، ومنها هارنس المشغل (test/harness/)
```

## المتطلبات

- Flutter (القناة المستقرة، Dart 3).
- JDK 17 أو أحدث.
- Android SDK مع build-tools 36 و NDK لو هتبني بنفسك.

## التشغيل

```
flutter pub get
flutter run
```

## البناء

```
flutter build apk --release --target-platform android-arm64
```

أو بطريقة البناء المستخدمة هنا (على مرحلتين، لو البناء المباشر فشل عندك زي ما حصل هنا):

```
flutter assemble -o build/app/intermediates/flutter/release \
  -dTargetPlatform=android-arm64 -dBuildMode=release \
  -dTargetFile=lib/main.dart android_aot_bundle_release_android-arm64

cd android && ./gradlew assembleRelease \
  -x compileFlutterBuildRelease -x lintVitalAnalyzeRelease \
  -x lintVitalReportRelease -x lintVitalRelease
```

الناتج في `build/app/outputs/apk/release/app-release.apk`.

## ملاحظات مهمة على البناء

1. **التوقيع:** المشروع بيستخدم مفتاح الـdebug (`signingConfigs.getByName("debug")` في `android/app/build.gradle.kts`). مفيش keystore خاص بالـrelease في المشروع. مفتاح الـdebug بيختلف من جهاز لجهاز، فلو بنيت النسخة على جهاز تاني، لازم تتوقّع إنها **مش هتتثبت فوق** النسخة اللي على تليفونه (توقيع مختلف) — لازم تتشال الأول.
2. **`android/local.properties`** مش موجود في الأرشيف عن قصد: Flutter بيولّده تلقائيًا وبيكون فيه مسارات الـSDK بتاعة الجهاز اللي بيبني.
3. **رقم النسخة:** `version` في `pubspec.yaml` هو المصدر، وفي البناء على مرحلتين بيتقرأ من `android/local.properties` (`flutter.versionName` / `flutter.versionCode`).

## الاختبارات

```
flutter test                       # الحزمة كلها
flutter test test/harness/         # هارنس المشغل
```

الهارنس بيشغّل التطبيق الحقيقي (نفس الويدجتس، الراوتر، `PlayerController`، قاعدة البيانات، الإعدادات) وبيستبدل الناحية التانية من قناة Pigeon بمحرّك بديل، لأن مفيش جهاز أندرويد في بيئة التطوير. يعني نتايجه بتثبت منطق التطبيق، **مش** سلوك الجهاز الحقيقي (الصورة، الصوت، شاشة القفل، السماعة، صلاحيات الملفات).

## حالة معروفة في هذه النسخة

- **F-01:** المشغل المقفول لسه بيستجيب للمس (القفل بيخفي الكنترول بس).
- **F-03:** السحب الأفقي على الصورة مش بيقدّم/يرجّع.
- **F-02 (اتصلح في 1.4.3):** «التالي» و«السابق» بقوا بيتحركوا صح والقائمة مش بتتكرر.

تفاصيل الثلاثة موجودة في تقرير الاختبار المرفق مع النسخة.

## الترخيص والخصوصية

- `PRIVACY.md` — سياسة الخصوصية.
- `CHANGELOG.md` — تاريخ التغييرات.
- `README-DEVELOPER.md` — ملاحظات المطوّر والبنية بالتفصيل.
