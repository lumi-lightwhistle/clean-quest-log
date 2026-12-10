// Rasterises the mock's own SVG art (the --a-* custom properties, the tracked check and the tab chevron) at 4x the
// size of the TGA each becomes, stretched to fill it (the game draws it back at the mock's size, which undoes the
// stretch). Run in the Browser pane on the mock served by tools/devserver.py:
//   await import('/cql/rasterise_svgs.js?' + Date.now())
// Each PNG is posted to tools/art-src/<name>.png; tools/make_art.py turns them into Media/*.tga.
const ART = [
  // name, source, TGA width, TGA height
  ['cap', '--a-cap', 32, 32],
  ['knot', '--a-knot', 64, 16],
  ['end', '--a-end', 16, 16],
  ['seal', '--a-seal', 64, 64],
  ['corner', '--a-corner', 32, 32],
  ['gknot', '--a-gknot', 64, 16],
  ['link', '--a-link', 32, 32],
  ['ring', '--a-ring', 16, 16],
  ['dungeon', '--a-dungeon', 32, 32],
  ['pvp', '--a-pvp', 32, 32],
  ['check', 'svg.tk', 16, 16],
  ['chevron', '#dtab svg', 16, 16],
];
const SS = 4;
function svgText(src) {
  if (src.startsWith('--')) {
    const v = getComputedStyle(document.documentElement).getPropertyValue(src).trim();
    const m = v.match(/^url\("data:image\/svg\+xml,(.*)"\)$/s);
    if (!m) throw new Error('no data url in ' + src);
    return decodeURIComponent(m[1]);
  }
  const el = document.querySelector(src);
  if (!el) throw new Error('no element ' + src);
  let t = el.outerHTML;
  if (!/xmlns=/.test(t)) t = t.replace('<svg', '<svg xmlns="http://www.w3.org/2000/svg"');
  return t.replace(/\sclass="[^"]*"/, '').replace(/\saria-[a-z]+="[^"]*"/g, '');
}
function stretch(text, w, h) {
  return text.replace(/<svg([^>]*)>/, (all, attrs) => {
    attrs = attrs.replace(/\s(width|height|preserveAspectRatio)="[^"]*"/g, '');
    return `<svg${attrs} width="${w}" height="${h}" preserveAspectRatio="none">`;
  });
}
const saved = [];
for (const [name, src, w, h] of ART) {
  const W = w * SS, H = h * SS;
  const img = new Image();
  img.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(stretch(svgText(src), W, H));
  await img.decode();
  const c = document.createElement('canvas');
  c.width = W; c.height = H;
  const g = c.getContext('2d');
  g.clearRect(0, 0, W, H);
  g.drawImage(img, 0, 0, W, H);
  const blob = await new Promise(r => c.toBlob(r, 'image/png'));
  const res = await fetch(`/save/art-src/${name}.png`, { method: 'POST', body: blob });
  saved.push(name + ':' + res.status);
}
window.__raster = saved.join(' ');
