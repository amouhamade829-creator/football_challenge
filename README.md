# FOOTBALL CHALLENGE ⚽

## التشغيل
1. ثبّت Flutter وAndroid Studio (مع إضافة Flutter).
2. فك الضغط، ثم في الطرفية داخل المجلد:
   flutter create --platforms=android .
   flutter pub get
3. افتح المجلد في Android Studio، وصّل هاتفك (مع تفعيل تصحيح USB) واضغط Run.

## صنع APK
   flutter build apk --release
الملف: build/app/outputs/flutter-apk/app-release.apk

## بدون حاسوب قوي
ارفع محتويات المجلد (ومنها مجلد .github) إلى مستودع GitHub، ثم من Actions حمّل الملف apk.

## إضافة أسئلة
assets/questions.json: [القسم f/p/q/c، المستوى 0-3، السؤال، الإجابة الصحيحة، خطأ، خطأ، خطأ]
