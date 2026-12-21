// Считает строки в Firebase Firestore (users), пишет их в файл с цифрой
// в имени (counts/count-<N>.txt) и пушит в репо из CI.
// Файл создаётся, если его нет, и перезаписывается, если число вернулось.
// Коммит делается только когда файл реально изменился (иначе тихий выход).
// Запуск: по cron в Actions или вручную: node scripts/save-db-count.js

const fs = require('fs');
const { execSync } = require('child_process');

const PROJECT = 'clge-74387';
const API_KEY = 'AIzaSyBqJARnQ2N_29kxWVn_ACVOQTvfW7I-Rlo';

async function countUsers() {
  const res = await fetch(
    `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents:runQuery?key=${API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: 'users' }],
          limit: 1000,
        },
      }),
    },
  );
  const rows = await res.json();
  return (Array.isArray(rows) ? rows : []).filter((r) => r.document).length;
}

(async () => {
  const users = await countUsers();
  const when = new Date().toISOString();
  console.log(`firebase db: users = ${users} (на ${when})`);
  const summary = process.env.GITHUB_STEP_SUMMARY;
  if (summary) {
    fs.appendFileSync(
      summary,
      `## Количество строк в Firebase Firestore\n\n- **users**: ${users}\n- проверено: ${when}\n`,
    );
  }

  // файл с цифрой в имени: создаём или перезаписываем
  fs.mkdirSync('counts', { recursive: true });
  const file = `counts/count-${users}.txt`;
  fs.writeFileSync(file, `${users}\n`);

  // коммитим и пушим только если содержимое реально изменилось
  const status = execSync('git status --porcelain -- counts').toString().trim();
  if (!status) {
    console.log(`изменений нет: ${file} уже актуален`);
    return;
  }
  execSync('git config user.name "db-count bot"');
  execSync('git config user.email "bot@users.noreply.github.com"');
  execSync('git add counts');
  execSync(`git commit -m "counter: ${users} строк в firebase users"`);
  execSync('git push');
  console.log(`запушено: ${file}`);
})().catch((e) => {
  console.error('ошибка:', e.message || e);
  process.exitCode = 1;
});