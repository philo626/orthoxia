# دليل نشر تطبيق «أرثوذكسيا» على Google Play Console (جاهز للنسخ واللصق)

**معرّف التطبيق (Package Name):** `com.philo626.copticcompanion`  
**ملف الرفع (App Bundle):** `D:\PlayStore_أرثوذكسيا\أرثوذكسيا.aab`  
**إصدار Android المستهدف:** `targetSdk = 35` (`compileSdk = 36`, `R8 minifyEnabled = true`)

---

## ١. أهم خطوة تقنية بعد أول رفع للـ AAB (عشان تسجيل الدخول بجوجل ما يفشلش!)

أول ما ترفع `أرثوذكسيا.aab` على Google Play Console:
1. ادخل في Play Console إلى: **Setup → App signing** (أو **Test and release → Setup → App integrity → App signing**).
2. انسخ بصمة **SHA-1 certificate fingerprint** و**SHA-256** تحت **App signing key certificate** (مش Upload key!).
3. افتح **Firebase Console** (`coptic-companion-e08f0`) ← **Project Settings → Your apps → Android (`com.philo626.copticcompanion`)** ← اضغط **Add fingerprint** والصق الـ **SHA-1** والـ **SHA-256** بتوع Google Play App Signing واحفظ!
4. *(الخطوة دي بتشتغل فوراً من السيرفر بدون حتى ما تحتاج تبني AAB جديد!)*

---

## ٢. تفعيل رابط سياسة الخصوصية الرسمي (مجاناً عبر GitHub Pages)

1. افتح ريبو المشروع على GitHub: `https://github.com/philo626/orthoxia/settings/pages`
2. تحت **Build and deployment → Source** اختر **Deploy from a branch**.
3. اختر Branch: **`main`** والمجلد: **`/docs`** واضغط **Save**.
4. خلال دقيقتين هيبقى الرابط الرسمي شغال وتلصقه في Play Console تحت **App content → Privacy policy**:
   - `https://philo626.github.io/orthoxia/privacy-policy.html`

---

## ٣. نصوص صفحة المتجر (ASO جاهزة للنسخ واللصق)

### أ) باللغة العربية (`ar`)
- **اسم التطبيق (30 حرف):**  
  `أرثوذكسيا — القداس والأجبية`
- **الوصف المختصر (80 حرف):**  
  `القداسات الإلهية، الأجبية، الكتاب المقدس بالتفسير، ٣٨٥ مديح، والكنيسة عبر الزمن`
- **الوصف الكامل:**
```text
«أرثوذكسيا» هو رفيقك القبطي الأرثوذكسي اليومي الكامل — مصمّم ليخدم كل فرد في الأسرة القبطية بهدوء وخصوصية تامة، ويعمل أغلبه بالكامل بدون إنترنت.

✦ الجديد والحصري في أرثوذكسيا:
• خيارات عرض شاملة داخل القداسات الإلهية (الباسيلي والغريغوري والكيرلسي) — كل مستخدم يختار طريقته المفضلة بحرية:
  - عربي + قبطي + معرّب
  - خط كبير واضح ومريح لكبار السن
  - ترجمة English كاملة لجميع القداسات الثلاثة (٧٨٢ فقرة)
  - زر «طقس» لإظهار أو إخفاء الإرشادات الطقسية وصلوات الكاهن السرية، مع قراءات القداس اليومي وقراءات الآحاد كاملة
• الكنيسة عبر الزمن (٣٦٠° وأرشيف تاريخي حقيقي): اسحب الشريط الزمني بيدك وشاهد الكنيسة المعلقة ومارجرجس ودير الأنبا أنطونيوس وأبي سرجة بين أرشيف ١٩٠٥–١٩٣١ واليوم، وتجول داخلها بنقاط تفاعلية وحكاية صوتية.
• «محتاجين / عندنا» (شبكة موارد بين الكنائس): لتبادل البروجيكتور ومعدات الصوت وكتب مدارس الأحد وخدام لغة الإشارة بين الخدمات والكنائس — باسم الخدمة فقط مع حماية تلقائية تمنع نشر أي أرقام شخصية.

✦ مكتبة الصلاة والكتاب المقدس الكاملة (بدون إنترنت):
• الخولاجي المقدس كاملاً (الباسيلي، الغريغوري، الكيرلسي) مع ٣٩ قسمة سنوية وموسمية ووضع الكنيسة الليلي المريح للعين.
• الأجبية المقدسة (الصلوات السبع + صلاة الستار) مع منبهات صلاة يومية ووضع الليل.
• الكتاب المقدس الكامل (٧٣ سفراً بما فيها الأسفار القانونية الثانية) بالتفسير الفوري والبحث الذكي بدون تشكيل وخطط القراءة والتظليل والملاحظات.
• القطمارس والسنكسار اليومي المتجدد تلقائياً + ميزة «اتولدت إمتى؟» لمعرفة تاريخ ميلادك القبطي وقديسين يوم ميلادك.
• ٣٨٥ مديحاً وتمجيداً قبطياً أصيلاً لـ ٢١٤ قديساً وشهيداً بفلترة الحروف بنظام أورذوكسي والمفضلة والتمرير التلقائي ووضع القراءة المركزة.
• التسبحة والبصخة المقدسة (٩ أيام كاملة)، اتعلّم المرد معايا (٣٠٥ مرد ولحن)، مكتبة العظات الصوتية، أكاديمية القبطي، صلاة يسوع والمطانيات.
• نوتة الاعتراف وفحص الضمير مشفّرة ومحفوظة ١٠٠٪ على جهازك فقط، مع مواعيد أب اعترافك بخصوصية تامة بكود خاص.
```

