const crypto = require('crypto');
const {
  OTP_COLLECTION,
  OTP_TTL_MS,
  RESEND_COOLDOWN_MS,
  GLOBAL_DAILY_EMAIL_CAP,
  getFirebaseAdmin,
  setCorsHeaders,
  parseJsonBody,
  normalizeEmail,
  sha256Hex,
  isValidEmail,
  todayUtcKey,
  buildArabicOtpEmailHtml,
  buildArabicOtpPlainText,
  createSmtpTransporter,
} = require('../lib/otp_core');

module.exports = async (req, res) => {
  setCorsHeaders(res);
  if (req.method === 'OPTIONS') {
    return res.status(204).end();
  }
  if (req.method !== 'POST') {
    return res.status(405).json({ success: false, message: 'Method not allowed' });
  }

  try {
    const admin = getFirebaseAdmin();
    const db = admin.firestore();
    const body = parseJsonBody(req);
    const email = normalizeEmail(body.email);

    if (!isValidEmail(email)) {
      return res.status(400).json({
        success: false,
        errorCode: 'invalid-email',
        message: 'من فضلك اكتب الإيميل بتاعك بشكل صحيح الأول.',
      });
    }

    // 1. Per-email 60-second resend cooldown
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

    // 2. Global daily cap to protect Gmail's 500/day free SMTP quota
    const dailyRef = db.collection(OTP_COLLECTION).doc(todayUtcKey());
    const dailySnap = await dailyRef.get();
    const todayCount = Number(dailySnap.data()?.count || 0);
    if (todayCount >= GLOBAL_DAILY_EMAIL_CAP) {
      return res.status(429).json({
        success: false,
        errorCode: 'daily-limit-reached',
        message: 'تم الوصول للحد اليومي لإرسال الأكواد — تقدر تستخدم زر «إرسال رابط فوري» تحت أو حاول تاني بعد شوية.',
      });
    }

    // 3. Look up Firebase Auth account (generic success if not found to prevent account enumeration)
    let userRecord = null;
    try {
      userRecord = await admin.auth().getUserByEmail(email);
    } catch (err) {
      if (err.code === 'auth/user-not-found') {
        return res.status(200).json({
          success: true,
          message: 'لو الإيميل ده متسجّل عندنا هيوصلك كود من ٦ أرقام خلال لحظات. راجع البريد الوارد أو Spam.',
        });
      }
      throw err;
    }

    // 4. Generate cryptographically random 6-digit OTP and store salted SHA-256 hash only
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

    // 5. Send luxury Arabic HTML email from Orthodoxia's dedicated custom email
    const { smtpUser, transporter } = createSmtpTransporter();
    const displayName = userRecord.displayName || '';
    await transporter.sendMail({
      from: `"أرثوذكسيا | Orthodoxia" <${smtpUser}>`,
      replyTo: smtpUser,
      to: email,
      subject: `كود استعادة كلمة المرور في أرثوذكسيا: ${otpCode}`,
      text: buildArabicOtpPlainText(otpCode, displayName),
      html: buildArabicOtpEmailHtml(otpCode, displayName, smtpUser),
    });

    // Increment daily counter cleanly
    await dailyRef.set(
      {
        count: admin.firestore.FieldValue.increment(1),
        updatedAtMs: nowMs,
      },
      { merge: true }
    );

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
};
