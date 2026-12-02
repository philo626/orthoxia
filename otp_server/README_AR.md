# تشغيل سيرفر كود استعادة كلمة المرور (OTP) مجاناً ١٠٠٪ بدون فيزا على Vercel

هذا المجلد (`otp_server`) يبعت كود تحقق احترافي من **٦ أرقام** بتصميم عربي ذهبي أنيق من إيميل تطبيق «أرثوذكسيا» المخصص — **مجاناً تماماً وبدون إدخال أي فيزا أبداً** (حتى ١٠٠,٠٠٠ طلب شهرياً).

---

## الخطوة ١ — تجهيز الـ App Password من إيميل التطبيق (Gmail)
1. افتح حساب Gmail المخصص للتطبيق وادخل على: `https://myaccount.google.com/security`
2. فعّل **التحقق بخطوتين (2-Step Verification)**.
3. افتح الرابط: `https://myaccount.google.com/apppasswords`
4. اكتب اسم التطبيق: `Orthodoxia OTP` واضغط **Create**.
5. انسخ الكود المكوّن من **١٦ حرف** (ده اللي هنحطه في `SMTP_PASS`).

## الخطوة ٢ — تحميل مفتاح الخدمة من Firebase (مجاناً على Spark)
1. افتح Firebase Console لمشروع `coptic-companion-e08f0`:
   `Project Settings (الترس) → Service accounts → Firebase Admin SDK`
2. اضغط **Generate new private key** واحفظ ملف الـ JSON على جهازك (ممنوع رفعه على GitHub!).

## الخطوة ٣ — الرفع على Vercel مجاناً (بدون فيزا — في دقيقتين!)
1. افتح `https://vercel.com` وسجّل دخول بحساب **GitHub** بتاعك (الخطة **Hobby — Free** لا تطلب فيزا أبداً).
2. اضغط **Add New → Project** واختر ريبو **`philo626/orthoxia`**.
3. اضغط **Edit** بجانب **Root Directory** واختر المجلد: **`otp_server`**.
4. افتح قسم **Environment Variables** وأضف الـ ٣ متغيرات دول:
   - `SMTP_USER` = الإيميل المخصص بتاع التطبيق (مثلاً `orthodoxia.app@gmail.com`)
   - `SMTP_PASS` = كود الـ ١٦ حرف (App Password) من الخطوة ١
   - `FIREBASE_SERVICE_ACCOUNT_JSON` = افتح ملف الـ JSON من الخطوة ٢ بـ Notepad وانسخ محتواه بالكامل والصقه هنا
5. اضغط **Deploy**!
6. بعد ٣٠ ثانية هيديك رابط شغّال زي: `https://orthodoxia-otp.vercel.app`
   - افتح `https://<رابطك>/health` في المتصفح — لو طلع `"ready": true` يبقى كله شغال ١٠٠٪!

## الخطوة ٤ — تفعيل الرابط للتطبيق فوراً (بدون حتى تحديث للمستخدمين!)
في **Firebase Console → Firestore Database**، أنشئ/عدّل المستند:
- Collection: `app_config`
- Document ID: `otp_service`
- Field: `baseUrl` (String) = `https://<رابطك>.vercel.app` (بدون `/` في الآخر)

وبمجرد ما تبعتلي الرابط كمان، هحطه كرابط افتراضي جوا الكود عشان يشتغل أسرع بـ 0ms!
