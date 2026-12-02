const crypto = require('crypto');
const admin = require('firebase-admin');
const nodemailer = require('nodemailer');

const OTP_COLLECTION = 'password_reset_otps';
const OTP_TTL_MS = 10 * 60 * 1000; // 10 minutes
const RESEND_COOLDOWN_MS = 60 * 1000; // 60 seconds
const MAX_ATTEMPTS = 5;
const GLOBAL_DAILY_EMAIL_CAP = 350; // Safely under Gmail's 500/day free SMTP limit

let _adminInitError = null;

function parseServiceAccountFromEnv() {
  const raw = String(process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '').trim();
  if (!raw) {
    throw new Error('Missing FIREBASE_SERVICE_ACCOUNT_JSON environment variable.');
  }
  // Support either raw JSON or Base64-encoded JSON (prevents copy-paste newline issues)
  let jsonText = raw;
  if (!raw.startsWith('{')) {
    jsonText = Buffer.from(raw, 'base64').toString('utf8').trim();
  }
  const parsed = JSON.parse(jsonText);
  if (typeof parsed.private_key === 'string') {
    parsed.private_key = parsed.private_key.replace(/\\n/g, '\n');
  }
  return parsed;
}

function getFirebaseAdmin() {
  if (!admin.apps.length) {
    try {
      const serviceAccount = parseServiceAccountFromEnv();
      admin.initializeApp({
        credential: admin.credential.cert(serviceAccount),
      });
      _adminInitError = null;
    } catch (err) {
      _adminInitError = err;
      throw err;
    }
  }
  return admin;
}

function setCorsHeaders(res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
  res.setHeader('Cache-Control', 'no-store');
}

function parseJsonBody(req) {
  if (!req.body) return {};
  if (typeof req.body === 'object') return req.body;
  try {
    return JSON.parse(String(req.body));
  } catch (_) {
    return {};
  }
}

function normalizeEmail(raw) {
  return String(raw || '').trim().toLowerCase();
}

function sha256Hex(value) {
  return crypto.createHash('sha256').update(value).digest('hex');
}

function isValidEmail(email) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

