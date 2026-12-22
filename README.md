# تطبيق أرثوذكسيا (Orthodoxia — Coptic Orthodox Companion)

تطبيق قبطي أرثوذكسي شامل ومبتكر يعمل بدون إنترنت (Offline-First) مع مزامنة سحابية عبر Firebase، يجمع بين أصالة الطقس القبطي (الخولاجي المقدس، القطمارس، السنكسار، الأجبية، التسبحة والبصخة) وأحدث تقنيات الحماية والتشفير والذكاء الاصطناعي الآبائي.

---

## الميزات الرئيسية (Core & Distinctive Features)

### ١. القداسات الإلهية الكاملة (الخولاجي المقدس — على طراز Orsozoxi)
- القداسات الثلاثة كاملة: **الباسيلي، الغريغوري، الكيرلسي** بتدفق طقسي متصل وخاشع من «تقدمة الحمل» حتى «البركة الختامية».
- **تقسيم الأدوار بألوان كنسية مميزة:** 🔴 الكاهن • 🔵 الشماس • ⚪ الشعب • 🕊️ الإرشادات الطقسية (Rubrics).
- **عرض ثلاثي اللغات:** عربي + قبطي معرب + قبطي أصيل بخط **Noto Sans Coptic** المدمج.
- **فهرس القداس السريع (Liturgical Index)** للقفز الفوري لأي محطة + **وضع الكنيسة الذكي** (خفض سطوع الشاشة فعلياً + إبقاء الشاشة مضاءة `Wakelock`).

### ٢. السنكسار القبطي الجامع (٣٦٦ يوماً — عربي أصيل ١٠٠٪)
- **867 تذكاراً وسيرة قديس وشهيد وعيد كنسي** تغطي الـ 13 شهراً قبطياً (توت إلى النسيء) مع التحديث اليومي التلقائي وتصنيفات (الشهداء، الآباء البطاركة والرسل، الرهبان والنساك، الأعياد والعذراء والملائكة) والبحث الفوري.
- مدمج في موضعه الطقسي الدقيق داخل قداس الكلمة بعد «الإبركسيس».

### ٣. شفيعي الشخصي وأقواله اليومية (My Personal Patron Saint)
- يختار المستخدم قديسه وشفيعه الشخصي من بين 12 قديساً (العذراء مريم، البابا كيرلس السادس، مارجرجس، مارمينا، الأنبا أنطونيوس، الأنبا موسى القوي، الشهيدة دميانة، أبو سيفين، الأنبا بيشوي، البابا شنودة الثالث، الأنبا بولا، القديس أبانوب).
- رسالة وقول وتعليم وصلوة جديدة يومياً من شفيعك المختار على الشاشة الرئيسية!

### ٤. إشعارات آية اليوم + تذكير صلاة العائلة (اختياري تماماً)
- إشعار يومي بآية من الكتاب المقدس (مثل تطبيق أرثوذكسي) مع إمكانية اختيار الوقت.
- تذكير لطيف واختياري تماماً لصلاة العائلة (لا يُفرض أبداً على المستخدم ويمكن تفعيله أو إغلاقه وتحديد وقته بسهولة).

### ٥. الألحان القبطية أونلاين (يوتيوب موثق + صوت MP3 + مُعلّم الشمامسة)
- **408 لحن قبطي** بروابط يوتيوب حقيقية وموثقة (`200 OK`) للمعلم إبراهيم عياد وخورس الكلية الإكليريكية والمعلم جاد لويس.
- أزرار تدريب الشمامسة: **تغيير السرعة (`0.75x / 1.0x / 1.25x`)** + **وضع التكرار للحفظ** + **التبديل الفوري لصوت الخلفية MP3**.

### ٦. التسبحة (الإبصلمودية) + البصخة المقدسة + حاسبة الأعياد المتحركة + أقرب كنيسة (GPS)
- نصوص الهوسات الأربعة والمجمع وألحان أسبوع الآلام (ثوك تي تي جوم، بيك إثرونوس، أمانة اللص، غولغوثا).
- حاسبة أوتوماتيكية تحسب عيد القيامة المجيد والصوم الكبير وصوم يونان والشعانين والخماسين لأي سنة.
- **أقرب كنيسة قبطية (GPS):** فتح فوري لأقرب كنيسة قبطية على Google Maps مجاناً بالكامل + دليل أبرز الكاتدرائيات والأديرة.

