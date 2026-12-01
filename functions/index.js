const crypto = require('crypto');
const admin = require('firebase-admin');
const nodemailer = require('nodemailer');
const { onRequest } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');

admin.initializeApp();
const db = admin.firestore();

// Stored securely in Google Secret Manager — NEVER committed in source code!
// Set via:
//   firebase functions:secrets:set SMTP_USER
//   firebase functions:secrets:set SMTP_PASS
const SMTP_USER = defineSecret('SMTP_USER');
const SMTP_PASS = defineSecret('SMTP_PASS');

const OTP_COLLECTION = 'password_reset_otps';
const OTP_TTL_MS = 10 * 60 * 1000; // 10 minutes
const RESEND_COOLDOWN_MS = 60 * 1000; // 60 seconds
const MAX_ATTEMPTS = 5;

function normalizeEmail(raw) {
  return String(raw || '').trim().toLowerCase();
}

function sha256Hex(value) {
  return crypto.createHash('sha256').update(value).digest('hex');
}

function isValidEmail(email) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

function validateStrongPassword(password) {
  if (typeof password !== 'string' || password.length < 8) {
    return 'كلمة المرور لازم تكون ٨ حروف على الأقل وتحتوي على حروف وأرقام.';
  }
  if (!/[A-Za-z\u0600-\u06FF]/.test(password) || !/[0-9]/.test(password)) {
    return 'كلمة المرور لازم تحتوي على حروف وأرقام معاً عشان تحمي حسابك.';
  }
  return null;
}

function buildArabicOtpEmailHtml(code) {
  return `
<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head><meta charset="utf-8" /></head>
<body style="margin:0;padding:24px;background:#14100C;font-family:Tahoma,Arial,sans-serif;color:#F7EFE1;">
  <div style="max-width:520px;margin:0 auto;background:#1E1711;border:1px solid #8A6B2F;border-radius:18px;padding:28px;text-align:center;">
    <div style="font-size:28px;font-weight:bold;color:#E9C46A;margin-bottom:6px;">☦ أرثوذكسيا ☦</div>
    <div style="font-size:13px;color:#CBBBA0;margin-bottom:20px;">استعادة كلمة المرور لحسابك</div>
    <p style="font-size:15px;line-height:1.8;color:#F5ECE0;margin:0 0 18px;">
      سلام ونعمة،<br/>
      تلقّينا طلباً لإعادة تعيين كلمة المرور لحسابك في تطبيق <strong>أرثوذكسيا</strong>.<br/>
      أدخل الكود التالي داخل التطبيق:
    </p>
    <div style="display:inline-block;background:#120E0A;border:2px solid #D4AF37;border-radius:14px;padding:14px 32px;font-size:32px;font-weight:bold;letter-spacing:10px;color:#F4D47C;direction:ltr;">
      ${code}
    </div>
    <p style="font-size:12.5px;color:#B8A88E;margin:18px 0 0;line-height:1.7;">
      هذا الكود صالح لمدة <strong>١٠ دقائق</strong> فقط ولا يُستخدم إلا مرة واحدة.<br/>
      إذا لم تطلب تغيير كلمة المرور، يمكنك تجاهل هذه الرسالة بأمان تام.
    </p>
  </div>
</body>
</html>`;
}

/**
 * 1) POST /requestPasswordResetOtp
 * Body: { "email": "user@example.com" }
 * Generates a cryptographically random 6-digit OTP, stores its salted SHA-256 hash in Firestore,
 * and emails it directly from the app's dedicated custom email account.
 */
exports.requestPasswordResetOtp = onRequest(
  {
    region: 'us-central1',
    secrets: [SMTP_USER, SMTP_PASS],
    cors: true,
    maxInstances: 10,
  },
  async (req, res) => {
    if (req.method !== 'POST') {
      return res.status(405).json({ success: false, message: 'Method not allowed' });
    }
    try {
      const email = normalizeEmail(req.body?.email);
      if (!isValidEmail(email)) {
        return res.status(400).json({
          success: false,
          errorCode: 'invalid-email',
          message: 'من فضلك اكتب الإيميل بتاعك بشكل صحيح الأول.',
        });
      }

      const emailDocId = sha256Hex(email);
      const docRef = db.collection(OTP_COLLECTION).doc(emailDocId);
      const existingSnap = await docRef.get();
      if (existingSnap.exists) {
        const lastSent = existingSnap.data()?.sentAtMs || 0;
        if (Date.now() - lastSent < RESEND_COOLDOWN_MS) {
          return res.status(429).json({
            success: false,
            errorCode: 'too-many-requests',
            message: 'لسه باعتينلك كود من لحظات — استنى دقيقة واحدة قبل ما تطلب كود جديد.',
          });
        }
      }

      // Check whether a Firebase Auth account exists for this email.
      // To prevent account enumeration, return generic success if not found.
      let userRecord = null;
      try {
        userRecord = await admin.auth().getUserByEmail(email);
      } catch (err) {
        if (err.code === 'auth/user-not-found') {
          return res.status(200).json({
            success: true,
            message: 'لو الإيميل ده متسجّل عندنا هيوصلك كود من ٦ أرقام خلال لحظات. راجع الوارد أو Spam.',
          });
        }
        throw err;
      }

      const otpCode = String(crypto.randomInt(100000, 1000000));
      const salt = crypto.randomBytes(16).toString('hex');
      const otpHash = sha256Hex(`${salt}:${otpCode}`);
      const nowMs = Date.now();

      await docRef.set({
        uid: userRecord.uid,
        emailHash: emailDocId,
        salt,
        otpHash,
        attempts: 0,
        sentAtMs: nowMs,
        expiresAtMs: nowMs + OTP_TTL_MS,
      });

      const smtpUser = SMTP_USER.value().trim();
      const smtpPass = SMTP_PASS.value().trim();
      const transporter = nodemailer.createTransport({
        host: process.env.SMTP_HOST || 'smtp.gmail.com',
        port: Number(process.env.SMTP_PORT || 465),
        secure: true,
        auth: {
          user: smtpUser,
          pass: smtpPass,
        },
      });

      await transporter.sendMail({
        from: `"أرثوذكسيا | Orthodoxia" <${smtpUser}>`,
        to: email,
        subject: `كود استعادة كلمة المرور في أرثوذكسيا: ${otpCode}`,
        text: `سلام ونعمة،\nكود استعادة كلمة المرور لحسابك في تطبيق أرثوذكسيا هو: ${otpCode}\nالكود صالح لمدة 10 دقائق فقط.`,
        html: buildArabicOtpEmailHtml(otpCode),
      });

      return res.status(200).json({
        success: true,
        message: 'بعتنالك كود التحقق (٦ أرقام) على الإيميل ✓ راجع البريد الوارد أو Spam.',
      });
    } catch (err) {
      console.error('requestPasswordResetOtp error:', err);
      return res.status(500).json({
        success: false,
        errorCode: 'server-error',
        message: 'تعذّر إرسال كود التحقق حالياً. حاول مرة أخرى بعد لحظات.',
      });
    }
  }
);

