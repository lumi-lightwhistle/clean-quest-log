// Box extraction (PLAN.md 4.2, M0). Run in the Browser pane on the mock served by tools/devserver.py:
//   open http://localhost:8766/#heroic-gilded, then  await import('/cql/extract_boxes.js?' + Date.now())
// It measures every drawn element of the window in window units for four states and posts the result to
// tools/mock-boxes.json. States are set explicitly (no reliance on the page's 700 ms drawer timer); each state waits
// until the drawer has the expected geometry and every finite animation has finished, with a 3 s limit that fails
// loudly naming the state.
const W = 836;
const ui = document.getElementById('ui'), win = document.getElementById('win');
const frame = () => new Promise(r => requestAnimationFrame(() => r()));

function unit() {
  const r = win.getBoundingClientRect();
  return { ox: r.left, oy: r.top, s: r.width / W };
}
function box(el, u) {
  const r = el.getBoundingClientRect();
  return { x: +((r.left - u.ox) / u.s).toFixed(2), y: +((r.top - u.oy) / u.s).toFixed(2),
           w: +(r.width / u.s).toFixed(2), h: +(r.height / u.s).toFixed(2) };
}
function key(el) {
  const parts = [];
  for (let e = el; e && e !== ui; e = e.parentElement) {
    let p = e.tagName.toLowerCase();
    if (e.id) p += '#' + e.id;
    else {
      if (e.classList.length) p += '.' + [...e.classList].join('.');
      const sib = e.parentElement ? [...e.parentElement.children].filter(x => x.tagName === e.tagName) : [];
      if (sib.length > 1) p += ':' + sib.indexOf(e);
    }
    parts.unshift(p);
    if (e.id) break;
  }
  return parts.join('>');
}
function ownText(el) {
  let t = '';
  for (const n of el.childNodes) if (n.nodeType === 3) t += n.textContent;
  return t.replace(/\s+/g, ' ').trim();
}
function measure() {
  const u = unit(), out = {};
  for (const el of ui.querySelectorAll('*')) {
    if (el.closest('.kz') || el.closest('.tip') || el.closest('.reopen')) continue;
    if (!el.getClientRects().length) continue;
    const cs = getComputedStyle(el);
    if (cs.display === 'none' || cs.visibility === 'hidden') continue;
    const b = box(el, u), t = ownText(el);
    if (t) { b.text = t.slice(0, 80); b.font = parseFloat(cs.fontSize); b.lh = cs.lineHeight; }
    out[key(el)] = b;
  }
  return out;
}
async function settle(name, wantOpen) {
  const t0 = performance.now(), dr = document.getElementById('dr');
  for (;;) {
    await frame();
    const u = unit(), x = (dr.getBoundingClientRect().left - u.ox) / u.s;
    const geomOK = wantOpen ? Math.abs(x - 824) < 0.05 : Math.abs(x - 574) < 0.05;
    const busy = document.getAnimations().filter(a => {
      const it = a.effect && a.effect.getTiming().iterations;
      return it !== Infinity && a.playState === 'running';
    });
    if (geomOK && !busy.length) return;
    if (performance.now() - t0 > 3000) throw new Error(`state ${name}: drawer at ${x.toFixed(2)} (want ${wantOpen ? 824 : 574}), ${busy.length} animations running`);
  }
}
const zonesOpen = () => [...document.querySelectorAll('#ls .zh.on')].map(z => z.dataset.z);
const STATES = [
  { name: 'default', id: 6184, open: true },
  { name: 'progress', id: 92069, open: false },
  { name: 'nochain', id: 2741, open: false },
  { name: 'longchain', id: 3509, open: true },
];
await document.fonts.ready;
const result = { unitsPerWindow: W, states: {}, zoneState: zonesOpen() };
for (const st of STATES) {
  window.select(st.id);
  window.setDrawer(true);
  await settle(st.name, st.open);
  const ls = document.getElementById('ls'), ps = document.getElementById('ps');
  const s = { selected: st.id, listScroll: ls.scrollTop / unit().s * (unit().s), pageScroll: ps.scrollTop,
              zonesOpen: zonesOpen(), boxes: measure() };
  if (st.name === 'default') {
    document.getElementById('bAb').click();
    await frame(); await frame();
    const u = unit();
    s.popup = {};
    for (const el of [document.getElementById('pop'), ...document.querySelectorAll('#pop *')]) s.popup[key(el)] = box(el, u);
    document.getElementById('pno').click();
    await frame();
  }
  result.states[st.name] = s;
}
// back to the page's own default
window.select(6184);
const res = await fetch('/save/mock-boxes.json', { method: 'POST', body: JSON.stringify(result, null, 1) });
window.__extract = await res.text();
