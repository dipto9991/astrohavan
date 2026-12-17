const test = require('node:test');
const assert = require('node:assert');
const { computeKundli, toUtc } = require('../src/kundli');
const { searchPlaces } = require('../src/places');

test('India time is UTC+5:30', () => {
  assert.equal(toUtc(1990, 8, 15, 10, 30, 'Asia/Kolkata').toISOString(), '1990-08-15T05:00:00.000Z');
});

test('birth chart basics', () => {
  const k = computeKundli({ year: 1990, month: 8, day: 15, hour: 10, minute: 30, lat: 22.5726, lon: 88.3639 });
  assert.equal(k.timezone, 'Asia/Kolkata');
  assert.equal(k.planets.length, 9);
  assert.equal(k.planets[0].sign, 3, 'mid August sidereal Sun is in Cancer');
  assert.equal(Math.abs(k.planets[7].longitude - k.planets[8].longitude).toFixed(2), '180.00');
  assert.equal(k.dashas.length, 9);
  assert.ok(k.dashas[0].from < k.dashas[0].to);
});

test('place search', () => {
  const [first] = searchPlaces('kolk');
  assert.equal(first.name, 'Kolkata');
  assert.deepEqual(searchPlaces('ko'), []);
});