/**
 * 2) POST /confirmPasswordResetOtp
 * Body: { "email": "user@example.com", "otpCode": "123456", "newPassword": "..." }
 * Verifies the 6-digit OTP hash, expiry, and attempt count, updates Firebase Auth password,
 * and deletes the used OTP record immediately.
 */
exports.confirmPasswordResetOtp = onRequest(
  {
    region: 'us-central1',
    cors: true,
    maxInstances: 10,
  },
  async (req, res) => {
    if (req.method !== 'POST') {
      return res.status(405).json({ success: false, message: 'Method not allowed' });
    }
    try {
      const email = normalizeEmail(req.body?.email);
      const otpCode = String(req.body?.otpCode || '').trim();
      const newPassword = String(req.body?.newPassword || '');

      if (!isValidEmail(email)) {
        return res.status(400).json({
          success: false,
          errorCode: 'invalid-email',
          message: 'من فضلك اكتب الإيميل بشكل صحيح.',
        });
      }
      if (!/^\d{6}$/.test(otpCode)) {
        return res.status(400).json({
          success: false,
          errorCode: 'invalid-otp',
          message: 'الكود لازم يكون ٦ أرقام بالظبط.',
        });
      }
      const pwdErr = validateStrongPassword(newPassword);
      if (pwdErr) {
        return res.status(400).json({
          success: false,
          errorCode: 'weak-password',
          message: pwdErr,
        });
      }

      const emailDocId = sha256Hex(email);
      const docRef = db.collection(OTP_COLLECTION).doc(emailDocId);
      const snap = await docRef.get();
      if (!snap.exists) {
        return res.status(400).json({
          success: false,
          errorCode: 'otp-not-found',
          message: 'الكود غير صحيح أو انتهت صلاحيته. اطلب كوداً جديداً.',
        });
      }

      const data = snap.data();
      if (Date.now() > (data.expiresAtMs || 0)) {
        await docRef.delete();
        return res.status(400).json({
          success: false,
          errorCode: 'otp-expired',
          message: 'انتهت صلاحية الكود (١٠ دقائق). اضغط «إعادة إرسال الكود» لطلب كود جديد.',
        });
      }

      if ((data.attempts || 0) >= MAX_ATTEMPTS) {
        await docRef.delete();
        return res.status(429).json({
          success: false,
          errorCode: 'too-many-attempts',
          message: 'تجاوزت عدد المحاولات المسموحة لهذا الكود. اطلب كوداً جديداً.',
        });
      }

      const expectedHash = sha256Hex(`${data.salt}:${otpCode}`);
      const isMatch = crypto.timingSafeEqual(
        Buffer.from(expectedHash, 'hex'),
        Buffer.from(data.otpHash, 'hex')
      );

      if (!isMatch) {
        await docRef.update({ attempts: admin.firestore.FieldValue.increment(1) });
        const left = MAX_ATTEMPTS - ((data.attempts || 0) + 1);
        return res.status(400).json({
          success: false,
          errorCode: 'wrong-otp',
          message: left > 0
              ? `الكود غير صحيح. متبقي لك ${left} محاولات.`
              : 'الكود غير صحيح. اطلب كوداً جديداً.',
        });
      }

      await admin.auth().updateUser(data.uid, { password: newPassword });
      await docRef.delete();

      return res.status(200).json({
        success: true,
        message: 'تم تغيير كلمة المرور بنجاح ✓ تقدر تسجّل دخولك الآن بكلمة المرور الجديدة.',
      });
    } catch (err) {
      console.error('confirmPasswordResetOtp error:', err);
      return res.status(500).json({
        success: false,
        errorCode: 'server-error',
        message: 'حصلت مشكلة أثناء تغيير كلمة المرور. حاول تاني بعد لحظات.',
      });
    }
  }
);
