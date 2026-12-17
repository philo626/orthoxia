/**
 * Orthoxia — Privacy-First Server-Side FCM HTTP v1 Push Dispatcher
 * ----------------------------------------------------------------------------
 * Delivers REAL lock-screen & background/killed-app notifications for BOTH:
 *   1) Congregation Members (الشعب):
 *      - `mode: "queue_advance"`   -> «عندك تحديث بخصوص موعدك» when 1 or 0 ahead in queue (deduped)
 *      - `mode: "session_broadcast"` -> «عندك تحديث بخصوص مواعيدك» when Abouna publishes/postpones a session
 *   2) Priests (قدس أبونا):
 *      - `mode: "priest_attendance"` -> «تحديث جديد في مواعيد خدمتك» when a member registers/arrives/cancels
 *      - `mode: "priest_altar_request"` -> «وصلك طلب صلاة جديد على المذبح» when a member sends an altar request
 *
 * Security & Privacy Guarantees:
 *   - Verifies caller's Firebase Auth ID Token RS256 JWT directly against Google's
 *     official Firebase public X509 certificates (ZERO Web API Key required!).
 *   - Verifies authorization against Firestore before sending any push.
 *   - Lock-screen notification payloads are ALWAYS strictly generic — ZERO personal names,
 *     ZERO priest names, ZERO confession notes in push payloads or logs!
 *
 * Required Environment Variable (ONLY ONE — set in Vercel Dashboard):
 *   - FIREBASE_SERVICE_ACCOUNT_JSON  (Firebase Admin Service Account JSON string)
 */

import crypto from 'node:crypto';

let _cachedCerts = null;
let _cachedCertsExpiry = 0;

async function getFirebasePublicCerts() {
  const now = Date.now();
  if (_cachedCerts && now < _cachedCertsExpiry) return _cachedCerts;
  const res = await fetch(
    'https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com'
  );
  if (!res.ok) throw new Error(`Failed to fetch Firebase public certs: HTTP ${res.status}`);
  const cc = res.headers.get('cache-control') || '';
  const maxAgeMatch = /max-age=(\d+)/i.exec(cc);
  const ttlSec = maxAgeMatch ? Math.max(60, Number(maxAgeMatch[1])) : 3600;
  _cachedCerts = await res.json();
  _cachedCertsExpiry = now + ttlSec * 1000;
  return _cachedCerts;
}

function decodeJwtPart(b64u) {
  const padded = b64u.replace(/-/g, '+').replace(/_/g, '/') + '==='.slice((b64u.length + 3) % 4);
  return JSON.parse(Buffer.from(padded, 'base64').toString('utf8'));
}

const LOCK_SCREEN_TITLE = 'أرثوذكسيا';
const LOCK_SCREEN_BODY = 'عندك تحديث بخصوص موعدك';
const PRIEST_LOCK_TITLE = 'خدمتي النهارده • أرثوذكسيا';
const PRIEST_ATTENDANCE_BODY = 'تحديث جديد في مواعيد خدمتك';
const PRIEST_ALTAR_BODY = 'وصلك طلب صلاة جديد على المذبح';
const SESSION_BROADCAST_BODY = 'عندك تحديث بخصوص مواعيدك';

function setCors(res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  res.setHeader('Cache-Control', 'no-store');
}

function base64Url(input) {
  return Buffer.from(input)
    .toString('base64')
    .replace(/=/g, '')
    .replace(/\+/g, '-')
    .replace(/\//g, '_');
}

/** Deterministic opaque FCM topic matching Dart `FcmPushService.priestBroadcastTopic`. */
function priestBroadcastTopic(priestUid) {
  const clean = String(priestUid || '').trim();
  if (!clean) return '';
  let h1 = 0x811c9dc5;
  let h2 = 0x9e3779b9;
  for (let i = 0; i < clean.length; i++) {
    const c = clean.charCodeAt(i);
    h1 ^= c;
    h1 = Math.imul(h1, 0x01000193) >>> 0;
    h2 ^= (c + i * 31) & 0xff;
    h2 = Math.imul(h2, 0x01000193) >>> 0;
  }
  const hex1 = (h1 >>> 0).toString(16).padStart(8, '0');
  const hex2 = (h2 >>> 0).toString(16).padStart(8, '0');
  return `father_${hex1}${hex2}`;
}

/** Mints a short-lived Google OAuth2 access token for FCM v1 & Firestore REST using Service Account JWT. */
async function getGoogleAccessToken(serviceAccount) {
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claim = base64Url(
    JSON.stringify({
      iss: serviceAccount.client_email,
      scope: [
        'https://www.googleapis.com/auth/firebase.messaging',
        'https://www.googleapis.com/auth/datastore',
      ].join(' '),
      aud: 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    })
  );
  const signingInput = `${header}.${claim}`;
  const signer = crypto.createSign('RSA-SHA256');
  signer.update(signingInput);
  const signature = base64Url(signer.sign(serviceAccount.private_key));
  const assertion = `${signingInput}.${signature}`;

  const tokenRes = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });
  if (!tokenRes.ok) {
    throw new Error(`OAuth2 token exchange failed: HTTP ${tokenRes.status}`);
  }
  const data = await tokenRes.json();
  return data.access_token;
}

