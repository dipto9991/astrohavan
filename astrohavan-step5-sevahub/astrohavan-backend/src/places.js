// Birth place search. City data: GeoNames (CC BY 4.0) via all-the-cities.
let cities;

function searchPlaces(query) {
  const q = String(query || '').trim().toLowerCase();
  if (q.length < 3 || q.length > 50) return [];
  cities ??= [...require('all-the-cities')].sort(
    (a, b) => (b.country === 'IN') - (a.country === 'IN') || b.population - a.population);
  const found = [];
  for (const c of cities) {
    if (!c.name.toLowerCase().startsWith(q)) continue;
    const [lon, lat] = c.loc.coordinates;
    found.push({ name: c.name, country: c.country, lat, lon });
    if (found.length === 15) break;
  }
  return found;
}

module.exports = { searchPlaces };
