// Проверяет новые регистрации в signup_events и шлёт пуш админам (топик admins).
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
  const res = await fetch(
    `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents:runQuery?key=${API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: 'signup_events' }],
          where: {
            fieldFilter: {
              field: { fieldPath: 'createdAt' },
              op: 'GREATER_THAN',
              value: { timestampValue: after },
            },
          },
          orderBy: [
            { field: { fieldPath: 'createdAt' }, direction: 'ASCENDING' },
          ],
          limit: 20,
        },
      }),
    },
  );
  const rows = await res.json();
  return (Array.isArray(rows) ? rows : [])
    .filter((r) => r.document)
    .map((r) => ({
      email: r.document.fields?.email?.stringValue,
      source: r.document.fields?.source?.stringValue,
    }));
}

async function sendPush(title, body) {
  const token = await accessToken();
  const res = await fetch(
    `https://fcm.googleapis.com/v1/projects/${PROJECT}/messages:send`,
    {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        message: {
          topic: 'admins',
          notification: { title, body },
          webpush: { notification: { title, body } },
        },
      }),
    },
  );
  return res.ok;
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
  let ok = 0;
  for (const ev of events) {
    if (await sendPush('Новая регистрация', `${ev.email} (${ev.source})`)) ok++;
  }
  await setLastCheck(now);
  console.log(`отправлено пушей: ${ok} из ${events.length}`);
})().catch((e) => {
  console.error('ошибка:', e.message || e);
  process.exitCode = 1;
});