### ب) باللغة الإنجليزية (`en-US`)
- **App Name:**  
  `Orthodoxia — Coptic Companion`
- **Short Description:**  
  `Coptic Liturgies (Ar/En/Coptic), Agpeya, 73-Book Bible, 385 Madayeh & 360° Heritage`
- **Full Description:**
```text
Orthodoxia is a complete, calm, privacy-first Coptic Orthodox daily companion built for every member of the family—with core prayers, Bible, liturgies, and praises working fully offline.

✦ Exclusive Flagship Features:
• Accessible Divine Liturgies (Basil, Gregory & Cyril): Every user chooses their preferred reading mode directly inside the Kholagy—Arabic/Coptic/Arabized, Large Senior Print, complete English (all 782 verses), and toggleable liturgical rubrics («طقس») with full daily & Sunday Katameros readings.
• Church Through Time: Drag a live timeline slider to compare authentic 1905–1931 archival photographs of Egypt's historic Coptic churches (Hanging Church, St. George, St. Anthony Monastery, Abu Serga) with today, plus 360° interactive hotspots.
• Inter-Church Resource Sharing: Ministries share projectors, sound gear, Sunday school books, and sign-language servants safely under service names only—zero personal phone numbers permitted.

✦ Complete Offline Spiritual Library:
• Full Kholagy (Basil, Gregory & Cyril), 39 Seasonal Fractions, Agpeya Hours, Pascha Week, Midnight Psalmody, Daily Katameros & Synaxarium.
• 73-Book Holy Bible with instant patristic commentary, diacritic-free search, reading plans, highlights & notes.
• 385 authentic Coptic Praises & Tamagid for 214 saints with alphabetical filtering, favorites, focus mode & auto-scroll.
• Local-only encrypted Confession Notes (never uploaded to any server), Coptic Academy, Sermons & Hymns audio player, and Coptic Birthday Saints finder.
```

---

## ٤. إجابات نماذج المراجعة في Play Console (App Content)

1. **Data Safety (أمان البيانات):**
   - **Does your app collect or share any required user data types?** → **Yes** (Optional account only via Firebase Auth).
   - **Personal info (Name, Email address, User IDs):** Collected optionally for App functionality & Account management only. **NOT shared** with third parties. Encrypted in transit (HTTPS/TLS). Users can delete their account & data anytime inside the app.
   - **Confession Notes / Personal Spiritual Logs:** Stored **100% locally encrypted on-device** (not collected on servers).
   - **Ads:** **No**, my app does not contain ads.

2. **Foreground Service Permissions (`FOREGROUND_SERVICE_MEDIA_PLAYBACK`):**
   - **Use case:** Media playback — plays Coptic Orthodox hymns and sermons continuously while the screen is locked, with standard Android lock-screen media controls (`HymnMediaService`).

3. **User-Generated Content (UGC) Compliance:**
   - Every user-generated post in «حائط الصلوات» and «محتاجين / عندنا» includes an instant **Report / Hide (إبلاغ أو إخفاء)** button, automated phone-number blocking, and Firebase Firestore security rules enforcing authentication and strict input validation.

4. **App Access (حساب تجريبي لمراجع جوجل):**
   - أنشئ حساب إيميل وباسورد تجريبي داخل التطبيق (مثال: `reviewer@orthodoxia.app`) واكتبه في خانة **App access → Instructions** مع ملاحظة: *"Core offline features work without sign-in; use this test account to inspect Prayer Wall and Inter-Church Resources."*

5. **تفعيل إشعار التحديث الذكي مستقبلاً (اختياري):**
   - لما تنزّل إصدار جديد على Play Store (مثلاً `versionCode = 13`)، أضف مستند واحد في Firestore:
     - المسار: `app_config/android`
     - الحقول:
       - `latestVersionCode`: `13` (number)
       - `latestVersionName`: `"1.3.0"` (string)
       - `whatsNewAr`: `"وصف قصير للتحديث الجديد"` (string)
       - `storeUrl`: `"https://play.google.com/store/apps/details?id=com.philo626.copticcompanion"` (string)
   - هيظهر تلقائياً لكل المستخدمين بانر «إصدار جديد من أرثوذكسيا» على الشاشة الرئيسية!
