// Проверяет новые регистрации в signup_events и шлёт пуш админам.
// Доставка: напрямую по токенам браузеров (push_tokens/{adminEmail}) +
// топик 'admins' для Android-приложения.
// Запускается по cron в GitHub Actions или вручную: node scripts/check-signups.js
// Ключ сервис-аккаунта: env FIREBASE_SERVICE_ACCOUNT (JSON) или файл рядом.
// Без ключа просто молча выходит (чтобы CI не падал до настройки секрета).

const fs = require('fs');
const crypto = require('crypto');
const path = require('path');

const PROJECT = 'clge-74387';
const API_KEY = 'AIzaSyBqJARnQ2N_29kxWVn_ACVOQTvfW7I-Rlo';
const DB = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;

let sa = null;
try {
  if (process.env.FIREBASE_SERVICE_ACCOUNT) {
    sa = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT);
  } else {
    sa = JSON.parse(
      fs.readFileSync(path.join(__dirname, 'serviceAccountKey.json'), 'utf8'),
    );
  }
} catch (e) {
  // ключа нет
}

const b64url = (s) =>
  Buffer.from(s)
    .toString('base64')
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/, '');

async function accessToken() {
  const now = Math.floor(Date.now() / 1000);
  const header = b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const payload = b64url(
    JSON.stringify({
      iss: sa.client_email,
      scope: 'https://www.googleapis.com/auth/firebase.messaging',
      aud: 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    }),
  );
  const signer = crypto.createSign('RSA-SHA256');
  signer.update(`${header}.${payload}`);
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: `${header}.${payload}.${b64url(signer.sign(sa.private_key))}`,
    }),
  });
  const j = await res.json();
  if (!j.access_token) throw new Error(JSON.stringify(j));
  return j.access_token;
}

async function runQuery(collection, filters) {
  const res = await fetch(
    `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents:runQuery?key=${API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: collection }],
          ...(filters ? { where: filters } : {}),
          limit: 20,
        },
      }),
    },
  );
  const rows = await res.json();
  return (Array.isArray(rows) ? rows : []).filter((r) => r.document);
}

async function getLastCheck() {
  const res = await fetch(`${DB}/cron_state/last?key=${API_KEY}`);
  if (!res.ok) return new Date().toISOString();
  const j = await res.json();
  return j?.fields?.lastCheck?.timestampValue || new Date().toISOString();
}

async function setLastCheck(ts) {
  await fetch(`${DB}/cron_state/last?key=${API_KEY}`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ fields: { lastCheck: { timestampValue: ts } } }),
  });
}

async function newSignups(after) {
  const rows = await runQuery(
    'signup_events',
    {
      fieldFilter: {
        field: { fieldPath: 'createdAt' },
        op: 'GREATER_THAN',
        value: { timestampValue: after },
      },
    },
  );
  return rows.map((r) => ({
    email: r.document.fields?.email?.stringValue,
    source: r.document.fields?.source?.stringValue,
  }));
}

// токены браузеров админов: push_tokens/{email}
async function adminTokens() {
  const admRows = await runQuery('admins');
  const tokens = [];
  for (const row of admRows) {
    const email = row.document.fields?.email?.stringValue;
    if (!email) continue;
    const res = await fetch(
      `${DB}/push_tokens/${encodeURIComponent(email)}?key=${API_KEY}`,
    );
    if (!res.ok) continue;
    const j = await res.json();
    const t = j?.fields?.token?.stringValue;
    if (t) tokens.push(t);
  }
  return tokens;
}

async function sendMessages(tokens, title, body) {
  const at = await accessToken();
  const notif = { title, body };
  const sends = tokens.map((token) =>
    fetch(`https://fcm.googleapis.com/v1/projects/${PROJECT}/messages:send`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${at}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ message: { token, notification: notif, webpush: { notification: notif } } }),
    }),
  );
  // топик для Android-приложения (подписывается нативно)
  sends.push(
    fetch(`https://fcm.googleapis.com/v1/projects/${PROJECT}/messages:send`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${at}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ message: { topic: 'admins', notification: notif } }),
    }),
  );
  const results = await Promise.all(sends);
  return results.filter((r) => r.ok).length;
}

(async () => {
  if (!sa) {
    console.log('нет ключа сервис-аккаунта — пропускаю');
    return;
  }
  const last = await getLastCheck();
  const events = await newSignups(last);
  const now = new Date().toISOString();
  if (!events.length) {
    console.log('новых регистраций нет с', last);
    await setLastCheck(now);
    return;
  }
  const tokens = await adminTokens();
  const ok = await sendMessages(
    tokens,
    'Новая регистрация',
    events.map((e) => `${e.email} (${e.source})`).join('; '),
  );
  await setLastCheck(now);
  console.log(`доставлено адресатов: ${ok} (токенов браузеров: ${tokens.length})`);
})().catch((e) => {
  console.error('ошибка:', e.message || e);
  process.exitCode = 1;
});