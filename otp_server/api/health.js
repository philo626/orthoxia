const { setCorsHeaders, getFirebaseAdmin } = require('../lib/otp_core');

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
  if (hasServiceAccount) {
    try {
      getFirebaseAdmin();
      firebaseReady = true;
    } catch (_) {
      firebaseReady = false;
    }
  }

  const ready = hasSmtpUser && hasSmtpPass && firebaseReady;
  return res.status(ready ? 200 : 503).json({
    service: 'orthodoxia-otp-server',
    ready,
    checks: {
      smtpUser: hasSmtpUser,
      smtpPass: hasSmtpPass,
      firebaseAdmin: firebaseReady,
    },
  });
};