/** Verifies caller's Firebase Auth ID Token RS256 JWT natively using Google's official public X509 certs. */
async function verifyCallerIdToken(idToken, projectId) {
  try {
    const parts = String(idToken || '').split('.');
    if (parts.length !== 3) return null;
    const [headerB64, payloadB64, sigB64] = parts;
    const header = decodeJwtPart(headerB64);
    if (header.alg !== 'RS256' || !header.kid) return null;

    const certs = await getFirebasePublicCerts();
    const certPem = certs[header.kid];
    if (!certPem) return null;

    const verifier = crypto.createVerify('RSA-SHA256');
    verifier.update(`${headerB64}.${payloadB64}`);
    const sigBuf = Buffer.from(
      sigB64.replace(/-/g, '+').replace(/_/g, '/') + '==='.slice((sigB64.length + 3) % 4),
      'base64'
    );
    if (!verifier.verify(certPem, sigBuf)) return null;

    const payload = decodeJwtPart(payloadB64);
    const nowSec = Math.floor(Date.now() / 1000);
    if (payload.aud !== projectId) return null;
    if (payload.iss !== `https://securetoken.google.com/${projectId}`) return null;
    if (typeof payload.exp !== 'number' || payload.exp <= nowSec) return null;
    if (typeof payload.sub !== 'string' || payload.sub.length < 3 || payload.sub.length > 128) {
      return null;
    }
    return payload.sub;
  } catch {
    return null;
  }
}

function decodeFsField(val) {
  if (!val) return undefined;
  if ('stringValue' in val) return val.stringValue;
  if ('booleanValue' in val) return val.booleanValue;
  if ('integerValue' in val) return Number(val.integerValue);
  if ('doubleValue' in val) return Number(val.doubleValue);
  if ('arrayValue' in val) return (val.arrayValue.values || []).map(decodeFsField);
  return undefined;
}

function decodeDoc(docJson) {
  const out = {};
  const fields = docJson?.fields || {};
  for (const [k, v] of Object.entries(fields)) {
    out[k] = decodeFsField(v);
  }
  return out;
}

/** Pure queue alert selection (mirrors ConfessionQueueEngine in Flutter). */
function selectAlertableAttendees(session, attendees) {
  if (!session || session.isCancelled === true || session.isEnded === true) {
    return [];
  }
  const arrived = attendees
    .filter(
      (a) =>
        a.status === 'confirmed' &&
        a.attendanceStage === 'arrived' &&
        Number(a.arrivalNumber) > 0 &&
        a.confessed !== true
    )
    .sort((a, b) => Number(a.arrivalNumber) - Number(b.arrivalNumber));

  const targets = [];
  for (let i = 0; i < arrived.length && i <= 1; i++) {
    const a = arrived[i];
    if (a.notifyNearTurn === true && a.nearTurnAlertSent !== true) {
      targets.push({
        attendeeUid: a.attendeeUid,
        reason: i === 0 ? 'next_now' : 'one_ahead',
      });
    }
  }
  return targets;
}