### ٧. الأمان والخصوصية (Firebase + AES-256 + قفل البصمة)
- **مذكرات الاعتراف وفحص الضمير والجهاد الروحي:** مشفرة محلياً بتشفير بنكي **AES-256-CBC** بمفتاح مخزن داخل **Android Keystore / iOS Keychain** ومقفلة ببصمة الإصبع/الوجه (`local_auth`) — **صفر رفع للسحابة (Zero-Cloud)** مع زر التدمير الذاتي بعد الاعتراف.
- **Firebase Auth & Cloud Firestore:** تسجيل دخول حقيقي بالبريد الإلكتروني وGoogle ورقم الهاتف (OTP)، ومزامنة حائط الصلوات المجتمعي في الوقت الفعلي.

---

## تفعيل Firebase السحابي (خطوة واحدة فقط)
التطبيق مهيأ بالكامل لـ Firebase (Auth + Firestore) ويعمل بسلاسة تلقائياً في الوضع المحلي حتى تضيف ملف مشروعك:
1. أنشئ مشروعاً مجانياً على [Firebase Console](https://console.firebase.google.com) وأضف تطبيق Android بمعرّف الحزمة: `com.orthodox.app.orthodox_app`.
2. فعّل **Authentication** (Email/Password + Google + Phone) و**Cloud Firestore**.
3. حمّل ملف `google-services.json` وضعه داخل المجلد `android/app/google-services.json` — وسيتم ربطه تلقائياً في أول بناء (`flutter build apk --release`)!

---

## تشغيل الاختبارات والبناء

```bash
flutter pub get
flutter test
flutter build apk --release
```
## English overview: Orthodoxia (Orthoxia) — Coptic Orthodox Companion

> **English overview.** An English summary of the Arabic documentation above.

Orthodoxia is an offline-first Coptic Orthodox companion app built with Flutter. It brings the Divine Liturgies (Kholagy), the Synaxarium, the Agpeya, hymns, and church community features — including online competitions — together in one Arabic-first app, with optional cloud sync through Firebase.

## Features

- **Divine Liturgies (Kholagy):** the Basilian, Gregorian, and Cyrillian liturgies in a continuous flow, with role-based coloring (priest, deacon, congregation, rubrics) and Arabic, transliterated Coptic, and Coptic text.
- **Synaxarium:** daily commemorations of saints, martyrs, and feasts across the Coptic year, placed in their liturgical position.
- **Personal patron saint:** choose a patron saint and receive a daily saying and prayer on the home screen.
- **Daily verse and family prayer reminders:** optional, user-controlled notifications.
- **Coptic hymns:** online hymns with playback controls for deacon training, including speed control and repeat.
- **Tasbeha (Psalmodia), Holy Pascha, and a movable-feasts calculator** (Easter, Great Lent, Jonah's Fast, Palm Sunday, Pentecost), plus finding the nearest Coptic church.
- **Church community and online competitions** for parish groups.
- **Privacy-minded local storage:** sensitive personal notes are encrypted locally, and Firebase Auth / Cloud Firestore provide optional account sync.

## Tech stack

- Flutter / Dart (Android, iOS, web, Windows, Linux, and macOS project folders are included)
- Firebase Auth, Cloud Firestore, Storage, and Messaging
- Provider for state management; local storage for offline-first use

## Getting started

Prerequisites: the Flutter SDK. The app runs locally without Firebase; to enable cloud sync, create your own Firebase project and add your own configuration files (for example `android/app/google-services.json`). Configuration files and secrets are gitignored — never commit them.

```bash
git clone https://github.com/philo626/orthoxia.git
cd orthoxia
flutter pub get
flutter run
```

Run the tests and build a release APK with:

```bash
flutter test
flutter build apk --release
```

## Project structure

- `lib/` — app code (`core/`, `models/`, `providers/`, `views/`)
- `assets/` — bundled texts, fonts, and media
- `functions/`, `cloudflare-worker/`, `vercel-api/`, `otp_server/` — backend helpers
- `docs/` and `scripts/` — documentation and utility scripts
- `test/` — Flutter tests

## License

MIT — see [LICENSE](LICENSE).

---

