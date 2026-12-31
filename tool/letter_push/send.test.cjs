const { test } = require('node:test');
const assert = require('node:assert/strict');
const { buildMessage, letters } = require('./send.cjs');

test('one KST evening only, no midnight catch-up', () => {
  const at = Date.parse('2026-12-31T20:00:00+09:00');
  assert.equal(buildMessage(at - 1, true), null);
  const m = buildMessage(at, true);
  assert.equal(m.topic, 'hbg_haebom_letters');
  assert.equal(m.data.kind, m.topic);
  assert.equal(m.notification, undefined);
  assert.equal(m.android.restricted_package_name, 'com.deershop.hbg');
  assert.equal(m.android.ttl, '14400s');
  const end = Date.parse('2027-01-01T00:00:00+09:00');
  assert.equal(+m.data.expiresAt, end);
  assert.deepEqual(m.data, buildMessage(end - 2000, true).data);
  assert.equal(buildMessage(end, true), null);
});

test('one complete rotation of distinct short messages', () => {
  const at = Date.parse('2026-12-31T11:00:00Z');
  const seen = new Set();
  for (let i = 0; i < letters().length; i++) {
    const m = buildMessage(at + i * 86400000, true);
    assert.ok(Buffer.byteLength(JSON.stringify(m.data)) < 2048);
    seen.add(m.data.body);
  }
  assert.deepEqual(seen, new Set(letters()));
});
