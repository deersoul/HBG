const { test } = require('node:test');
const assert = require('node:assert/strict');
const { buildMessage, letters, letterForDate } = require('./send.cjs');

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
  const at = Date.parse('2027-01-01T11:00:00Z');
  const list = letters();
  assert.equal(list.length, 365);
  const seen = new Set();
  for (let i = 0; i < list.length; i++) {
    const m = buildMessage(at + i * 86400000, true);
    assert.ok(Buffer.byteLength(JSON.stringify(m.data)) < 2048);
    assert.equal(m.data.body, list[i]);
    seen.add(m.data.body);
  }
  assert.equal(seen.size, 365);
});

test('KST leap night has a separate letter; the calendar stays aligned', () => {
  const list = letters();
  const at = date => letterForDate(Date.parse(date + 'T00:00:00+09:00'), list);
  const special = at('2028-02-29');
  assert.equal(at('2028-02-28'), list[58]);
  assert.ok(special && !list.includes(special));
  assert.equal(buildMessage(Date.parse('2028-02-29T20:00:00+09:00'), true).data.body, special);
  assert.equal(at('2032-02-29'), special);
  for (const year of [2027, 2028, 2029, 2100]) {
    assert.equal(at(year + '-03-01'), list[59]);
    assert.equal(at(year + '-12-31'), list[364]);
    assert.equal(at((year + 1) + '-01-01'), list[0]);
  }
});

test('all 146097 days of a Gregorian cycle repeat by month and day', () => {
  const list = letters();
  const dates = new Map();
  for (let t = Date.UTC(2000, 0, 1, 11); t < Date.UTC(2400, 0, 1, 11); t += 86400000) {
    const key = new Date(t).toISOString().slice(5, 10);
    const body = letterForDate(t, list);
    if (dates.has(key)) assert.equal(body, dates.get(key));
    dates.set(key, body);
  }
  assert.equal(dates.size, 366);
  assert.equal(new Set(dates.values()).size, 366);
});
