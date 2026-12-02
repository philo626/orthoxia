const crypto = require('crypto');
const {
  OTP_COLLECTION,
  MAX_ATTEMPTS,
  getFirebaseAdmin,
  setCorsHeaders,
  parseJsonBody,
  normalizeEmail,
  sha256Hex,
  isValidEmail,
  validateStrongPassword,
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
    const otpCode = String(body.otpCode || '').trim();
    const newPassword = String(body.newPassword || '');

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
        message:
          left > 0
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
};
