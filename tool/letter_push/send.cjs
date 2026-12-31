const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const topic = 'hbg_haebom_letters';
const hour = 3600000;
const day = 24 * hour;
const kst = 9 * hour;

function letters() {
  const lines = readFileSync(join(__dirname, '../../assets/letters.txt'), 'utf8')
    .split(/\r?\n/).map(s => s.trim()).filter(Boolean);
  if (lines.length < 2 || new Set(lines).size !== lines.length || lines.some(s => s.length > 180))
    throw Error('Check for empty, repeated or long letters');
  return lines;
}

function buildMessage(now, scheduled) {
  const localDay = Math.floor((now + kst) / day);
  const midnight = (localDay + 1) * day - kst;
  if (scheduled && midnight - now > 4 * hour) return null;
  const list = letters();
  const expires = scheduled ? midnight : now + 600000;
  return {
    topic,
    data: { kind: topic, body: list[localDay % list.length], expiresAt: String(expires) },
    android: {
      priority: 'HIGH', collapse_key: topic,
      restricted_package_name: 'com.deershop.hbg',
      ttl: Math.floor((expires - now) / 1000) + 's',
    },
  };
}

async function main(mode) {
  if (!['--preview', '--validate-only', '--scheduled'].includes(mode)) throw Error('Choose a mode');
  const scheduled = mode === '--scheduled';
  if (scheduled && (process.env.GITHUB_EVENT_NAME !== 'schedule' ||
      process.env.GITHUB_REPOSITORY !== 'deersoul/HBG' ||
      process.env.GITHUB_REF !== 'refs/heads/main' ||
      process.env.HBG_LETTERS_ENABLED !== 'true')) throw Error('Scheduled sending is disabled');
  const message = buildMessage(Date.now(), scheduled);
  if (!message) return console.log('Outside 20:00–24:00 KST. Skipped.');
  if (mode === '--preview') return console.log(JSON.stringify(message, null, 2));
  const project = process.env.FIREBASE_PROJECT_ID;
  let credentials;
  try { credentials = JSON.parse(process.env.FIREBASE_FCM_SERVICE_ACCOUNT || 'null'); }
  catch { throw Error('Invalid sender configuration'); }
  if (!project || project === 'jujeopment' || credentials?.type !== 'service_account' ||
      credentials.project_id !== project || !credentials.client_email || !credentials.private_key)
    throw Error('Use the dedicated HBG Firebase project and matching sender account');
  const { GoogleAuth } = require('google-auth-library');
  const auth = new GoogleAuth({ credentials, scopes: ['https://www.googleapis.com/auth/firebase.messaging'] });
  const url = 'https://fcm.googleapis.com/v1/projects/' + encodeURIComponent(project) + '/messages:send';
  const headers = await auth.getRequestHeaders(url).catch(() => { throw Error('Authentication failed'); });
  headers.set('Content-Type', 'application/json');
  const response = await fetch(url, {
    method: 'POST', headers, signal: AbortSignal.timeout(15000),
    body: JSON.stringify({ validate_only: !scheduled, message }),
  });
  if (!response.ok) throw Error('FCM HTTP ' + response.status);
  console.log(scheduled ? 'FCM accepted the letter.' : 'Validated. No notification sent.');
}

if (require.main === module) main(process.argv[2] || '--preview').catch(error => {
  console.error(error.message);
  process.exitCode = 1;
});
module.exports = { letters, buildMessage };
