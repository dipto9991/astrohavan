// Vedic (sidereal, Lahiri) birth chart, computed on our own server. No paid API.
const A = require('astronomy-engine');
const tzLookup = require('tz-lookup');

const PLANETS = ['Sun', 'Moon', 'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn'];
// Vimshottari dasha order and years, starting from Ashwini.
const DASHA = [['Ketu', 7], ['Venus', 20], ['Sun', 6], ['Moon', 10], ['Mars', 7],
  ['Rahu', 18], ['Jupiter', 16], ['Saturn', 19], ['Mercury', 17]];
const RAD = Math.PI / 180;
const norm = (d) => ((d % 360) + 360) % 360;
const YEAR = 365.25 * 24 * 3600 * 1000;

/** Local clock time in a time zone to a UTC Date (handles historical offsets). */
function toUtc(y, mo, d, h, mi, zone) {
  const format = new Intl.DateTimeFormat('en-US', {
    timeZone: zone, hourCycle: 'h23', year: 'numeric', month: 'numeric',
    day: 'numeric', hour: 'numeric', minute: 'numeric', second: 'numeric',
  });
  const wall = Date.UTC(y, mo - 1, d, h, mi);
  const offset = (at) => {
    const p = Object.fromEntries(format.formatToParts(at).map((x) => [x.type, Number(x.value)]));
    return Date.UTC(p.year, p.month - 1, p.day, p.hour, p.minute, p.second) - at;
  };
  const first = wall - offset(wall);
  return new Date(wall - offset(first));
}

function frame(time) {
  const T = time.tt / 36525;
  const node = norm(125.0445479 - 1934.1362891 * T + 0.0020754 * T * T);
  const sunLong = 280.4665 + 36000.7698 * T;
  const nutation = (-17.2 * Math.sin(node * RAD) - 1.32 * Math.sin(2 * sunLong * RAD)) / 3600;
  const ayanamsa = 23.857092 + (5028.796195 * T + 1.1054348 * T * T) / 3600;
  const obliquity = 23.4392911 - 0.0130042 * T + 0.00256 * Math.cos(node * RAD);
  return { node, nutation, ayanamsa, obliquity };
}

function sidereal(body, time) {
  const tropical = A.Ecliptic(A.GeoVector(A.Body[body], time, true)).elon;
  const f = frame(time);
  return norm(tropical - f.ayanamsa - f.nutation);
}

function describe(longitude, lagnaSign) {
  const sign = Math.floor(longitude / 30);
  const star = longitude / (360 / 27);
  return {
    longitude: Math.round(longitude * 10000) / 10000,
    sign,
    degree: Math.round((longitude % 30) * 100) / 100,
    nakshatra: Math.floor(star),
    pada: Math.floor((star % 1) * 4) + 1,
    house: ((sign - lagnaSign + 12) % 12) + 1,
  };
}

function computeKundli({ year, month, day, hour, minute, lat, lon }) {
  const zone = tzLookup(lat, lon);
  const utc = toUtc(year, month, day, hour, minute, zone);
  const time = A.MakeTime(utc);
  const f = frame(time);

  const ramc = norm(A.SiderealTime(time) * 15 + lon) * RAD;
  const e = f.obliquity * RAD;
  const asc = Math.atan2(Math.cos(ramc), -(Math.sin(ramc) * Math.cos(e) + Math.tan(lat * RAD) * Math.sin(e))) / RAD;
  const ascendant = norm(asc - f.ayanamsa - f.nutation);
  const lagnaSign = Math.floor(ascendant / 30);

  const later = time.AddDays(1 / 24);
  const planets = PLANETS.map((name) => {
    const now = sidereal(name, time);
    const moved = norm(sidereal(name, later) - now);
    return { name, retrograde: moved > 180, ...describe(now, lagnaSign) };
  });
  const rahu = norm(f.node - f.ayanamsa);
  planets.push({ name: 'Rahu', retrograde: true, ...describe(rahu, lagnaSign) });
  planets.push({ name: 'Ketu', retrograde: true, ...describe(norm(rahu + 180), lagnaSign) });

  const moon = planets[1];
  const star = moon.longitude / (360 / 27);
  let index = Math.floor(star) % 9;
  let start = utc.getTime() - (star % 1) * DASHA[index][1] * YEAR;
  const dashas = [];
  for (let i = 0; i < 9; i++, index = (index + 1) % 9) {
    const [lord, years] = DASHA[index];
    const end = start + years * YEAR;
    dashas.push({ lord, from: new Date(Math.max(start, utc.getTime())).toISOString(), to: new Date(end).toISOString() });
    start = end;
  }

  const mars = planets[2];
  return {
    timezone: zone,
    utc: utc.toISOString(),
    ayanamsa: Math.round(f.ayanamsa * 10000) / 10000,
    ascendant: describe(ascendant, lagnaSign),
    planets,
    dashas,
    manglik: [1, 4, 7, 8, 12].includes(mars.house),
  };
}

module.exports = { computeKundli, toUtc };
