# Security policy

Orthodoxia (Orthoxia) handles sensitive community data (accounts, prayer
requests, confession-session scheduling). Please report vulnerabilities
privately instead of opening a public issue with exploit details.

## Reporting

Open a private security advisory on GitHub (Security tab → Report a
vulnerability) or contact the maintainer through the repository owner
account. Include: affected version/commit, steps to reproduce, and impact.
Please do not access or modify other users' data while testing.

## Scope notes

- Firebase client configuration values in the app are identifiers, not
  secrets. Server secrets (SMTP credentials, service accounts, signing
  keys) must never be committed; they belong in Secret Manager / CI secrets.
- Firestore rules are in `firestore.rules`; OTP endpoints are in
  `functions/` and `otp_server/`.
