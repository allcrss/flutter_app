// Считает количество строк в Firebase Firestore (коллекция users).
// Запускается по cron в GitHub Actions или вручную: node scripts/check-db-count.js
// Результат: лог прогона + сводка в GITHUB_STEP_SUMMARY.
// Ключ не нужен: чтение разрешено правилами, API-ключ публичный (web-конфиг).

const fs = require('fs');

const PROJECT = 'clge-74387';
const API_KEY = 'AIzaSyBqJARnQ2N_29kxWVn_ACVOQTvfW7I-Rlo';

async function countCollection(collection) {
  const res = await fetch(
    `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents:runQuery?key=${API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: collection }],
          limit: 1000,
        },
      }),
    },
  );
  const rows = await res.json();
  return (Array.isArray(rows) ? rows : []).filter((r) => r.document).length;
}

(async () => {
  const users = await countCollection('users');
  const when = new Date().toISOString();
  console.log(`firebase db: users = ${users} (на ${when})`);
  const summary = process.env.GITHUB_STEP_SUMMARY;
  if (summary) {
    fs.appendFileSync(
      summary,
      `## Количество строк в Firebase Firestore\n\n- **users**: ${users}\n- проверено: ${when}\n`,
    );
  }
})().catch((e) => {
  console.error('ошибка:', e.message || e);
  process.exitCode = 1;
});