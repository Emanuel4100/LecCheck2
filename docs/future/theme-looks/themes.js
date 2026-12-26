// The proposed looks. bg: the page; card; ink: text; ac: accent; on: text on it.
const ThemeLooks = (() => {
  const T = [
    { id: 'paper', name: 'Paper', desc: 'A clean notebook page and blue pen ink. At night, a dark blue-gray desk.', light: ['#fbfaf5', '#eeece2', '#1b1d26', '#2447c8', '#ffffff'], dark: ['#15171e', '#21242e', '#eceef5', '#a3b6ff', '#0d1a52'] },
    { id: 'lagoon', name: 'Lagoon', desc: 'Shallow turquoise water by day, the deep sea at night.', light: ['#d9eff0', '#f3fbfb', '#08292e', '#00636e', '#ffffff'], dark: ['#04212a', '#0b323d', '#def3f5', '#5fd8dc', '#00363b'] },
    { id: 'forest', name: 'Forest', desc: 'Pale moss with a deep pine accent. At night, a walk under the trees.', light: ['#e0ead6', '#f6faf0', '#17261a', '#28623a', '#ffffff'], dark: ['#0e1d13', '#1a2f20', '#e3f0e2', '#93d69c', '#083817'] },
    { id: 'negev', name: 'Negev', desc: 'Desert sand and burnt ochre. At night, warm dark stone.', light: ['#f0dfc0', '#fbf3e2', '#33230f', '#84480a', '#ffffff'], dark: ['#231a0f', '#35291a', '#f7ead4', '#efbd68', '#432c00'] },
    { id: 'sunset', name: 'Sunset', desc: 'Peach sky and a red-orange sun. At night, dark wine and coral.', light: ['#ffdfd0', '#fff6f1', '#3a1512', '#b0341a', '#ffffff'], dark: ['#2b0f16', '#421c23', '#ffe6df', '#ff9f80', '#541400'] },
    { id: 'blossom', name: 'Blossom', desc: 'Almond-blossom pink with a raspberry accent. At night, dark berries.', light: ['#fbdde7', '#fff5f8', '#3a1024', '#a32459', '#ffffff'], dark: ['#270f1e', '#3c1c30', '#fde4ee', '#ff9dc4', '#5a0a32'] },
    { id: 'grape', name: 'Grape', desc: 'Soft lavender with a strong violet accent. At night, deep purple.', light: ['#e5dcfa', '#f8f5ff', '#21153f', '#5a35b4', '#ffffff'], dark: ['#180f30', '#291e49', '#ece5ff', '#bda5ff', '#2d0f70'] },
    { id: 'graphite', name: 'Graphite', desc: 'No color at all, so only your courses stand out.', light: ['#e6e6e8', '#fafafa', '#18181a', '#2a2a2d', '#ffffff'], dark: ['#161618', '#262629', '#f0f0f2', '#e4e4e7', '#1c1c1f'] },
  ];
  const mix = (a, b, p) => '#' + [1, 3, 5].map(i => Math.round(parseInt(a.slice(i, i + 2), 16) * p + parseInt(b.slice(i, i + 2), 16) * (1 - p)).toString(16).padStart(2, '0')).join('');
  // Pure black: a black page, with cards that keep a darker tint of the look.
  const look = (id, mode) => {
    const t = T.find(x => x.id === id), l = mode === 'light';
    let [bg, card, ink, ac, on] = l ? t.light : t.dark;
    if (mode === 'black') { bg = '#000000'; card = mix(card, bg, 0.68); }
    return { bg, card, ink, ac, on, sub: mix(ink, bg, 0.74), hi: mix(ink, card, 0.1), sel: mix(ac, card, l ? 0.2 : 0.28), bar: mode === 'black' ? mix(card, bg, 0.7) : mix(ink, bg, 0.05), line: mix(ink, bg, 0.16), good: l ? '#17683a' : '#83dba0', bad: l ? '#ad1f2b' : '#ffa19c', seen: l ? '#0e5d85' : '#86cff2' };
  };
  return { T, look };
})();
if (typeof module !== 'undefined') module.exports = ThemeLooks;