/** Builds a strictly privacy-safe FCM HTTP v1 message payload (token OR topic). */
function buildFcmV1Payload(deviceToken, sessionId, reason, options = {}) {
  const title = options.title || LOCK_SCREEN_TITLE;
  const body = options.body || LOCK_SCREEN_BODY;
  const channelId = options.channelId || 'orthodoxia_queue_updates';
  const type = options.type || 'confession_queue_update';

  const message = {
    notification: { title, body },
    android: {
      priority: 'HIGH',
      notification: {
        channel_id: channelId,
        visibility: 'PUBLIC',
        sound: 'default',
        ...(options.messageId ? { tag: options.messageId } : {}),
      },
    },
    apns: {
      payload: {
        aps: {
          sound: 'default',
        },
      },
    },
    data: {
      type: String(type),
      sessionId: String(sessionId || ''),
      reason: String(reason || ''),
      event: String(options.event || ''),
      ...(options.messageId ? { messageId: options.messageId } : {}),
      ...(options.conversationKey ? { conversationKey: options.conversationKey } : {}),
    },
  };

  if (options.topic) {
    message.topic = String(options.topic);
  } else {
    message.token = String(deviceToken);
  }
  return { message };
}

/** Helper to read all registered FCM tokens for a user UID and send an FCM HTTP v1 alert. */
async function sendPushToUserTokens({ projectId, fsBase, authHeaders, targetUid, sessionId, reason, options }) {
  const tokRes = await fetch(`${fsBase}/users/${targetUid}/push_tokens?pageSize=5`, {
    headers: authHeaders,
  });
  if (!tokRes.ok) return 0;
  const tokJson = await tokRes.json();
  const tokens = (tokJson.documents || [])
    .map((d) => decodeDoc(d).token)
    .filter((x) => typeof x === 'string' && x.length > 20);

  let sent = 0;
  for (const deviceToken of tokens) {
    const fcmRes = await fetch(
      `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
      {
        method: 'POST',
        headers: authHeaders,
        body: JSON.stringify(buildFcmV1Payload(deviceToken, sessionId, reason, options)),
      }
    );
    if (fcmRes.ok) sent++;
  }
  return sent;
}

async function notifyPastoralReply({ req, res, callerUid, projectId, fsBase, authHeaders }) {
  const memberUid = String(req.body?.memberUid || '');
  const messageId = String(req.body?.messageId || '');
  if (!/^[A-Za-z0-9_-]{1,128}$/.test(memberUid) ||
      memberUid === callerUid ||
      !/^[A-Za-z0-9]{20}$/.test(messageId)) {
    return res.status(400).json({ error: 'Invalid reply reference' });
  }

  const priestPath = fsBase + '/priests/' + encodeURIComponent(callerUid);
  const replyPath = priestPath + '/pastoral_chats/' + memberUid + '/messages/' + messageId;
  const [priest, member, link, reply] = await Promise.all([
    fetch(priestPath, { headers: authHeaders }),
    fetch(fsBase + '/users/' + memberUid, { headers: authHeaders }),
    fetch(priestPath + '/confession_children/' + memberUid, { headers: authHeaders }),
    fetch(replyPath, { headers: authHeaders }),
  ]);
  if (![priest, member, link, reply].every((response) => response.ok)) {
    return res.status(403).json({ error: 'Reply unavailable' });
  }

  const [memberDoc, linkDoc, replyDoc] = await Promise.all([
    member.json(), link.json(), reply.json(),
  ]);
  const message = decodeDoc(replyDoc);
  if (decodeDoc(memberDoc).confessionFatherUid !== callerUid ||
      decodeDoc(linkDoc).attendeeUid !== memberUid ||
      message.senderUid !== callerUid || message.senderRole !== 'priest') {
    return res.status(403).json({ error: 'Reply unavailable' });
  }
  const ageMs = Date.now() - Date.parse(replyDoc.createTime);
  if (!Number.isFinite(ageMs) || ageMs > 10 * 60 * 1000) {
    return res.status(410).json({ error: 'Reply expired for notification' });
  }
  if (message.pastoralReplyPushClaimed === true) {
    return res.status(200).json({ ok: true, sentCount: 0 });
  }

  // A Firestore precondition lets only one request claim this message.
  const claimUrl = new URL(replyPath);
  claimUrl.searchParams.set('updateMask.fieldPaths', 'pastoralReplyPushClaimed');
  claimUrl.searchParams.set('currentDocument.updateTime', replyDoc.updateTime);
  const claim = await fetch(claimUrl, {
    method: 'PATCH',
    headers: authHeaders,
    body: JSON.stringify({ fields: { pastoralReplyPushClaimed: { booleanValue: true } } }),
  });
  if (claim.status === 409 || claim.status === 412) {
    return res.status(200).json({ ok: true, sentCount: 0 });
  }
  if (!claim.ok) return res.status(502).json({ error: 'Could not claim reply alert' });

  const sentCount = await sendPushToUserTokens({
    projectId,
    fsBase,
    authHeaders,
    targetUid: memberUid,
    sessionId: '',
    reason: 'pastoral_reply',
    options: {
      body: 'عندك رسالة جديدة في التطبيق',
      type: 'pastoral_message',
      messageId,
      conversationKey: priestBroadcastTopic(callerUid),
    },
  });
  return res.status(200).json({ ok: true, sentCount });
}

async function handler(req, res) {
  setCors(res);
  if (req.method === 'OPTIONS') return res.status(204).end();
  if (req.method === 'GET') {
    return res.status(200).json({
      ok: true,
      service: 'orthoxia-fcm-push',
      configured: Boolean(process.env.FIREBASE_SERVICE_ACCOUNT_JSON),
      supportsPastoralReply: true,
    });
  }
  if (req.method !== 'POST') return res.status(405).json({ error: 'Method not allowed' });

  const rawSa = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
  if (!rawSa) {
    return res.status(503).json({
      sent: 0,
      configured: false,
      error: 'FCM push credentials (FIREBASE_SERVICE_ACCOUNT_JSON) not configured on Vercel yet.',
    });
  }

  const authHeader = String(req.headers.authorization || '');
  const idToken = authHeader.startsWith('Bearer ') ? authHeader.slice(7).trim() : '';
  if (!idToken) return res.status(401).json({ error: 'Missing Authorization Bearer token' });

  const mode = String(req.body?.mode || 'queue_advance').trim();
  const sessionId = String(req.body?.sessionId || '').trim();
  const priestUidInput = String(req.body?.priestUid || '').trim();
  const event = String(req.body?.event || '').trim();

  try {
    const sa = JSON.parse(rawSa);
    const projectId = sa.project_id;
    const callerUid = await verifyCallerIdToken(idToken, projectId);
    if (!callerUid) return res.status(401).json({ error: 'Invalid Firebase ID token' });

    const accessToken = await getGoogleAccessToken(sa);
    const fsBase = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents`;
    const authHeaders = {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    };

    if (mode === 'pastoral_reply') {
      return await notifyPastoralReply({ req, res, callerUid, projectId, fsBase, authHeaders });
    }

    // -------------------------------------------------------------------------
    // MODE 1: PRIEST ALTAR PRAYER REQUEST ALERT (Member -> Abouna's Locked Phone)
    // -------------------------------------------------------------------------
    if (mode === 'priest_altar_request') {
      if (!priestUidInput || !/^[A-Za-z0-9_-]{4,128}$/.test(priestUidInput)) {
        return res.status(400).json({ error: 'Invalid priestUid' });
      }
      // Verify target priest actually exists
      const pRes = await fetch(`${fsBase}/priests/${priestUidInput}`, { headers: authHeaders });
      if (!pRes.ok) return res.status(404).json({ error: 'Priest not found' });

      const sentCount = await sendPushToUserTokens({
        projectId,
        fsBase,
        authHeaders,
        targetUid: priestUidInput,
        sessionId: '',
        reason: 'altar_request',
        options: {
          title: PRIEST_LOCK_TITLE,
          body: PRIEST_ALTAR_BODY,
          channelId: 'orthodoxia_priest_service',
          type: 'priest_altar_request',
          event: 'created',
        },
      });
      return res.status(200).json({ ok: true, mode, sentCount });
    }

    // -------------------------------------------------------------------------
    // MODE 2: SESSION BROADCAST (Abouna published/postponed -> Linked Children)
    // -------------------------------------------------------------------------
    if (mode === 'session_broadcast') {
      // Only a registered priest calling for themselves can broadcast to their topic
      const pRes = await fetch(`${fsBase}/priests/${callerUid}`, { headers: authHeaders });
      if (!pRes.ok) return res.status(403).json({ error: 'Forbidden: priest only' });

      const topic = priestBroadcastTopic(callerUid);
      const fcmRes = await fetch(
        `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
        {
          method: 'POST',
          headers: authHeaders,
          body: JSON.stringify(
            buildFcmV1Payload('', sessionId, event || 'session_updated', {
              topic,
              title: LOCK_SCREEN_TITLE,
              body: SESSION_BROADCAST_BODY,
              channelId: 'orthodoxia_queue_updates',
              type: 'session_broadcast',
              event: event || 'published',
            })
          ),
        }
      );
      return res.status(200).json({ ok: fcmRes.ok, mode, topicSent: fcmRes.ok });
    }

    // Modes below require a valid sessionId
    if (!sessionId || !/^[A-Za-z0-9_-]{3,128}$/.test(sessionId)) {
      return res.status(400).json({ error: 'Invalid sessionId' });
    }

    const sessRes = await fetch(`${fsBase}/confession_sessions/${sessionId}`, { headers: authHeaders });
    if (!sessRes.ok) return res.status(404).json({ error: 'Session not found' });
    const session = decodeDoc(await sessRes.json());

    const attRes = await fetch(`${fsBase}/confession_sessions/${sessionId}/attendees?pageSize=200`, {
      headers: authHeaders,
    });
    if (!attRes.ok) return res.status(500).json({ error: 'Could not read session attendees' });
    const attJson = await attRes.json();
    const attendees = (attJson.documents || []).map((d) => ({
      ...decodeDoc(d),
      attendeeUid: d.name.split('/').pop(),
    }));

    const isPriest = session.priestUid === callerUid;
    const isParticipant = attendees.some((a) => a.attendeeUid === callerUid);

    // -------------------------------------------------------------------------
    // MODE 3: PRIEST ATTENDANCE ALERT (Member registers/arrives/cancels -> Abouna)
    // -------------------------------------------------------------------------
    if (mode === 'priest_attendance') {
      if (!isParticipant && !isPriest) {
        return res.status(403).json({ error: 'Forbidden for this session' });
      }
      const priestSent = await sendPushToUserTokens({
        projectId,
        fsBase,
        authHeaders,
        targetUid: session.priestUid,
        sessionId,
        reason: 'attendance_update',
        options: {
          title: PRIEST_LOCK_TITLE,
          body: PRIEST_ATTENDANCE_BODY,
          channelId: 'orthodoxia_priest_service',
          type: 'priest_attendance',
          event: event || 'registered',
        },
      });
      return res.status(200).json({ ok: true, mode, sentCount: priestSent });
    }

    // -------------------------------------------------------------------------
    // MODE 4 (DEFAULT): QUEUE ADVANCE ALERT (1 or 0 ahead -> Waiting Member)
    // -------------------------------------------------------------------------
    if (!isPriest && !isParticipant) {
      return res.status(403).json({ error: 'Forbidden for this session' });
    }

    const targets = selectAlertableAttendees(session, attendees);
    let sentCount = 0;

    for (const t of targets) {
      // Deduplicate BEFORE sending to prevent duplicate notifications
      await fetch(
        `${fsBase}/confession_sessions/${sessionId}/attendees/${t.attendeeUid}?updateMask.fieldPaths=nearTurnAlertSent&updateMask.fieldPaths=nearTurnAlertReason`,
        {
          method: 'PATCH',
          headers: authHeaders,
          body: JSON.stringify({
            fields: {
              nearTurnAlertSent: { booleanValue: true },
              nearTurnAlertReason: { stringValue: t.reason },
            },
          }),
        }
      );

      sentCount += await sendPushToUserTokens({
        projectId,
        fsBase,
        authHeaders,
        targetUid: t.attendeeUid,
        sessionId,
        reason: t.reason,
        options: {
          title: LOCK_SCREEN_TITLE,
          body: LOCK_SCREEN_BODY,
          channelId: 'orthodoxia_queue_updates',
          type: 'confession_queue_update',
        },
      });
    }

    return res.status(200).json({
      ok: true,
      mode: 'queue_advance',
      eligibleCount: targets.length,
      sentCount,
    });
  } catch (err) {
    console.error('queue-push error:', err?.message || 'unknown');
    return res.status(500).json({ error: 'Push dispatch failed' });
  }
}

export default handler;
export {
  selectAlertableAttendees,
  buildFcmV1Payload,
  priestBroadcastTopic,
  LOCK_SCREEN_BODY,
  PRIEST_ATTENDANCE_BODY,
  PRIEST_ALTAR_BODY,
  SESSION_BROADCAST_BODY,
};
