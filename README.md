# MAJOR LIVE — ALL IN ONE (iOS SwiftUI + ActivityKit)

تطبيق iOS متكامل يجمع:
1. **الساعة والتاريخ المباشر** (`TimelineView` بثوانٍ حقيقية + 12/24 + هجري وميلادي)
2. **مواقيت الصلاة** (Aladhan API + حساب فلكي محلي دون اتصال + عداد تنازلي)
3. **الطقس المباشر** (Open-Meteo API بدون مفتاح سري + ساعات وأيام قادمة + تخزين مؤقت)
4. **القمر والفضاء** (حساب فلكي للطور ونسبة الإضاءة والعمر والمسافة وشروق/غروب القمر)
5. **ساعة العالم** (إدارة المدن وفارق التوقيت والثواني المباشرة)
6. **عداد الأحداث** (إضافة/حذف وحفظ محلي + تواريخ هجرية وميلادية محسوبة تلقائياً)
7. **التقويم الهجري والميلادي**
8. **Live Activity + Dynamic Island** مع قسم **«عرض شاشة القفل»** داخل الإعدادات لاختيار الأداة!

## طريقة التشغيل وبناء ملف IPA

### الخيار 1: عبر Codemagic (بدون جهاز Mac)
1. ارفع محتويات مجلد `MAJOR_LIVE_iOS` إلى مستودع GitHub.
2. اربط المستودع مع **Codemagic**.
3. استخدم ملف `codemagic.yaml` المرفق مباشرة لبناء ملف `MAJOR_LIVE.ipa` (غير موقع) وثبّته عبر **AltStore / Sideloadly / TrollStore**.

### الخيار 2: عبر Xcode على Mac
1. ثبّت XcodeGen: `brew install xcodegen`
2. داخل مجلد المشروع نفّذ: `xcodegen generate`
3. افتح `MAJOR_LIVE.xcodeproj`
4. فعّل **Signing & Capabilities** (App Group: `group.com.majorlive.app`) لكل من `MajorLiveApp` و `MajorLiveWidget`.
5. اضغط Run على الآيفون.

## ملاحظات حول قيود iOS
- تستخدم **Live Activity** مؤقت النظام الرسمي (`Text(timerInterval:countsDown:)`) لتحديث العدادات التنازلية مباشرة على شاشة القفل بدون استهلاك البطارية أو انتهاك سياسة Apple للمهام بالخلفية.