function escapeHtml(raw) {
  return String(raw || '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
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

function todayUtcKey() {
  const now = new Date();
  const y = now.getUTCFullYear();
  const m = String(now.getUTCMonth() + 1).padStart(2, '0');
  const d = String(now.getUTCDate()).padStart(2, '0');
  return `_daily_${y}-${m}-${d}`;
}

function buildArabicOtpEmailHtml(code, displayName, supportEmail) {
  const cleanName = escapeHtml(String(displayName || '').trim());
  const greeting = cleanName ? `سلام ونعمة يا ${cleanName}،` : 'سلام ونعمة،';
  const cleanSupport = escapeHtml(String(supportEmail || '').trim());
  const spacedCode = String(code).split('').join(' ');

  return `<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>كود استعادة كلمة المرور — أرثوذكسيا</title>
</head>
<body style="margin:0;padding:0;background-color:#0F0C09;font-family:'Segoe UI',Tahoma,Arial,sans-serif;color:#F7EFE1;-webkit-font-smoothing:antialiased;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="background-color:#0F0C09;padding:28px 14px;">
    <tr>
      <td align="center">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="max-width:540px;background-color:#1B1510;border:1px solid #6E5423;border-radius:20px;overflow:hidden;">
          <!-- Gold Sanctuary Header -->
          <tr>
            <td align="center" style="background:linear-gradient(135deg,#2A1E12 0%,#1B1510 60%,#281B10 100%);padding:28px 24px 20px;border-bottom:1px solid #3D2E18;">
              <div style="display:inline-block;width:54px;height:54px;line-height:54px;border-radius:50%;background-color:#261C12;border:1.5px solid #D4AF37;font-size:26px;color:#E9C46A;margin-bottom:10px;">☦</div>
              <div style="font-size:26px;font-weight:700;color:#E9C46A;letter-spacing:0.5px;margin:0;">أرثوذكسيا</div>
              <div style="font-size:12.5px;color:#CBBBA0;margin-top:4px;">رفيقك القبطي الأرثوذكسي اليومي</div>
            </td>
          </tr>

          <!-- Main Content -->
          <tr>
            <td style="padding:28px 26px 22px;text-align:right;" dir="rtl">
              <p style="margin:0 0 12px;font-size:17px;font-weight:700;color:#F7EFE1;">${greeting}</p>
              <p style="margin:0 0 22px;font-size:14.5px;line-height:1.9;color:#DFD4C2;">
                تلقّينا طلباً لإعادة تعيين كلمة المرور لحسابك في تطبيق <strong style="color:#E9C46A;">أرثوذكسيا</strong>.
                استخدم كود التحقق التالي داخل التطبيق لإتمام تغيير كلمة المرور:
              </p>

              <!-- 6-Digit OTP Card -->
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="margin:0 0 22px;">
                <tr>
                  <td align="center" style="background-color:#120E0A;border:2px solid #D4AF37;border-radius:16px;padding:20px 16px;">
                    <div style="font-size:11.5px;color:#B9A78A;margin-bottom:8px;">كود التحقق المكوّن من ٦ أرقام</div>
                    <div dir="ltr" style="font-family:'Courier New',Consolas,monospace;font-size:34px;font-weight:800;letter-spacing:8px;color:#F6D983;line-height:1.2;">${spacedCode}</div>
                  </td>
                </tr>
              </table>

              <!-- Security Details Strip -->
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="background-color:#241C14;border:1px solid #3B2D1B;border-radius:12px;margin:0 0 18px;">
                <tr>
                  <td style="padding:14px 16px;font-size:13px;line-height:1.8;color:#D6C8B2;">
                    • صلاحية الكود: <strong style="color:#E9C46A;">١٠ دقائق فقط</strong>.<br/>
                    • يُستخدم <strong style="color:#E9C46A;">مرة واحدة فقط</strong> ويلغى تلقائياً بعد التغيير.<br/>
                    • لا تشارك هذا الكود مع أي شخص حفاظاً على أمان حسابك.
                  </td>
                </tr>
              </table>

              <p style="margin:0;font-size:12.5px;line-height:1.8;color:#A8987E;">
                إذا لم تطلب إعادة تعيين كلمة المرور، يمكنك تجاهل هذه الرسالة بأمان تام — حسابك محمي ولم يتم أي تغيير عليه.
              </p>
            </td>
          </tr>

          <!-- Footer -->
          <tr>
            <td align="center" style="background-color:#14100C;padding:16px 22px;border-top:1px solid #2E2316;">
              <div style="font-size:12px;color:#9F9078;line-height:1.7;">
                تطبيق <strong style="color:#D4AF37;">أرثوذكسيا | Orthodoxia</strong><br/>
                ${cleanSupport ? `للتواصل والدعم: <span dir="ltr" style="color:#CBBBA0;">${cleanSupport}</span>` : ''}
              </div>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>`;
}

function buildArabicOtpPlainText(code, displayName) {
  const cleanName = String(displayName || '').trim();
  const greeting = cleanName ? `سلام ونعمة يا ${cleanName}،` : 'سلام ونعمة،';
  return [
    greeting,
    '',
    'تلقّينا طلباً لإعادة تعيين كلمة المرور لحسابك في تطبيق أرثوذكسيا.',
    `كود التحقق الخاص بك (٦ أرقام): ${code}`,
    '',
    '- الكود صالح لمدة ١٠ دقائق فقط ويُستخدم مرة واحدة.',
    '- لا تشارك هذا الكود مع أي شخص.',
    '- إذا لم تطلب تغيير كلمة المرور يمكنك تجاهل هذه الرسالة بأمان.',
    '',
    'تطبيق أرثوذكسيا | Orthodoxia',
  ].join('\n');
}

function createSmtpTransporter() {
  const smtpUser = String(process.env.SMTP_USER || '').trim();
  const smtpPass = String(process.env.SMTP_PASS || '').replace(/\s+/g, '').trim();
  if (!smtpUser || !smtpPass) {
    throw new Error('Missing SMTP_USER or SMTP_PASS environment variables.');
  }
  const host = String(process.env.SMTP_HOST || 'smtp.gmail.com').trim();
  const port = Number(process.env.SMTP_PORT || 465);
  return {
    smtpUser,
    transporter: nodemailer.createTransport({
      host,
      port,
      secure: port === 465,
      auth: {
        user: smtpUser,
        pass: smtpPass,
      },
    }),
  };
}

module.exports = {
  OTP_COLLECTION,
  OTP_TTL_MS,
  RESEND_COOLDOWN_MS,
  MAX_ATTEMPTS,
  GLOBAL_DAILY_EMAIL_CAP,
  getFirebaseAdmin,
  setCorsHeaders,
  parseJsonBody,
  normalizeEmail,
  sha256Hex,
  isValidEmail,
  validateStrongPassword,
  todayUtcKey,
  buildArabicOtpEmailHtml,
  buildArabicOtpPlainText,
  createSmtpTransporter,
  getAdminInitError: () => _adminInitError,
};
