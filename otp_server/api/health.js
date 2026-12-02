const { setCorsHeaders, getFirebaseAdmin, createSmtpTransporter } = require('../lib/otp_core');

module.exports = async (req, res) => {
  setCorsHeaders(res);
  if (req.method === 'OPTIONS') {
    return res.status(204).end();
  }

  const hasSmtpUser = Boolean(String(process.env.SMTP_USER || '').trim());
  const hasSmtpPass = Boolean(String(process.env.SMTP_PASS || '').trim());
  const hasServiceAccount = Boolean(
    String(process.env.FIREBASE_SERVICE_ACCOUNT_JSON || '').trim()
  );

  let firebaseReady = false;
  let firebaseError = null;
  if (hasServiceAccount) {
    try {
      getFirebaseAdmin();
      firebaseReady = true;
    } catch (e) {
      firebaseReady = false;
      firebaseError = e && e.code ? String(e.code) : 'init-failed';
    }
  }

  let smtpVerified = null;
  let smtpError = null;
  const checkSmtp =
    req.query && (req.query.smtp === '1' || req.query.smtp === 'true');
  if (checkSmtp && hasSmtpUser && hasSmtpPass) {
    try {
      const { transporter } = createSmtpTransporter();
      await transporter.verify();
      smtpVerified = true;
    } catch (err) {
      smtpVerified = false;
      smtpError = {
        code: err?.code || null,
        responseCode: err?.responseCode || null,
        command: err?.command || null,
      };
    }
  }

  const ready =
    hasSmtpUser &&
    hasSmtpPass &&
    firebaseReady &&
    (smtpVerified === null || smtpVerified === true);

  return res.status(ready ? 200 : 503).json({
    service: 'orthodoxia-otp-server',
    ready,
    checks: {
      smtpUser: hasSmtpUser,
      smtpPass: hasSmtpPass,
      firebaseAdmin: firebaseReady,
      ...(firebaseError ? { firebaseError } : {}),
      ...(smtpVerified !== null ? { smtpVerified } : {}),
      ...(smtpError ? { smtpError } : {}),
    },
  });
};
