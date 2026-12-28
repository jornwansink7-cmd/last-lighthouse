// The charts of Defense and Story: one sea with the colour of every place around it, and the places (the
// pictures of maps.js and story_maps.js) apart on a sheet of 4 x 4, so the game can make one bigger or darker.
const CELL = 120, COLUMNS = 4; // like UiImages.places
function voyage(list) {
  const looks = list.map((place, i) => place(R(i * 7919 + 97)));
  const defs = chart(0, list).match(/<defs>[\s\S]*?<\/defs>/)[0];
  const glow = route(list.length).map(([x, y], k) => `<ellipse cx="${x}" cy="${y}" rx="66" ry="60" fill="${looks[k].bg[0]}" opacity=".95" filter="url(#b2)"/>`).join('');
  const sea = `<svg width="${W}" height="${H}" style="position:absolute;left:0;top:0">${defs}<defs><linearGradient id="sea" x1="0" y1="0" x2=".4" y2="1"><stop stop-color="#2b7f9a"/><stop offset="1" stop-color="#0d3350"/></linearGradient></defs><rect width="${W}" height="${H}" fill="url(#sea)"/>${glow}${ripples(R(5), 46, '#d8fbff', .35)}</svg>`;
  const places = looks.map((look, k) => `<svg x="${k % COLUMNS * CELL}" y="${Math.floor(k / COLUMNS) * CELL}" width="${CELL}" height="${CELL}" viewBox="-66 -69 132 132">${look.node(k, false)}</svg>`).join('');
  return sea + `<svg width="${CELL * COLUMNS}" height="${CELL * COLUMNS}" style="position:absolute;left:${W}px;top:0">${defs}${places}</svg>`;
}
