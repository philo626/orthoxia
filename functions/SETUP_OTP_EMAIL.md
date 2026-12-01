# تفعيل إرسال كود استعادة كلمة المرور (٦ أرقام) من إيميلك المخصص

تم تجهيز كود السيرفر بالكامل في `functions/index.js` وهو محمي بالكامل:
- الكود بيتخزن كـ `SHA-256 Hash` فقط في Firestore (ممنوع قراءته من أي مستخدم).
- صلاحية الكود ١٠ دقائق، وبحد أقصى ٥ محاولات، مع منع الإرسال المتكرر قبل ٦٠ ثانية.
- باسورد الإيميل بيتحفظ في **Google Secret Manager** ومش بيتكتب أبداً في الكود.

## خطوات التشغيل في دقيقتين:
1. لو الإيميل المخصص بتاعك **Gmail**:
   - فعّل `2-Step Verification` في حساب Gmail بتاع التطبيق.
   - ادخل على `Google Account → Security → App passwords` وطلع **App Password** من ١٦ حرف (ده اللي بنحطه في `SMTP_PASS` مش باسورد الإيميل العادي).
2. شغّل الأوامر دي في الـ Terminal جوا مجلد المشروع:
   ```bash
   cd functions
   npm install
   cd ..
   firebase functions:secrets:set SMTP_USER
   # اكتب الإيميل المخصص بتاعك واضغط Enter
   firebase functions:secrets:set SMTP_PASS
   # اكتب الـ App Password (16 حرف) واضغط Enter
   firebase deploy --only functions,firestore:rules
   ```
3. بمجرد ما يخلص `deploy`، أي مستخدم يضغط «نسيت كلمة المرور؟» هيوصله كود من **٦ أرقام** من إيميلك المخصص ويغيّر الباسورد فوراً من جوا التطبيق!
