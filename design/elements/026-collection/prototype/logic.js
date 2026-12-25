<script type="text/x-dc" data-dc-script data-props='{"start":{"editor":"enum","options":["home","cat","pieces","squares","bytype","sold","groups","chart","gain","piece","edit","value","marksold","soldpiece","review","log","report","settings","search","add","several","addwish","wishlist","wish","bought","logprice","plans","plan","pick","newplan","empty"],"default":"home"},"mode":{"editor":"enum","options":["light","dark"],"default":"light"},"$preview":{"width":390,"height":844}}'>
const LABEL = ['Ready to sell', 'Leaning sell', 'On the fence', 'Keeping', 'Never selling'];
const COND = ['Fair', 'Good', 'Very good', 'Excellent', 'Mint'];
const LV = ['Someday', 'Soon', 'Next'];
const SETN = { Photo: 'Photography', Music: 'Music', Audio: 'Audio' };
const CATS = ['Photo', 'Music', 'Audio'];
const DEFGLYPH = { Photo: 'range', Music: 'strat', Audio: 'hifi' };
const FEES = { ebay: ['eBay', 0.13, 25], reverb: ['Reverb', 0.08, 30], local: ['In person', 0, 0], other: ['Elsewhere', 0, 0] };
const INCL = { cam: ['Original box', 'Body cap', 'Strap', 'Battery', 'Charger', 'Manual'], lens: ['Original box', 'Front cap', 'Rear cap', 'Hood', 'Pouch'], gtr: ['Hard case', 'Gig bag', 'Tremolo arm', 'Paperwork'], amp: ['Original box', 'Footswitch', 'Power cord', 'Manual'], tripod: ['Original box', 'Bag', 'Tools'], head: ['Original box', 'Pouch', 'Tools'], turntable: ['Original box', 'Dust cover', 'Headshell', 'Manual'], mic: ['Original box', 'Shock mount', 'Case'], bag: ['Rain cover', 'Strap'] };
const KINDOF = { range: 'cam', slr: 'cam', compact: 'cam', lespaul: 'gtr', strat: 'gtr', pedal: 'amp', hifi: 'amp', clamp: 'head' };
const DATA = () => ({
groups: {
Photo: [{ id: 'lm', name: 'Leica M', mount: 'Leica M' }, { id: 'nf', name: 'Nikon F', mount: 'Nikon F' }, { id: 'cp', name: 'Compacts' }, { id: 'sup', name: 'Support' }],
Music: [{ id: 'gig', name: 'Gigging rig' }, { id: 'ath', name: 'At home' }],
Audio: [{ id: 'liv', name: 'Living room' }, { id: 'stu', name: 'Home studio' }]
},
pieces: [
{ id: 'lux', brand: 'Leica', model: 'Summilux 50mm f/1.4', cat: 'Photo', sub: 'Lenses', mount: 'Leica M', group: 'lm', year: 2019, paid: 2900, bought: 24, hist: [[24, 2900], [10, 3100], [2, 3200]], keep: 5, glyph: 'lens', cond: 5, serial: '4012877', from: 'Leica Store', incl: ['Original box', 'Front cap', 'Rear cap', 'Hood'] },
{ id: 'm6', brand: 'Leica', model: 'M6', cat: 'Photo', sub: 'Cameras', mount: 'Leica M', group: 'lm', year: 1986, paid: 2222, bought: 89, hist: [[30, 2300], [14, 2400], [2, 2500]], keep: 3, glyph: 'range', cond: 4, serial: '1712345', from: 'eBay', notes: 'Meter serviced in 2023. Small mark by the rewind lever.', incl: ['Body cap', 'Strap'] },
{ id: 'x100', brand: 'Fujifilm', model: 'X100V', cat: 'Photo', sub: 'Cameras', mount: 'Fixed lens', group: 'cp', year: 2020, paid: 1399, bought: 80, hist: [[36, 1600], [18, 1500], [7, 1450]], keep: 5, glyph: 'compact', cond: 5, serial: '0SA12345', from: 'Camera shop', incl: ['Original box', 'Battery', 'Charger', 'Strap', 'Manual'] },
{ id: 'gitzo', brand: 'Gitzo', model: 'GT2545T Traveler', cat: 'Photo', sub: 'Tripods', group: 'sup', year: 2021, paid: 899, bought: 30, hist: [[20, 800], [11, 620]], keep: 4, glyph: 'tripod', cond: 3, serial: 'GT2545T-88', from: 'Camera shop', incl: ['Bag', 'Tools'] },
{ id: 'f3', brand: 'Nikon', model: 'F3', cat: 'Photo', sub: 'Cameras', mount: 'Nikon F', group: 'nf', year: 1982, paid: 300, bought: 40, hist: [[40, 300], [3, 420]], keep: 2, glyph: 'slr', cond: 3, serial: '1490233', from: 'In person', incl: ['Body cap'] },
{ id: 'bh40', brand: 'RRS', model: 'BH-40 ball head', cat: 'Photo', sub: 'Heads', group: 'sup', year: 2021, paid: 455, bought: 30, hist: [[11, 380]], keep: 4, glyph: 'head', cond: 4, serial: 'BH40-2210', from: 'RRS', incl: ['Original box', 'Pouch'] },
{ id: 'n105', brand: 'Nikon', model: '105mm f/2.5', cat: 'Photo', sub: 'Lenses', mount: 'Nikon F', group: 'nf', year: 1981, paid: 240, bought: 115, hist: [[50, 280], [14, 310]], keep: 4, glyph: 'lens', cond: 4, serial: '771234', from: 'eBay', incl: ['Rear cap'] },
{ id: 'n50', brand: 'Nikon', model: '50mm f/1.4 AI-S', cat: 'Photo', sub: 'Lenses', mount: 'Nikon F', group: 'nf', year: 1984, paid: 150, bought: 40, hist: [[20, 170], [9, 180]], keep: 1, glyph: 'lens', cond: 2, serial: '5311902', from: 'In person', incl: [] },
{ id: 'bag', brand: 'Peak Design', model: 'Everyday 20L', cat: 'Photo', sub: 'Bags', group: null, year: 2022, paid: 280, bought: 18, hist: [[8, 160]], keep: 2, glyph: 'bag', cond: 2, serial: 'BEDB-20', from: 'Peak Design', incl: ['Strap'] },
{ id: 'clamp', brand: 'RRS', model: 'B2-AS II clamp', cat: 'Photo', sub: 'Clamps', group: 'sup', year: 2021, paid: 135, bought: 30, hist: [[20, 110]], keep: 3, glyph: 'clamp', cond: 3, serial: '', from: 'RRS', incl: [] },
{ id: 'lp', brand: 'Gibson', model: 'Les Paul Studio', cat: 'Music', sub: 'Guitars', group: 'gig', year: 2020, paid: 1500, bought: 45, hist: [[20, 1550], [3, 1650]], keep: 4, glyph: 'lespaul', cond: 4, serial: '220110345', from: 'Reverb', incl: ['Hard case', 'Paperwork'] },
{ id: 'bj', brand: 'Fender', model: 'Blues Junior IV', cat: 'Music', sub: 'Amps', group: 'gig', year: 2018, paid: 690, bought: 100, hist: [[40, 600], [8, 540]], keep: 2, glyph: 'amp', cond: 2, serial: 'B-123456', from: 'Guitar shop', incl: ['Footswitch', 'Power cord'] },
{ id: 'sq', brand: 'Squier', model: 'Classic Vibe 50s', cat: 'Music', sub: 'Guitars', group: 'ath', year: 2020, paid: 420, bought: 71, hist: [[12, 400], [4, 380]], keep: 1, glyph: 'strat', cond: 3, serial: 'ICS2001234', from: 'Guitar shop', incl: [] },
{ id: 'sl', brand: 'Technics', model: 'SL-1200 MK2', cat: 'Audio', sub: 'Turntables', group: 'liv', year: 1989, paid: 850, bought: 68, hist: [[24, 1000], [10, 1100], [1, 1200]], keep: 3, glyph: 'turntable', cond: 3, serial: 'GE7JH01234', from: 'In person', incl: ['Dust cover', 'Headshell'] },
{ id: 'nt1', brand: 'Rode', model: 'NT1-A', cat: 'Audio', sub: 'Microphones', group: 'stu', year: 2018, paid: 229, bought: 94, hist: [[22, 160], [9, 140]], keep: 2, glyph: 'mic', cond: 2, serial: 'NT1A-55121', from: 'eBay', incl: ['Shock mount', 'Case'] }
],
sold: [
{ id: 's1', brand: 'Martin', model: 'D-18', cat: 'Music', glyph: 'lespaul', paid: 1400, bought: 60, hist: [[30, 1500], [12, 1600]], soldAt: 2, sold: 1645, cost: 192, via: 'Reverb' },
{ id: 's2', brand: 'Fujifilm', model: 'X-T3', cat: 'Photo', glyph: 'slr', paid: 1100, bought: 50, hist: [[20, 900]], soldAt: 6, sold: 780, cost: 128, via: 'eBay' },
{ id: 's3', brand: 'Audio-Technica', model: 'AT-LP120', cat: 'Audio', glyph: 'turntable', paid: 300, bought: 48, hist: [[20, 220]], soldAt: 7, sold: 190, cost: 0, via: 'In person' },
{ id: 's4', brand: 'Boss', model: 'DD-7 delay', cat: 'Music', glyph: 'pedal', paid: 150, bought: 50, hist: [[20, 110]], soldAt: 8, sold: 95, cost: 18, via: 'Reverb' },
{ id: 's5', brand: 'Canon', model: 'AE-1 Program', cat: 'Photo', glyph: 'slr', paid: 180, bought: 40, hist: [[30, 220]], soldAt: 9, sold: 260, cost: 0, via: 'In person' },
{ id: 's6', brand: 'Manfrotto', model: '190 tripod', cat: 'Photo', glyph: 'tripod', paid: 160, bought: 70, hist: [[30, 110]], soldAt: 11, sold: 90, cost: 0, via: 'In person' },
{ id: 's7', brand: 'Nikon', model: '28mm f/2.8 AI-S', cat: 'Photo', glyph: 'lens', paid: 150, bought: 60, hist: [[25, 200]], soldAt: 13, sold: 240, cost: 46, via: 'eBay' }
],
wishes: [
{ id: 'w35', brand: 'Leica', model: 'Summicron 35mm f/2', cat: 'Photo', group: 'lm', glyph: 'lens', level: 3, target: 2400, seen: [[5, 2650, 'eBay'], [3, 2500, 'Local shop'], [1, 2450, 'eBay']], notes: 'Version IV if I can find one in good shape. Would pair with the M6 for street.' },
{ id: 'wjm', brand: 'Fender', model: 'American Jazzmaster', cat: 'Music', group: 'gig', glyph: 'strat', level: 2, target: 1300, seen: [[4, 1450, 'eBay'], [1, 1350, 'Guitar Center']], notes: 'Sunburst, rosewood board.' },
{ id: 'wmc', brand: 'McIntosh', model: 'MA252', cat: 'Audio', group: 'liv', glyph: 'hifi', level: 1, target: 3500, seen: [[6, 3600, 'Dealer']], notes: 'Would replace the receiver in the living room.' },
{ id: 'wtvc', brand: 'RRS', model: 'TVC-24L tripod', cat: 'Photo', group: 'sup', glyph: 'tripod', level: 1, target: 1100, seen: [[2, 1150, 'eBay']], notes: 'Only if the Gitzo goes. Taller for landscape work.' },
{ id: 'wbs', brand: 'Strymon', model: 'BigSky', cat: 'Music', group: 'gig', glyph: 'pedal', level: 1, target: 400, seen: [], notes: 'For the gigging board.' }
],
got: [],
plans: [{ id: 'p35', wid: 'w35', name: 'Leica Summicron 35mm f/2', goal: 2400, picks: ['f3', 'n50', 'bag'] }, { id: 'pjm', wid: 'wjm', name: 'Fender American Jazzmaster', goal: 1300, picks: ['sq', 'bj'] }],
log: [
{ t: 'Made a shelf called Support, with 3 pieces', w: 'December 2026' },
{ t: 'Valued the Technics SL-1200 MK2 at $1,200', w: 'November 2026' },
{ t: 'Logged $2,450 for a Summicron 35mm f/2, seen on eBay', w: 'November 2026' },
{ t: 'Valued the Leica M6 at $2,500', w: 'October 2026' },
{ t: 'Sold the Martin D-18 for $1,645 on Reverb, kept $1,453', w: 'October 2026' },
{ t: 'Valued the Gibson Les Paul Studio at $1,650', w: 'September 2026' }
]
});
class Component extends DCLogic {
boot() {
if (this._boot) return this._boot;
const D = DATA(); const s = this.props.start || 'home';
const H = { s: 'home' }, C = (k) => ({ s: 'cat', k: k });
const N = {
home: [H], cat: [H, C('Photo')], pieces: [H, C('Photo')], squares: [H, C('Photo')], bytype: [H, C('Music')], sold: [H, C('Photo')], groups: [H, C('Photo'), { s: 'groups', k: 'Photo' }],
chart: [H, { s: 'chart', k: 'all' }], gain: [H, { s: 'chart', k: 'all' }], piece: [H, C('Photo'), { s: 'piece', id: 'm6' }], edit: [H, C('Photo'), { s: 'piece', id: 'm6' }], value: [H, C('Photo'), { s: 'piece', id: 'm6' }], marksold: [H, C('Photo'), { s: 'piece', id: 'f3' }], soldpiece: [H, C('Photo'), { s: 'soldp', id: 's2' }],
review: [H, { s: 'review' }], log: [H, { s: 'log' }], report: [H, { s: 'report' }], settings: [H, { s: 'settings' }], search: [H], add: [H], several: [H], addwish: [{ s: 'wishes' }],
wishlist: [{ s: 'wishes' }], wish: [{ s: 'wishes' }, { s: 'wish', id: 'w35' }], bought: [{ s: 'wishes' }, { s: 'wish', id: 'w35' }], logprice: [{ s: 'wishes' }, { s: 'wish', id: 'w35' }],
plans: [{ s: 'plans' }], plan: [{ s: 'plans' }, { s: 'plan', id: 'p35' }], pick: [{ s: 'plans' }, { s: 'plan', id: 'p35' }, { s: 'pick', id: 'p35' }], newplan: [{ s: 'plans' }], empty: [H]
};
const o = Object.assign({}, D, { nav: N[s] || [H], sheet: null, menu: false, toast: null, range: '3Y', cmode: s === 'gain' ? 'gain' : 'value', mk: '', scrub: null, showMk: true, how: false, catTab: {}, orgBy: {}, viewBy: {}, col: {}, look: null, searching: s === 'search', q: s === 'search' ? 'nikon' : '', scope: 'all', rv: null, delAsk: null, pickAll: false, vd: null, exported: false, noSug: false, csv: '' });
if (s === 'pieces' || s === 'squares') { o.catTab = { Photo: 'pieces' }; o.viewBy = { Photo: s === 'pieces' ? 'list' : 'squares' }; }
if (s === 'bytype') { o.catTab = { Music: 'pieces' }; o.orgBy = { Music: 'keep' }; }
if (s === 'sold') o.catTab = { Photo: 'sold' };
if (s === 'empty') { o.pieces = []; o.sold = []; o.wishes = []; o.plans = []; o.log = []; }
const SH = { value: { k: 'value', id: 'm6' }, marksold: { k: 'sold', id: 'f3' }, edit: { k: 'edit', id: 'm6' }, add: { k: 'add', mode: 'one' }, several: { k: 'add', mode: 'several', rows: [{ n: 'Nikon 28mm f/2.8', p: 240 }, { n: 'Nikon 35mm f/1.4', p: 520 }] }, addwish: { k: 'add', mode: 'wish' }, bought: { k: 'bought', id: 'w35' }, logprice: { k: 'price', id: 'w35' }, newplan: { k: 'newplan' } };
if (SH[s]) o.sheet = SH[s];
return (this._boot = o);
}
componentDidUpdate() { this.settle(); }
componentWillUnmount() { clearTimeout(this._tt); }
settle() {
const st = Object.assign({}, this.boot(), this.state || {}); const n = st.nav; const key = n.map((x) => x.s + (x.k || '') + (x.id || '')).join('/');
if (this._nk === undefined) this._nk = this._boot.nav.map((x) => x.s + (x.k || '') + (x.id || '')).join('/');
if (key !== this._nk && this._sc) { this._nk = key; const y = (this._pos || {})[key]; this._sc.scrollTop = this._back && y ? y : 0; this.mark(); }
}
mark() { const e = this._sc; if (e && e.parentNode) e.parentNode.classList.toggle('scrolled', e.scrollTop > 62); }
renderVals() {
const st = Object.assign({}, this.boot(), this.state || {});
const set = (o) => this.setState(o);
const self = this;
const fmt = (n) => (n < 0 ? '−' : '') + '$' + Math.abs(Math.round(n)).toLocaleString('en-US');
const signed = (n) => (n >= 0 ? '+' : '−') + '$' + Math.abs(Math.round(n)).toLocaleString('en-US');
const num = (s) => parseInt(String(s).replace(/[^0-9]/g, ''), 10) || 0;
const val = (e) => (e && e.target ? e.target.value : '');
const plural = (n, w) => n + ' ' + w + (n === 1 ? '' : (w.endsWith('sh') ? 'es' : 's'));
const sumV = (l) => l.reduce((a, b) => a + b.value, 0);
const cc = (n) => (n >= 0 ? 'up' : 'down');
const pad = (n) => (n < 10 ? '0' : '') + n;
const seg = (list, cur, pick) => list.map((o) => ({ label: o[1], cls: o[0] === cur ? 'on' : '', sel: o[0] === cur, pick: () => pick(o[0]) }));
const ebay = (q, sold) => 'https://www.ebay.com/sch/i.html?_nkw=' + encodeURIComponent(q) + (sold ? '&LH_Sold=1&LH_Complete=1' : '');
const MON = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const monthL = (t) => { const i = 11 - Math.round(t); return MON[((i % 12) + 12) % 12] + ' ' + (2026 + Math.floor(i / 12)); };
const monthS = (t) => { const p = monthL(t).split(' '); return p[0].slice(0, 3) + ' ' + p[1]; };
const agoL = (m) => (m < 1 ? 'today' : (m === 1 ? '1 month ago' : (m < 24 ? m + ' months ago' : Math.floor(m / 12) + ' years ago')));
const agoS = (m) => (m < 1 ? 'today' : m + ' mo ago');

// ---------- navigation
const nav = st.nav, top = nav[nav.length - 1], prev = nav[nav.length - 2];
const save = () => { if (self._sc) { self._pos = self._pos || {}; self._pos[nav.map((x) => x.s + (x.k || '') + (x.id || '')).join('/')] = self._sc.scrollTop; } };
const clean = { menu: false, mk: '', scrub: null, vd: null, searching: false, delAsk: null };
const go = (s, p, extra) => { save(); self._back = false; set(Object.assign({}, clean, { nav: nav.concat([Object.assign({ s: s }, p || {})]) }, extra || {})); };
const back = () => { self._back = true; set(Object.assign({}, clean, { nav: nav.length > 1 ? nav.slice(0, -1) : [{ s: 'home' }] })); };
const root = (n, extra) => { save(); self._back = false; set(Object.assign({}, clean, { nav: n }, extra || {})); };
const toast = (text, o) => { const snap = Object.assign({}, st, { toast: null, sheet: null, menu: false }); clearTimeout(self._tt); self._tt = setTimeout(() => self.setState({ toast: null }), 6000); set(Object.assign({}, clean, { sheet: null }, o, { toast: { text: text, undo: () => { clearTimeout(self._tt); self._back = true; self.setState(snap); } } })); };
const sheet = st.sheet;
const open = (k, o) => set({ sheet: Object.assign({ k: k }, o || {}), menu: false });
const ss = (o) => set({ sheet: Object.assign({}, sheet, o) });
const close = () => set({ sheet: null });
const logged = (t) => [{ t: t, w: 'December 2026' }].concat(st.log);
const step = (v) => (v < 200 ? 5 : (v < 1000 ? 25 : 50));
const amt = (v, on) => { const t = v ? v.toLocaleString('en-US') : ''; return { t: t, w: ((t || '0').replace(/,/g, '').length * 0.5 + (t.split(',').length - 1) * 0.24 + 0.08).toFixed(2) + 'em', on: (e) => on(num(val(e))), minus: () => on(Math.max(0, v - step(v - 1))), plus: () => on(v + step(v)) }; };

// ---------- derived pieces
const groupsFor = (k) => st.groups[k];
const deco = (r) => {
const last = r.hist.length ? r.hist[r.hist.length - 1] : [r.bought, r.paid];
const g = groupsFor(r.cat).find((x) => x.id === r.group);
const dl = last[1] - r.paid;
const name = (r.brand + ' ' + r.model).trim();
return Object.assign({}, r, { name: name, value: last[1], age: last[0], stale: last[0] >= 6, tile: 'tile t' + r.cat, setName: SETN[r.cat], condWord: COND[(r.cond || 3) - 1], keepWord: LABEL[(r.keep || 3) - 1],
groupId: g ? g.id : null, groupName: g ? g.name : 'Not in a group', groupMount: g ? g.mount : null, valueStr: fmt(last[1]), paidStr: fmt(r.paid), delta: dl, deltaStr: signed(dl), dc: cc(dl), pct: r.paid ? dl / r.paid * 100 : 0,
line: r.brand + ', ' + COND[(r.cond || 3) - 1].toLowerCase(), ageStr: agoS(last[0]), ageC: last[0] >= 6 ? 'old' : '', ebayNow: ebay(name, false), ebaySold: ebay(name, true), open: () => go('piece', { id: r.id }) });
};
const items = st.pieces.map(deco);
const solds = st.sold.map((r) => { const d = deco(r); const kept = r.sold - r.cost; const g = kept - r.paid; return Object.assign(d, { hist: r.hist.filter((h) => h[0] > r.soldAt).concat([[r.soldAt, r.sold]]), kept: kept, gain: g, gainStr: signed(g), gc: cc(g), soldStr: fmt(r.sold), keptStr: fmt(kept), whenStr: monthS(r.soldAt), line: 'Sold ' + monthS(r.soldAt) + (r.via === 'Trade' ? ', traded' : (r.via === 'In person' ? ', in person' : (r.via === 'Elsewhere' ? '' : ', ' + r.via))), open: () => go('soldp', { id: r.id }) }); }).sort((a, b) => a.soldAt - b.soldAt);
const find = (id) => items.find((x) => x.id === id);
const planOf = (id) => st.plans.find((p) => p.picks.indexOf(id) >= 0);
const updP = (id, o) => st.pieces.map((x) => (x.id === id ? Object.assign({}, x, o) : x));
const wishes = st.wishes.map((w) => { const g = groupsFor(w.cat).find((x) => x.id === w.group); const last = w.seen[w.seen.length - 1]; const name = (w.brand + ' ' + w.model).trim(); return Object.assign({}, w, { name: name, tile: 'tile want t' + w.cat, setName: SETN[w.cat], groupName: g ? g.name : SETN[w.cat], groupId: g ? g.id : null, lvl: LV[w.level - 1], targetStr: fmt(w.target), line: w.brand + ', for ' + (g ? g.name : SETN[w.cat]), seenStr: last ? 'seen ' + fmt(last[1]) : 'no prices yet', ebayNow: ebay(name, false), ebaySold: ebay(name, true), open: () => go('wish', { id: w.id }) }); });
const wsort = (a, b) => b.level - a.level || b.target - a.target;
const updW = (id, o) => st.wishes.map((x) => (x.id === id ? Object.assign({}, x, o) : x));

// ---------- value over time
const RM = { '1M': 1, '6M': 6, '1Y': 12, '3Y': 36, All: 116 };
const RW = { '1M': 'over the past month', '6M': 'over the past 6 months', '1Y': 'over the past year', '3Y': 'over the past 3 years', All: 'since you started' };
const M = RM[st.range];
const valI = (it, m) => {
if (m > it.bought + 1e-9) return 0;
if (it.soldAt !== undefined && m < it.soldAt - 1e-9) return 0;
const pts = [[it.bought, it.paid]].concat(it.hist.filter((h) => h[0] <= it.bought)).sort((a, b) => b[0] - a[0]);
let o = pts[0], n = null;
for (const q of pts) { if (q[0] >= m) o = q; else { n = q; break; } }
if (!n || o[0] === n[0]) return o[1];
return o[1] + (n[1] - o[1]) * (o[0] - m) / (o[0] - n[0]);
};
const chart = (list, key, W, H, isGain, detail) => {
const EPS = 1e-4, N = 90, evs = [];
list.forEach((it) => { if (it.bought < M) evs.push({ t: it.bought, kind: 'buy', it: it }); if (it.soldAt !== undefined && it.soldAt < M) evs.push({ t: it.soldAt, kind: 'sell', it: it }); });
const ms = new Set(); const r6 = (x) => +x.toFixed(6);
for (let k = 0; k <= N; k++) ms.add(r6(M - k * M / N));
evs.forEach((e) => [e.t + EPS, e.t, Math.max(0, e.t - EPS)].forEach((m) => { if (m <= M && m >= 0) ms.add(r6(m)); }));
const arr = Array.from(ms).sort((a, b) => b - a);
const valS = (m) => list.reduce((a, it) => a + valI(it, m), 0);
const gainS = (m) => list.reduce((a, it) => { const v = valI(it, m); if (v > 0) return a + v - it.paid; if (it.soldAt !== undefined && m < it.soldAt) return a + it.kept - it.paid; return a; }, 0);
const paidS = (m) => list.reduce((a, it) => a + (valI(it, m) > 0 ? it.paid : 0), 0);
const ser = isGain ? gainS : valS;
const ys = arr.map(ser), ps = isGain || !detail ? [] : arr.map(paidS);
let lo, hi;
if (isGain) { lo = Math.min.apply(null, ys.concat([0])); hi = Math.max.apply(null, ys.concat([0])); const p = (hi - lo) * 0.12 || 50; lo -= p; hi += p; }
else { const all = ys.concat(ps); lo = Math.min.apply(null, all); hi = Math.max.apply(null, all); const p = (hi - lo) * 0.14 || hi * 0.05 || 1; lo = Math.max(0, lo - p); hi += p; }
const T = detail ? 24 : 6, B = 8;
const X = (m) => (M - m) / M * (W - 10) + 3, Y = (v) => H - B - (v - lo) / ((hi - lo) || 1) * (H - B - T);
const pt = (i) => X(arr[i]).toFixed(1) + ',' + Y(ys[i]).toFixed(1);
const near = (a, b) => Math.abs(a - b) < 1e-6;
const jump = (a, b) => evs.some((e) => (e.kind === 'buy' ? near(a, r6(e.t + EPS)) && near(b, r6(e.t)) : near(a, r6(e.t)) && near(b, r6(Math.max(0, e.t - EPS)))));
const showMk = detail && st.showMk;
let lineD = 'M' + pt(0), stepD = '';
for (let i = 1; i < arr.length; i++) { if (showMk && !isGain && jump(arr[i - 1], arr[i])) { stepD += ' M' + pt(i - 1) + ' L' + pt(i); lineD += ' M' + pt(i); } else lineD += ' L' + pt(i); }
const baseY = isGain ? Y(0) : H - 1;
const fill = X(arr[0]).toFixed(1) + ',' + baseY.toFixed(1) + ' ' + arr.map((m, i) => pt(i)).join(' ') + ' ' + X(0).toFixed(1) + ',' + baseY.toFixed(1);
const bought = evs.filter((e) => e.kind === 'buy').reduce((a, e) => a + e.it.paid, 0);
const soldT = evs.filter((e) => e.kind === 'sell').reduce((a, e) => a + e.it.sold, 0);
const v1 = valS(0), vCh = v1 - valS(M) - bought + soldT;
const nb = evs.filter((e) => e.kind === 'buy').length, ns = evs.length - nb;
const cnt = [nb ? plural(nb, 'buy') : '', ns ? plural(ns, 'sale') : ''].filter(Boolean);
const out = { W: W, H: H, box: '0 0 ' + W + ' ' + H, lineD: lineD, stepD: stepD, fill: fill, ex: X(0).toFixed(1), ey: Y(ser(0)).toFixed(1), start: monthS(M), big: fmt(v1), sub: signed(vCh) + ' in value ' + RW[st.range], subC: cc(vCh), ev: cnt.length ? 'Includes ' + cnt.join(' and ') : 'No buys or sales in this period', open: () => go('chart', { k: key }) };
if (!detail) return out;
// markers, merged when they sit close together
const G = {};
evs.slice().sort((a, b) => b.t - a.t).forEach((e) => { const k = e.kind + Math.round(X(e.t) / 22); (G[k] = G[k] || { kind: e.kind, its: [], ts: [] }); G[k].its.push(e.it); G[k].ts.push(e.t); });
const names = (l) => (l.length < 3 ? l.map((x) => x.name).join(' and ') : l.slice(0, -1).map((x) => x.name).join(', ') + ' and ' + l[l.length - 1].name);
const when = (ts) => { const a = monthL(Math.max.apply(null, ts)), b = monthL(Math.min.apply(null, ts)); return a === b ? 'in ' + a : 'between ' + a + ' and ' + b; };
const idOf = {};
const marks = Object.keys(G).map((k) => { const g = G[k], n = g.its.length, on = st.mk === k; g.its.forEach((it) => { idOf[g.kind + it.id] = k; });
const t = g.ts.reduce((a, b) => a + b, 0) / n, x = X(t), y = Y(ser(t));
const tot = (f) => g.its.reduce((a, it) => a + (f(it) || 0), 0);
const amount = tot((i) => (g.kind === 'buy' ? i.paid : i.sold)), end = tot((i) => i.kept) - tot((i) => i.paid), cost = tot((i) => i.cost);
let label = (g.kind === 'buy' ? 'Bought ' : 'Sold ') + (n === 1 ? 'the ' + g.its[0].name : n + ' pieces') + ' for ' + fmt(amount) + ' ' + when(g.ts) + (n > 1 ? ': the ' + names(g.its) : '') + '.';
if (isGain) label += ' You kept ' + fmt(tot((i) => i.kept)) + (cost ? ' after ' + fmt(cost) + ' in fees and shipping' : '') + ', against ' + fmt(tot((i) => i.paid)) + ' paid, so ' + (n === 1 ? 'it' : 'they') + ' ended ' + fmt(Math.abs(end)) + (end >= 0 ? ' up' : ' down') + '. ' + (cost ? 'Most of that built up while you owned ' + (n === 1 ? 'it' : 'them') + '. Only the fees show here, as a dip.' : 'That built up while you owned ' + (n === 1 ? 'it' : 'them') + ', so the line doesn’t move here.');
const r = n > 1 ? 9 : 5; const q = n > 1 ? 14 : 9;
return { k: k, kind: g.kind, x: x, y: y, xs: x.toFixed(1), ys: y.toFixed(1), r: on ? r + 1.5 : r, q: q, qx: (x - q / 2).toFixed(1), qy: (y - q / 2).toFixed(1), rot: 'rotate(45 ' + x.toFixed(1) + ' ' + y.toFixed(1) + ')', n: n > 1 ? n : '', ny: (y + 3.4).toFixed(1), cls: 'mk ' + g.kind + (on ? ' on' : ''), nc: 'mkn ' + g.kind + (on ? ' on' : ''), label: label }; });
const vis = !showMk ? [] : marks.filter((m) => !isGain || m.kind === 'sell');
const selM = vis.find((m) => m.k === st.mk);
const sc = st.scrub;
const dateOf = (m) => { if (M <= 1) { const d = Math.round(m * 30); return d === 0 ? 'Today' : d === 1 ? 'Yesterday' : d + ' days ago'; } return monthL(m); };
const at = (e) => { const b = e.currentTarget.getBoundingClientRect(); return { x: (e.clientX - b.left) / b.width * W, y: (e.clientY - b.top) / b.height * H }; };
const mAt = (x) => Math.max(0, Math.min(M, M - (x - 3) / (W - 10) * M));
const g1 = gainS(0), gCh = g1 - gainS(M), feeT = evs.filter((e) => e.kind === 'sell').reduce((a, e) => a + (e.it.cost || 0), 0), real = list.filter((i) => i.soldAt !== undefined).reduce((a, i) => a + i.kept - i.paid, 0);
const rows = evs.filter((e) => !isGain || e.kind === 'sell').sort((a, b) => a.t - b.t).map((e) => { const id = idOf[e.kind + e.it.id], on = st.mk === id; return { buy: e.kind === 'buy', sell: e.kind === 'sell', name: e.it.name, when: (e.kind === 'buy' ? 'Bought ' : 'Sold ') + monthS(e.t), amt: isGain ? signed(e.it.gain) : (e.kind === 'buy' ? '+' : '−') + fmt(e.kind === 'buy' ? e.it.paid : e.it.sold), ac: isGain ? cc(e.it.gain) : '', cls: 'row slim' + (on ? ' hot' : ''), pick: () => set({ mk: on ? '' : id, scrub: null, showMk: true }) }; });
return Object.assign(out, {
big: sc !== null ? (isGain ? signed(gainS(sc)) : fmt(valS(sc))) : (isGain ? signed(g1) : fmt(v1)), bigC: isGain ? cc(sc !== null ? gainS(sc) : g1) : '',
sub: sc !== null ? (isGain ? 'Gain by ' + dateOf(sc) : 'You’d paid ' + fmt(paidS(sc)) + ' for what you owned') : (isGain ? (st.range === 'All' ? 'Since you started' : signed(gCh) + ' ' + RW[st.range] + (feeT ? ', after ' + fmt(feeT) + ' in fees' : '')) : signed(vCh) + ' in value ' + RW[st.range]), subC: sc !== null || isGain ? '' : cc(vCh),
label: sc !== null ? dateOf(sc) : (isGain ? 'Gain since you started' : 'Total value'),
paidD: isGain ? '' : 'M' + arr.map((m, i) => X(m).toFixed(1) + ',' + Y(ps[i]).toFixed(1)).join(' L'), zero: isGain, zy: Y(0).toFixed(1), zl: (Y(0) - 5).toFixed(1), refWord: isGain ? 'Dashed: breaking even' : 'Dashed: what you paid',
buys: vis.filter((m) => m.kind === 'buy'), sales: vis.filter((m) => m.kind === 'sell'),
hasSc: sc !== null, noSc: sc === null, sx: sc !== null ? X(sc).toFixed(1) : 0, sy: sc !== null ? Y(ser(sc)).toFixed(1) : 0, sl: sc !== null ? dateOf(sc) : '', slx: sc !== null ? Math.min(Math.max(X(sc), 46), W - 46).toFixed(1) : 0,
down: (e) => { const p = at(e); const hit = vis.slice().sort((a, b) => Math.hypot(a.x - p.x, a.y - p.y) - Math.hypot(b.x - p.x, b.y - p.y))[0]; self._d = { x: p.x, had: sc, mk: hit && Math.hypot(hit.x - p.x, hit.y - p.y) < 16 ? hit.k : null, moved: false }; try { e.currentTarget.setPointerCapture(e.pointerId); } catch (x) { /* synthetic events have no pointer */ } if (!self._d.mk) set({ scrub: mAt(p.x), mk: '' }); },
move: (e) => { if (!self._d) return; const p = at(e); if (Math.abs(p.x - self._d.x) > 4) self._d.moved = true; if (self._d.moved) set({ scrub: mAt(p.x), mk: '' }); },
up: () => { const d = self._d; self._d = null; if (!d || d.moved) return; if (d.mk) set({ mk: st.mk === d.mk ? '' : d.mk, scrub: null }); else if (d.had !== null && Math.abs(X(d.had) - d.x) < 14) set({ scrub: null }); },
note: selM ? selM.label : (sc !== null ? 'Tap the same spot to clear.' : 'Touch the line for any date' + (vis.length ? ', or a marker for what happened.' : '.')), noteC: selM ? 'note' : 'it',
parts: isGain ? [{ k: 'On what you own', v: signed(g1 - real), c: cc(g1 - real) }, { k: 'From sold pieces', v: signed(real), c: cc(real) }] : [{ k: 'Value change', v: signed(vCh), c: cc(vCh) }, { k: 'Bought', v: bought ? '+' + fmt(bought) : '$0', c: '' }, { k: 'Sold', v: soldT ? '−' + fmt(soldT) : '$0', c: '' }], partsC: isGain ? 'stats two' : 'stats',
listT: isGain ? 'Sales, against what you paid' : 'Bought and sold', listN: isGain ? (ns ? plural(ns, 'sale') : 'none') : (cnt.length ? cnt.join(', ') : 'none'), rows: rows, none: !rows.length, noneT: isGain ? 'Nothing sold in this period.' : 'Nothing bought or sold in this period, so every move on the line is a change in value.',
help: isGain ? 'Gain is what your pieces are worth minus what you paid, plus the profit or loss on pieces you sold. Buying doesn’t move it, so buys aren’t marked. A sale only moves it by the fees you paid, because the gain or loss built up while you owned the piece.' : 'Slopes are changes in value. Dotted steps are buys (●) and sales (◇): they move the total without gaining or losing anything. A number in a marker means several close together.'
});
};
// small line for one piece or wish
const mini = (pts, ref, H, refL) => { const W = 338, mx = Math.max(6, pts[0] ? pts[0][0] : 6); const vs = pts.map((p) => p[1]).concat([ref]); let lo = Math.min.apply(null, vs), hi = Math.max.apply(null, vs); const p = (hi - lo) * 0.25 || hi * 0.1 || 1; lo -= p; hi += p; const X = (m) => (mx - m) / mx * (W - 14) + 6, Y = (v) => H - 6 - (v - lo) / (hi - lo) * (H - 18); const ry = Y(ref);
const seq = pts.length && pts[pts.length - 1][0] > 0 ? pts.concat([[0, pts[pts.length - 1][1]]]) : pts;
return { d: seq.length ? 'M' + seq.map((q) => X(q[0]).toFixed(1) + ',' + Y(q[1]).toFixed(1)).join(' L') : '', ry: ry.toFixed(1), rl: (ry + (seq.length && Y(seq[seq.length - 1][1]) <= ry ? 16 : -7)).toFixed(1), refL: refL, start: monthS(mx), end: 'Now', dots: pts.map((q, i) => ({ x: X(q[0]).toFixed(1), y: Y(q[1]).toFixed(1), r: st.vd === i ? 6 : 4, cls: st.vd === i ? 'dot on' : 'dot', pick: () => set({ vd: st.vd === i ? null : i }) })), pick: st.vd !== null && pts[st.vd] ? pts[st.vd] : null }; };

// ---------- categories
const total = sumV(items);
const ready = {}; CATS.forEach((k) => { const r = items.filter((x) => x.cat === k && x.keep <= 2); ready[k] = { v: fmt(sumV(r)), n: plural(r.length, 'piece') }; });
const cats = CATS.map((k, i) => {
const its = items.filter((x) => x.cat === k).sort((a, b) => b.value - a.value), sk = solds.filter((x) => x.cat === k);
const v = sumV(its), p = its.reduce((a, b) => a + b.paid, 0), real = sk.reduce((a, s) => a + s.gain, 0);
const loose = its.filter((x) => !x.groupId);
const parts = groupsFor(k).map((g) => ({ name: g.name, its: its.filter((x) => x.groupId === g.id) })).concat([{ name: 'Not in a group', its: loose }]).filter((g) => g.its.length);
const by = its.filter((x) => x.paid && x.bought > 0).sort((a, b) => b.pct - a.pct), P = (x) => (x ? { name: x.model, pct: (x.pct >= 0 ? '+' : '−') + Math.abs(x.pct).toFixed(0) + '%', c: cc(x.pct), open: x.open } : null);
const wk = wishes.filter((w) => w.cat === k).sort(wsort);
return { k: k, no: pad(i + 1), name: SETN[k], its: its, sk: sk, v: v, valueStr: fmt(v), n: its.length, has: its.length > 0, none: !its.length, meta: plural(its.length, 'piece') + (total && its.length ? ', ' + Math.round(v / total * 100) + '% of the collection' : ''), count: plural(its.length, 'piece'), deltaStr: signed(v - p), dc: cc(v - p), top: its.slice(0, 4),
groupsLine: parts.filter((g) => g.name !== 'Not in a group').map((g) => g.name).join(' · '),
stats: [{ k: 'Paid', v: fmt(p), c: '' }, { k: 'Gain', v: signed(v - p), c: cc(v - p) }, { k: 'From sales', v: signed(real), c: cc(real) }],
parts: parts.map((g) => ({ name: g.name, n: plural(g.its.length, 'piece'), v: fmt(sumV(g.its)), w: 'width: ' + (sumV(g.its) / (v || 1) * 100).toFixed(1) + '%' })), hasParts: parts.length > 0,
best: P(by[0]), worst: P(by[by.length - 1]), two: by.length > 1, want: wk.slice(0, 1), readyV: ready[k].v, readyN: ready[k].n,
sold: sk, hasSold: sk.length > 0, realStr: signed(real), rc: cc(real), soldMeta: 'After fees, on ' + plural(sk.length, 'sale') + ' for ' + fmt(sk.reduce((a, s) => a + s.sold, 0)),
open: () => go('cat', { k: k }) };
});
const ck = top.k && SETN[top.k] ? top.k : 'Photo';
const cat = cats.find((c) => c.k === ck);
const tab = st.catTab[ck] || 'overview', org = st.orgBy[ck] || 'groups', view = st.viewBy[ck] || 'list';
let secs = [];
if (org === 'groups') { secs = groupsFor(ck).map((g) => ({ k: g.id, name: g.name, meta: g.mount ? 'System, ' + g.mount + ' mount' : 'Shelf', its: cat.its.filter((x) => x.groupId === g.id), wants: wishes.filter((w) => w.cat === ck && w.groupId === g.id) })); const l = cat.its.filter((x) => !x.groupId); if (l.length) secs.push({ k: '_', name: 'Not in a group', meta: 'Open a piece to place it', its: l, wants: [] }); }
else if (org === 'type') secs = Array.from(new Set(cat.its.map((x) => x.sub))).map((s) => ({ k: s, name: s, meta: 'Type', its: cat.its.filter((x) => x.sub === s), wants: [] }));
else if (org === 'keep') secs = [5, 4, 3, 2, 1].map((n) => ({ k: 'k' + n, name: LABEL[n - 1], meta: 'Keep rating ' + n, its: cat.its.filter((x) => x.keep === n), wants: [] })).filter((s) => s.its.length);
else secs = [{ k: 'v', name: 'All pieces', meta: 'Highest value first', its: cat.its, wants: [] }];
let run = 0;
const sections = secs.map((s) => { const id = ck + org + s.k, shut = !!st.col[id], any = s.its.length + s.wants.length > 0; const its = s.its.map((x) => Object.assign({}, x, { no: pad(++run) })); return { name: s.name, meta: s.meta + ', ' + plural(s.its.length, 'piece'), v: fmt(sumV(s.its)), its: its, wants: s.wants, list: !shut && any && view === 'list', squares: !shut && any && view === 'squares', empty: !shut && !any, chev: shut ? 'chev shut' : 'chev', open: !shut, toggle: () => set({ col: Object.assign({}, st.col, { [id]: !shut }) }) }; });

// ---------- groups
const gl = groupsFor(ck), setG = (a, o) => set(Object.assign({ groups: Object.assign({}, st.groups, { [ck]: a }) }, o || {}));
const editGroups = gl.map((g, i) => { const its = cat.its.filter((x) => x.groupId === g.id); const mv = (d) => () => { const j = i + d; if (j < 0 || j >= gl.length) return; const a = gl.slice(); a.splice(j, 0, a.splice(i, 1)[0]); setG(a); }; return { name: g.name, meta: (g.mount ? 'System, ' + g.mount + ' mount' : 'Shelf') + ', ' + plural(its.length, 'piece'), v: fmt(sumV(its)), first: i === 0, last: i === gl.length - 1, up: mv(-1), down: mv(1), rename: (e) => setG(gl.map((x) => (x.id === g.id ? Object.assign({}, x, { name: val(e) }) : x))), asking: st.delAsk === g.id, idle: st.delAsk !== g.id, ask: () => set({ delAsk: g.id }), cancel: () => set({ delAsk: null }), note: its.length ? 'Its ' + plural(its.length, 'piece') + (its.length === 1 ? ' moves' : ' move') + ' to “Not in a group”. Nothing leaves your collection.' : 'It’s empty, so nothing else changes.', del: () => toast('Deleted ' + g.name, { groups: Object.assign({}, st.groups, { [ck]: gl.filter((x) => x.id !== g.id) }), nav: nav }) }; });
const suggest = ck === 'Photo' && !st.noSug && cat.its.some((x) => !x.groupId && x.sub === 'Bags');

// ---------- piece
const p0 = find(top.id) || items[0] || deco(DATA().pieces[1]);
const inclAll = (it) => INCL[KINDOF[it.glyph] || it.glyph] || ['Original box'];
const pPlan = planOf(p0.id);
const pPts = (p0.hist.length && p0.hist[0][0] >= p0.bought ? [] : [[p0.bought, p0.paid]]).concat(p0.hist);
const pm = mini(pPts, p0.paid, 118, 'Paid ' + p0.paidStr);
const piece = Object.assign({}, p0, {
eyebrow: (p0.year ? p0.year + ' · ' : '') + p0.brand, c: pm, vnote: pm.pick ? fmt(pm.pick[1]) + ', set ' + monthL(pm.pick[0]) : (p0.age >= 6 ? 'Last set ' + agoL(p0.age) + '. Worth a fresh look.' : 'Each dot is a value you set, last ' + agoL(p0.age) + '.'),
planned: !!pPlan, planLine: pPlan ? 'In the plan for ' + pPlan.name : 'Not in a sell plan', planCta: pPlan ? 'Open plan' : 'Add to a plan', planGo: () => (pPlan ? go('plan', { id: pPlan.id }) : open('toplan', { id: p0.id })),
conds: [1, 2, 3, 4, 5].map((n) => ({ n: n, cls: n === p0.cond ? 'on' : '', sel: n === p0.cond, aria: 'Condition ' + n + ', ' + COND[n - 1], pick: () => set({ pieces: updP(p0.id, { cond: n }) }) })),
keeps: [1, 2, 3, 4, 5].map((n) => ({ n: n, cls: n === p0.keep ? 'on' : '', sel: n === p0.keep, aria: 'Keep rating ' + n + ', ' + LABEL[n - 1], pick: () => set({ pieces: updP(p0.id, { keep: n }) }) })),
gchips: groupsFor(p0.cat).map((g) => ({ name: g.name, cls: 'chip' + (g.id === p0.groupId ? ' on' : ''), sel: g.id === p0.groupId, pick: () => set({ pieces: updP(p0.id, { group: g.id, placed: true }) }) })),
gnote: p0.groupMount && !p0.placed ? 'It joined on its own, because its mount is ' + p0.groupMount + '.' : (p0.placed ? 'You placed it here, so it stays here.' : (p0.groupId ? 'Pieces only go on a shelf when you put them there.' : 'Pick a group, or leave it on its own.')),
ichips: inclAll(p0).map((n) => { const on = (p0.incl || []).indexOf(n) >= 0; return { n: n, on: on, cls: 'chip' + (on ? ' on' : ''), pick: () => set({ pieces: updP(p0.id, { incl: on ? p0.incl.filter((x) => x !== n) : (p0.incl || []).concat([n]) }) }) }; }), icount: (p0.incl || []).length + ' of ' + inclAll(p0).length,
facts: [{ k: 'Type', v: p0.sub }, { k: 'Serial', v: p0.serial || 'Not added' }, { k: 'Bought', v: p0.bought < 1 ? 'December 2026' : monthL(p0.bought) }, { k: 'From', v: p0.from || 'Not added' }], hasNotes: !!p0.notes,
update: () => open('value', { id: p0.id }), edit: () => open('edit', { id: p0.id }), sell: () => open('sold', { id: p0.id }) });
const delPiece = (x) => open('confirm', { t: 'Delete the ' + x.name + '?', b: 'It leaves your collection, its charts and any sell plan, as if you’d never added it. If you sold it, mark it sold instead so its history stays.', cta: 'Delete piece', run: () => { self._back = true; toast('Deleted the ' + x.name, { pieces: st.pieces.filter((q) => q.id !== x.id), plans: st.plans.map((q) => Object.assign({}, q, { picks: q.picks.filter((i) => i !== x.id) })), nav: nav.slice(0, -1), log: logged('Deleted the ' + x.name) }); } });
// ---------- sold piece
const s0 = solds.find((x) => x.id === top.id) || solds[0] || Object.assign({ kept: 0, gain: 0, gainStr: '', soldAt: 0 }, p0);
const sm = mini([[s0.bought, s0.paid]].concat(s0.hist), s0.paid, 110, 'Paid ' + s0.paidStr);
const soldPiece = Object.assign({}, s0, { c: Object.assign({}, sm, { end: s0.soldAt > 0 ? 'Sold ' + monthS(s0.soldAt) : 'Now', d: 'M' + (sm.d || 'M0,0').slice(1).split(' L').slice(0, s0.soldAt > 0 ? -1 : undefined).join(' L') }), eyebrow: 'Sold ' + monthL(s0.soldAt), rows: [{ k: 'Sold for', v: s0.soldStr }, { k: 'Fees and shipping', v: s0.cost ? '−' + fmt(s0.cost) : 'None' }, { k: 'You paid', v: s0.paidStr }, { k: 'Where', v: s0.via }, { k: 'Owned for', v: s0.bought - s0.soldAt >= 24 ? Math.round((s0.bought - s0.soldAt) / 12) + ' years' : plural(Math.max(1, Math.round(s0.bought - s0.soldAt)), 'month') }], sub: s0.gainStr + ' against what you paid' });
const putBack = () => { self._back = true; const o = Object.assign({}, st.sold.find((x) => x.id === s0.id)); const r = { sub: 'Other', cond: 3, keep: 3, serial: '', incl: [], group: null, hist: [], year: '' }; const pc = Object.assign(r, o); delete pc.soldAt; delete pc.sold; delete pc.cost; delete pc.via; toast('Back in your collection', { sold: st.sold.filter((x) => x.id !== s0.id), pieces: st.pieces.concat([pc]), nav: nav.slice(0, -1), log: logged('Put the ' + s0.name + ' back in the collection') }); };

// ---------- value check
const staleL = items.filter((x) => x.stale).sort((a, b) => b.value - a.value);
const rv = st.rv || { q: staleL.map((x) => x.id), i: 0, n: 0 };
const r0 = find(rv.q[rv.i]), rvV = rv.v !== undefined ? rv.v : (r0 ? r0.value : 0);
const rNext = (v, ch) => set(Object.assign({ rv: { q: rv.q, i: rv.i + 1, n: rv.n + (ch ? 1 : 0), k: (rv.k || 0) + (v === null ? 0 : 1) } }, v === null ? {} : { pieces: updP(r0.id, { hist: r0.hist.filter((h) => h[0] > 0).concat([[0, v]]) }) }));
const rdf = r0 ? rvV - r0.value : 0;
const review = { on: !!r0, done: !r0, prog: r0 ? (rv.i + 1) + ' of ' + rv.q.length : '', bar: 'width: ' + (rv.i / Math.max(1, rv.q.length) * 100).toFixed(1) + '%', p: r0 || p0, a: amt(rvV, (v) => set({ rv: Object.assign({}, rv, { v: v }) })), last: r0 ? 'Was ' + r0.valueStr + ', set ' + agoL(r0.age) + '. Paid ' + r0.paidStr + '.' : '', cta: rdf === 0 ? 'Still ' + fmt(rvV) : 'Save ' + fmt(rvV), diff: rdf === 0 ? '' : signed(rdf) + ' from last time', save: () => rNext(rvV, rdf !== 0), skip: () => rNext(null, false), sum: rv.k ? plural(rv.k, 'value') + ' checked, ' + rv.n + ' changed.' : 'Nothing changed.', left: staleL.length ? plural(staleL.length, 'value') + ' still over 6 months old.' : 'Every value is current.' };

// ---------- wishes
const w0 = wishes.find((x) => x.id === top.id) || wishes[0] || { seen: [], target: 0, cat: 'Photo', name: '', notes: '' };
const wm = mini(w0.seen, w0.target, 104, 'Target ' + fmt(w0.target));
const wPlan = st.plans.find((p) => p.wid === w0.id);
const wish = Object.assign({}, w0, { eyebrow: 'Wanted · ' + (w0.brand || ''), c: wm, hasSeen: w0.seen.length > 0, noSeen: !w0.seen.length, lvls: seg([[3, 'Next'], [2, 'Soon'], [1, 'Someday']], w0.level, (n) => set({ wishes: updW(w0.id, { level: n }) })), rows: w0.seen.slice().reverse().map((s) => ({ p: fmt(s[1]), l: s[2] + ', ' + agoL(s[0]), d: signed(s[1] - w0.target).replace('+', '') + (s[1] > w0.target ? ' over' : (s[1] < w0.target ? ' under' : '')) })), readyV: ready[w0.cat].v, readyN: ready[w0.cat].n, planCta: wPlan ? 'Open plan' : 'Plan for this', hasNotes: !!w0.notes,
setT: () => open('target', { id: w0.id }), logP: () => open('price', { id: w0.id }), buy: () => open('bought', { id: w0.id }), edit: () => open('editwish', { id: w0.id }),
plan: () => { if (wPlan) return go('plan', { id: wPlan.id }); const id = 'p' + w0.id; self._back = false; save(); set(Object.assign({}, clean, { plans: st.plans.concat([{ id: id, wid: w0.id, name: w0.name, goal: w0.target, picks: [] }]), nav: nav.concat([{ s: 'plan', id: id }, { s: 'pick', id: id }]) })); } });
let wr = 0;
const wsecs = [3, 2, 1].map((l) => { const ws = wishes.filter((w) => w.level === l).sort(wsort).map((w) => Object.assign({}, w, { no: pad(++wr) })); return { name: LV[l - 1], v: fmt(ws.reduce((a, w) => a + w.target, 0)), its: ws }; }).filter((s) => s.its.length);

// ---------- plans
const viewPlan = (p, i) => {
const w = p.wid ? wishes.find((x) => x.id === p.wid) : null, got = p.wid && !w;
const goal = w ? w.target : p.goal;
const rows = p.picks.map((id) => find(id) || solds.find((x) => x.id === id)).filter(Boolean);
const isS = (x) => x.soldAt !== undefined;
const raised = rows.reduce((a, x) => a + (isS(x) ? x.kept : 0), 0), un = rows.reduce((a, x) => a + (isS(x) ? 0 : x.value), 0), sel = raised + un, max = Math.max(goal, sel, 1), df = sel - goal, nS = rows.filter(isS).length;
let r = 0;
return { id: p.id, no: pad((i || 0) + 1), name: p.name, free: !p.wid, fixed: !!p.wid, fromWish: !!w, eyebrow: got ? 'Bought' : (p.wid ? 'For a wish · ' + SETN[w.cat] : 'Your own goal'), goalStr: fmt(goal), selStr: fmt(sel), raisedStr: fmt(raised), unStr: fmt(un), bS: 'width: ' + (raised / max * 100).toFixed(1) + '%', bU: 'width: ' + (un / max * 100).toFixed(1) + '%', tick: 'left: ' + (goal / max * 100).toFixed(1) + '%', over: sel > goal,
diff: !rows.length ? 'No pieces yet' : (df === 0 ? 'Matches the goal' : fmt(Math.abs(df)) + (df > 0 ? ' over the goal' : ' under the goal')), detail: plural(rows.length, 'piece') + (nS ? ', ' + nS + ' sold' : ''), count: plural(rows.length, 'piece'), empty: !rows.length,
rows: rows.map((x) => ({ no: pad(++r), glyph: x.glyph, tile: x.tile, model: x.model, line: isS(x) ? 'Sold, what you kept' : x.keepWord, lc: isS(x) ? 'up' : '', amt: isS(x) ? x.keptStr : x.valueStr, un: !isS(x), ebaySold: x.ebaySold, open: x.open, sell: () => open('sold', { id: x.id }), drop: () => toast('Took the ' + x.name + ' out of the plan', { plans: st.plans.map((q) => (q.id === p.id ? Object.assign({}, q, { picks: q.picks.filter((z) => z !== x.id) }) : q)) }) })),
open: () => go('plan', { id: p.id }), wish: () => go('wish', { id: p.wid }), rename: (e) => set({ plans: st.plans.map((q) => (q.id === p.id ? Object.assign({}, q, { name: val(e) }) : q)) }), setGoal: () => open('goal', { id: p.id }), pick: () => go('pick', { id: p.id }) };
};
const plansV = st.plans.map(viewPlan);
const pl0 = st.plans.find((p) => p.id === top.id) || st.plans[0];
const plan = pl0 ? viewPlan(pl0, 0) : { rows: [] };
const picks = !pl0 ? [] : CATS.map((k) => ({ name: SETN[k], its: items.filter((x) => x.cat === k && (st.pickAll || x.keep <= 2 || pl0.picks.indexOf(x.id) >= 0)).sort((a, b) => a.keep - b.keep || b.value - a.value).map((x) => { const on = pl0.picks.indexOf(x.id) >= 0, o = planOf(x.id), lock = !!o && o.id !== pl0.id; return { glyph: x.glyph, tile: x.tile, model: x.model, line: lock ? 'In the plan for ' + o.name : x.keepWord, v: x.valueStr, on: on, cls: 'row pick' + (on ? ' sel' : '') + (lock ? ' lock' : ''), lock: lock, toggle: () => { if (!lock) set({ plans: st.plans.map((q) => (q.id === pl0.id ? Object.assign({}, q, { picks: on ? q.picks.filter((z) => z !== x.id) : q.picks.concat([x.id]) }) : q)) }); } }; }) })).filter((s) => s.its.length);

// ---------- search
const ql = st.q.trim().toLowerCase();
const inCat = top.s === 'cat' ? top.k : null;
let hits = [];
if (ql) {
const H = (x) => [x.name, x.sub, x.groupName, x.mount, x.serial, x.setName].join(' ').toLowerCase().includes(ql);
const add = (l, f) => { hits = hits.concat(l.filter(H).map(f)); };
if (st.scope !== 'wish' && st.scope !== 'sold') add(items.filter((x) => st.scope === 'all' || x.cat === st.scope).sort((a, b) => b.value - a.value), (x) => ({ glyph: x.glyph, tile: x.tile, model: x.name, line: x.setName + (x.groupId ? ', ' + x.groupName : ''), v: x.valueStr, open: x.open }));
if (st.scope === 'wish' || st.scope === 'all') add(wishes, (x) => ({ glyph: x.glyph, tile: x.tile, model: x.name, line: 'On your wishlist', v: x.targetStr, open: x.open }));
if (st.scope === 'sold' || st.scope === 'all') add(solds, (x) => ({ glyph: x.glyph, tile: x.tile + ' gone', model: x.name, line: 'Sold ' + x.whenStr, v: x.soldStr, open: x.open }));
hits = hits.map((h, i) => Object.assign(h, { no: pad(i + 1) }));
}
const search = { q: st.q, on: (e) => set({ q: val(e) }), empty: !ql, has: !!ql, none: !!ql && !hits.length, hits: hits, count: hits.length ? plural(hits.length, 'result') : 'Nothing found', noneT: 'Nothing matches “' + st.q + '”' + (st.scope === 'all' ? '.' : ' here. Try Everything.'), scopes: seg([['all', 'Everything']].concat(inCat ? [[inCat, SETN[inCat]]] : []).concat([['wish', 'Wishlist'], ['sold', 'Sold']]), st.scope, (s) => set({ scope: s })), tries: ['Nikon', 'Tripod', 'Leica M', '1712345'].map((t) => ({ t: t, pick: () => set({ q: t }) })), close: () => set({ searching: false, q: '' }) };

// ---------- records
const recs = items.slice().sort((a, b) => CATS.indexOf(a.cat) - CATS.indexOf(b.cat) || b.value - a.value);
const miss = recs.filter((x) => !x.serial);
const rec = { stats: [{ k: 'Pieces', v: String(recs.length) }, { k: 'Value', v: fmt(sumV(recs)) }, { k: 'Paid', v: fmt(recs.reduce((a, x) => a + x.paid, 0)) }], miss: miss.length > 0, missT: miss.length === 1 ? 'The ' + miss[0].name + ' has no serial' : miss.length + ' pieces have no serial', fix: () => miss[0] && open('edit', { id: miss[0].id }), done: st.exported, cta: st.exported ? 'Export again' : 'Export PDF', go: () => set({ exported: true }), doneT: 'Saved as “Trove records, December 2026”. One page per piece, with photos.', rows: recs.map((x, i) => ({ no: pad(i + 1), glyph: x.glyph, tile: x.tile, model: x.model, a: x.brand + ', serial ' + (x.serial || 'missing'), b: 'Bought ' + monthS(x.bought) + ', ' + x.condWord.toLowerCase(), v: x.valueStr, p: 'paid ' + x.paidStr, open: x.open })) };

// ---------- log
const logs = []; st.log.forEach((l) => { const g = logs[logs.length - 1]; if (g && g.w === l.w) g.its.push(l); else logs.push({ w: l.w, its: [l] }); });

// ---------- sheets
let sh = {};
const cta = (t, f, off) => ({ t: t, f: off ? () => {} : f, cls: 'btn solid wide' + (off ? ' off' : ''), off: !!off });
const chipsG = (c, cur, f) => groupsFor(c).map((g) => ({ name: g.name, cls: 'chip' + (g.id === cur ? ' on' : ''), sel: g.id === cur, pick: () => f(g.id) }));
const split = (n) => { const w = n.trim().split(/\s+/); const two = ['peak', 'really']; const c = two.indexOf(w[0].toLowerCase()) >= 0 ? 2 : 1; return w.length > c ? { brand: w.slice(0, c).join(' '), model: w.slice(c).join(' ') } : { brand: w[0], model: '' }; };
const mk = (n, c, g, paid, i) => { const s = split(n); return { id: 'n' + (Date.now() % 1e7) + (i || 0), brand: s.brand, model: s.model || s.brand, cat: c, sub: 'Not set', group: g, year: '', paid: paid, bought: 0, hist: [[0, paid]], keep: 3, glyph: DEFGLYPH[c], cond: 4, serial: '', incl: [] }; };
const tradeBits = (c, price) => { const on = !!sheet.trade, pool = items.filter((x) => x.cat === c).sort((a, b) => a.keep - b.keep || b.value - a.value), tr = on ? pool.find((x) => x.id === sheet.tid) || pool[0] : null, tv = tr ? (sheet.tv !== undefined ? sheet.tv : tr.value) : 0; return { canTrade: pool.length > 0, pays: seg([[false, 'Money'], [true, 'Trade and money']], on, (v) => ss({ trade: v, tid: undefined, tv: undefined })), isTrade: !!tr, pool: pool.map((x) => ({ name: x.model, cls: 'chip' + (tr && tr.id === x.id ? ' on' : ''), sel: !!tr && tr.id === x.id, pick: () => ss({ tid: x.id, tv: undefined }) })), ta: amt(tv, (v) => ss({ tv: v })), tHint: tr ? 'You last valued it at ' + tr.valueStr + '.' : '', all: price + tv, tNote: tr ? 'All in, ' + fmt(price + tv) + '. The ' + tr.name + ' moves to Sold at ' + fmt(tv) + ', with no fees.' : '',
apply: (o) => { if (!tr) return o; const raw = st.pieces.find((x) => x.id === tr.id); o.pieces = o.pieces.filter((x) => x.id !== tr.id); o.sold = [Object.assign({}, raw, { soldAt: 0, sold: tv, cost: 0, via: 'Trade' })].concat(st.sold); return o; }, bit: (n) => (tr ? 'Traded the ' + tr.name + ' (' + fmt(tv) + ') and ' + fmt(price) + ' for the ' + n : null) }; };
const K = sheet ? sheet.k : null;
if (K === 'value') { const x = find(sheet.id) || p0, v = sheet.v !== undefined ? sheet.v : x.value, d = v - x.value; sh = { t: 'What’s it worth now?', s: x.name, amount: true, a: amt(v, (n) => ss({ v: n })), hint: d === 0 ? 'Same as ' + agoL(x.age) : signed(d) + ' from ' + agoL(x.age), links: true, x: x, cta: cta(d === 0 ? 'Still ' + fmt(v) : 'Save ' + fmt(v), () => toast('Valued at ' + fmt(v), { pieces: updP(x.id, { hist: x.hist.filter((h) => h[0] > 0).concat([[0, v]]) }), nav: nav, log: logged('Valued the ' + x.name + ' at ' + fmt(v)) })) }; }
else if (K === 'target' || K === 'goal') { const isT = K === 'target', x = isT ? wishes.find((w) => w.id === sheet.id) : st.plans.find((p) => p.id === sheet.id), cur = isT ? x.target : x.goal, v = sheet.v !== undefined ? sheet.v : cur; sh = { t: isT ? 'What would you pay?' : 'How much do you need?', s: x.name, amount: true, a: amt(v, (n) => ss({ v: n })), hint: isT && wPlan ? 'Its sell plan’s goal follows along.' : '', links: isT, x: x, cta: cta('Set to ' + fmt(v), () => (isT ? set({ wishes: updW(x.id, { target: v }), sheet: null }) : set({ plans: st.plans.map((q) => (q.id === x.id ? Object.assign({}, q, { goal: v }) : q)), sheet: null }))) }; }
else if (K === 'price') { const x = wishes.find((w) => w.id === sheet.id), l = x.seen[x.seen.length - 1], v = sheet.v !== undefined ? sheet.v : (l ? l[1] : x.target), wh = sheet.wh || 'eBay'; sh = { t: 'Log a price you saw', s: x.name, amount: true, a: amt(v, (n) => ss({ v: n })), hint: v === x.target ? 'Right on your target' : fmt(Math.abs(v - x.target)) + (v > x.target ? ' over' : ' under') + ' your target', links: true, x: x, hasWhere: true, whereL: 'Where', wheres: ['eBay', 'Reverb', 'Local shop', 'In person'].map((n) => ({ name: n, cls: 'chip' + (n === wh ? ' on' : ''), sel: n === wh, pick: () => ss({ wh: n }) })), cta: cta('Log ' + fmt(v), () => toast('Logged ' + fmt(v), { wishes: updW(x.id, { seen: x.seen.concat([[0, v, wh]]) }), nav: nav, log: logged('Logged ' + fmt(v) + ' for a ' + x.model + ', seen ' + (wh === 'In person' ? 'in person' : (wh === 'Local shop' ? 'at a local shop' : 'on ' + wh))) })) }; }
else if (K === 'sold') {
const was = st.sold.find((q) => q.id === sheet.id), x = find(sheet.id) || solds.find((q) => q.id === sheet.id) || p0;
const wh = sheet.wh || (was ? Object.keys(FEES).find((k) => FEES[k][0] === was.via) || 'other' : 'ebay'), F = FEES[wh], v = sheet.v !== undefined ? sheet.v : (was ? was.sold : x.value);
const fee = sheet.fee !== undefined ? sheet.fee : (was && !sheet.wh && sheet.v === undefined ? was.cost : Math.round(v * F[1])), ship = sheet.ship !== undefined ? sheet.ship : (was && !sheet.wh ? 0 : F[2]), kept = v - fee - ship, inP = planOf(x.id), inc = x.incl || [];
sh = { t: was ? 'Edit the sale' : 'Mark as sold', s: x.name, amount: true, al: 'Sold for', a: amt(v, (n) => ss({ v: n, fee: undefined })), hasWhere: true, whereL: 'Where', wheres: Object.keys(FEES).map((k) => ({ name: FEES[k][0], cls: 'chip' + (k === wh ? ' on' : ''), sel: k === wh, pick: () => ss({ wh: k, fee: undefined, ship: undefined }) })),
isSold: true, fa: amt(fee, (n) => ss({ fee: n })), feeH: F[1] ? 'About ' + Math.round(F[1] * 100) + '% on ' + F[0] : 'None by default', sa: amt(ship, (n) => ss({ ship: n })), kept: fmt(kept), keptV: signed(kept - x.paid) + ' against ' + x.paidStr + ' paid', keptC: cc(kept - x.paid), incl: inc.length ? 'Goes with its ' + inc.join(', ').toLowerCase() + '.' : '', inPlan: inP ? 'Counts toward your plan for ' + inP.name + '.' : '',
cta: cta(was ? 'Save the sale' : 'Mark sold', () => { const row = Object.assign({}, was || st.pieces.find((q) => q.id === x.id), { sold: v, cost: fee + ship, via: F[0], soldAt: was ? was.soldAt : 0 }); const onP = top.s === 'piece'; self._back = onP; toast(was ? 'Sale updated' : 'Sold the ' + x.name + ', kept ' + fmt(kept), { pieces: st.pieces.filter((q) => q.id !== x.id), sold: was ? st.sold.map((q) => (q.id === x.id ? row : q)) : [row].concat(st.sold), nav: onP ? nav.slice(0, -1).concat([{ s: 'soldp', id: x.id }]) : nav, log: was ? st.log : logged('Sold the ' + x.name + ' for ' + fmt(v) + (wh === 'local' ? ' in person' : (wh === 'other' ? '' : ' on ' + F[0])) + ', kept ' + fmt(kept)) }); }) };
} else if (K === 'add') {
const mode = sheet.mode || 'one', c = sheet.cat || (top.k && SETN[top.k] ? top.k : 'Photo'), g0 = groupsFor(c)[0], g = sheet.group !== undefined ? sheet.group : (g0 ? g0.id : null), v = sheet.v !== undefined ? sheet.v : 0, nm = sheet.name || '', rows = sheet.rows || [], qn = sheet.qn || '', qp = sheet.qp || '', one = mode === 'one', sev = mode === 'several', isW = mode === 'wish';
const tb = one ? tradeBits(c, v) : {}; const ql2 = rows.concat(qn.trim() ? [{ n: qn.trim(), p: num(qp) }] : []);
sh = Object.assign({ t: isW ? 'Add to your wishlist' : (sev ? 'Add several pieces' : 'Add a piece'), modes: seg([['one', 'One piece'], ['several', 'Several'], ['wish', 'A wish']], mode, (m) => ss({ mode: m })), hasModes: true, hasName: !sev, name: nm, onName: (e) => ss({ name: val(e) }), ph: 'Brand and model', hasCats: true, cats: seg(CATS.map((k) => [k, SETN[k]]), c, (k) => ss({ cat: k, group: undefined, tid: undefined })), hasGroups: true, groupL: isW ? 'Which group it’s for' : 'Group', groups: chipsG(c, g, (id) => ss({ group: id })), amount: !sev, al: isW ? 'What you’d pay' : (tb.isTrade ? 'Plus money' : 'What you paid, all in'), a: amt(v, (n) => ss({ v: n })), hint: '',
sev: sev, rows: rows.map((r, i) => ({ n: r.n, p: r.p ? fmt(r.p) : 'No price', drop: () => ss({ rows: rows.filter((z, j) => j !== i) }) })), hasRows: rows.length > 0, qn: qn, qp: qp, onQn: (e) => ss({ qn: val(e) }), onQp: (e) => ss({ qp: val(e).replace(/[^0-9]/g, '') }), qAdd: () => { if (qn.trim()) ss({ rows: rows.concat([{ n: qn.trim(), p: num(qp) }]), qn: '', qp: '' }); }, hasLvl: isW, lvls: seg([[3, 'Next'], [2, 'Soon'], [1, 'Someday']], sheet.level || 2, (n) => ss({ level: n })) }, tb, {
note: isW ? 'You can log prices as you see them, and plan what to sell for it.' : (sev ? 'Just names and prices for now. Photos, condition and serials can come later.' : (tb.isTrade ? tb.tNote : 'That price becomes its first value. Add photos and details any time.')) });
if (isW) sh.cta = cta('Add to wishlist', () => { const s = split(nm), id = 'w' + (Date.now() % 1e7); toast('Added to your wishlist', { wishes: st.wishes.concat([{ id: id, brand: s.brand, model: s.model || s.brand, cat: c, group: g, glyph: DEFGLYPH[c], level: sheet.level || 2, target: v, seen: [], notes: '' }]), nav: [{ s: 'wishes' }, { s: 'wish', id: id }], log: logged('Added a ' + nm.trim() + ' to the wishlist') }); }, !nm.trim());
else if (sev) sh.cta = cta(ql2.length ? 'Add ' + plural(ql2.length, 'piece') + ' to ' + SETN[c] : 'Add a name first', () => toast('Added ' + plural(ql2.length, 'piece'), { pieces: st.pieces.concat(ql2.map((r, i) => mk(r.n, c, g, r.p, i))), nav: [{ s: 'home' }, { s: 'cat', k: c }], catTab: Object.assign({}, st.catTab, { [c]: 'pieces' }), log: logged('Added ' + plural(ql2.length, 'piece') + ' to ' + SETN[c]) }), !ql2.length);
else sh.cta = cta('Add to ' + SETN[c], () => { const pc = mk(nm, c, g, tb.all); toast('Added to ' + SETN[c], tb.apply({ pieces: st.pieces.concat([pc]), nav: [{ s: 'home' }, { s: 'cat', k: c }, { s: 'piece', id: pc.id }], log: logged(tb.bit(nm.trim()) || 'Added the ' + nm.trim()) })); }, !nm.trim());
} else if (K === 'bought') {
const x = wishes.find((w) => w.id === sheet.id) || w0, v = sheet.v !== undefined ? sheet.v : x.target, g = sheet.group !== undefined ? sheet.group : x.groupId, tb = tradeBits(x.cat, v);
sh = Object.assign({ t: 'You got it', s: x.name, amount: true, al: tb.isTrade ? 'Plus money' : 'What you paid, all in', a: amt(v, (n) => ss({ v: n })), hint: 'Your target was ' + x.targetStr, hasGroups: true, groupL: 'Group in ' + x.setName, groups: chipsG(x.cat, g, (id) => ss({ group: id })), note: tb.isTrade ? tb.tNote : 'Your notes and the prices you logged come along.' }, tb, { cta: cta('Add to ' + x.setName, () => { const pc = Object.assign(mk(x.name, x.cat, g, tb.all), { brand: x.brand, model: x.model, glyph: x.glyph, notes: x.notes, keep: 4 }); toast('It’s in your collection', tb.apply({ pieces: st.pieces.concat([pc]), wishes: st.wishes.filter((w) => w.id !== x.id), got: [{ name: x.name, id: pc.id }].concat(st.got), nav: [{ s: 'home' }, { s: 'cat', k: x.cat }, { s: 'piece', id: pc.id }], log: logged(tb.bit(x.name) || 'Bought the ' + x.name + ' for ' + fmt(v) + ', off the wishlist') })); }) });
} else if (K === 'newplan') {
const free = wishes.filter((w) => !st.plans.some((p) => p.wid === w.id)).sort(wsort), own = sheet.own || !free.length, id0 = sheet.wid || (free[0] && free[0].id), v = sheet.v !== undefined ? sheet.v : 1000, nm = sheet.name || '';
sh = { t: 'What are you saving for?', isPlan: true, opts: free.map((w) => ({ name: w.name, line: w.lvl + ', ' + w.targetStr, cls: 'opt' + (!own && w.id === id0 ? ' on' : ''), sel: !own && w.id === id0, pick: () => ss({ wid: w.id, own: false }) })).concat([{ name: 'Something else', line: 'Your own name and amount', cls: 'opt' + (own ? ' on' : ''), sel: !!own, pick: () => ss({ own: true }) }]), hasName: !!own, name: nm, onName: (e) => ss({ name: val(e) }), ph: 'Lens fund', amount: !!own, al: 'How much', a: amt(v, (n) => ss({ v: n })), note: 'Next, choose pieces you might sell. Nothing is sold until you mark it sold.',
cta: cta('Choose pieces', () => { const w = free.find((q) => q.id === id0), id = 'p' + (Date.now() % 1e7); save(); self._back = false; set({ sheet: null, plans: st.plans.concat([own ? { id: id, wid: null, name: nm.trim(), goal: v, picks: [] } : { id: id, wid: w.id, name: w.name, goal: w.target, picks: [] }]), nav: [{ s: 'plans' }, { s: 'plan', id: id }, { s: 'pick', id: id }] }); }, own && !nm.trim()) };
} else if (K === 'toplan') {
const x = find(sheet.id) || p0; sh = { t: 'Add to a plan', s: x.name, isPlan: true, opts: plansV.map((p) => ({ name: p.name, line: p.selStr + ' of ' + p.goalStr + ' selected', cls: 'opt' + ((sheet.pid || plansV[0].id) === p.id ? ' on' : ''), sel: (sheet.pid || plansV[0].id) === p.id, pick: () => ss({ pid: p.id }) })), note: plansV.length ? 'It stays yours until you mark it sold.' : 'You don’t have a plan yet.', cta: plansV.length ? cta('Add to this plan', () => { const pid = sheet.pid || plansV[0].id; toast('Added to the plan', { plans: st.plans.map((q) => (q.id === pid ? Object.assign({}, q, { picks: q.picks.concat([x.id]) }) : q)), nav: nav }); }) : cta('Start a plan', () => open('newplan')) };
} else if (K === 'edit') {
const x = st.pieces.find((q) => q.id === sheet.id) || st.pieces[0], f = sheet.f || {}, G = (k) => (f[k] !== undefined ? f[k] : x[k] || ''), F = (l, k, ph, mode) => ({ l: l, v: G(k), ph: ph || '', mode: mode || 'text', on: (e) => ss({ f: Object.assign({}, f, { [k]: val(e) }) }) });
sh = { t: 'Edit details', s: x.brand + ' ' + x.model, photo: true, x: deco(x), fields: [F('Brand', 'brand'), F('Model', 'model'), F('Type', 'sub', 'Cameras, lenses, amps'), F('Year', 'year', 'If you know it', 'numeric'), F('Paid, all in', 'paid', '', 'numeric'), F('Bought from', 'from', 'A shop, a site, a person'), F('Serial', 'serial', 'Useful for insurance')], hasFields: true, hasNotes: true, notes: G('notes'), onNotes: (e) => ss({ f: Object.assign({}, f, { notes: val(e) }) }), cta: cta('Save', () => { const o = Object.assign({}, f); if (o.paid !== undefined) o.paid = num(o.paid); if (o.year !== undefined) o.year = num(o.year) || ''; toast('Saved', { pieces: updP(x.id, o), nav: nav }); }, !String(G('model')).trim()) };
} else if (K === 'editwish') {
const x = st.wishes.find((q) => q.id === sheet.id), f = sheet.f || {}, G = (k) => (f[k] !== undefined ? f[k] : x[k] || ''), F = (l, k, ph) => ({ l: l, v: G(k), ph: ph || '', mode: 'text', on: (e) => ss({ f: Object.assign({}, f, { [k]: val(e) }) }) });
sh = { t: 'Edit wish', s: x.brand + ' ' + x.model, hasFields: true, fields: [F('Brand', 'brand'), F('Model', 'model')], hasNotes: true, notes: G('notes'), onNotes: (e) => ss({ f: Object.assign({}, f, { notes: val(e) }) }), hasGroups: true, groupL: 'Which group it’s for', groups: chipsG(x.cat, f.group !== undefined ? f.group : x.group, (id) => ss({ f: Object.assign({}, f, { group: id }) })), cta: cta('Save', () => toast('Saved', { wishes: updW(x.id, f), nav: nav }), !String(G('model')).trim()) };
} else if (K === 'confirm') sh = { t: sheet.t, note: sheet.b, isConfirm: true, cta: { t: sheet.cta, f: sheet.run, cls: 'btn danger wide' } };
sh.showNote = !!sh.note; sh.hasS = !!sh.s; sh.hasAl = !!sh.al; sh.hasHint = !!sh.hint; sh.noCancel = !sh.isConfirm;

// ---------- menu, top bar, tabs
const MENU = {
piece: [['Edit details', () => open('edit', { id: p0.id })], ['Mark as sold', () => open('sold', { id: p0.id })], [pPlan ? 'Open its plan' : 'Add to a plan', () => piece.planGo()], ['Delete piece', () => delPiece(p0)]],
soldp: [['Edit the sale', () => open('sold', { id: s0.id })], ['Put back in collection', putBack], ['Delete record', () => open('confirm', { t: 'Delete this sale?', b: 'The ' + s0.name + ' disappears from Sold and from your charts, as if you’d never owned it.', cta: 'Delete record', run: () => { self._back = true; toast('Deleted the record', { sold: st.sold.filter((q) => q.id !== s0.id), nav: nav.slice(0, -1) }); } })]],
wish: [['Edit wish', () => open('editwish', { id: w0.id })], ['Remove from wishlist', () => open('confirm', { t: 'Remove the ' + w0.name + '?', b: 'Its notes and the prices you logged go with it.' + (wPlan ? ' Its sell plan stays, with the goal you had.' : ''), cta: 'Remove wish', run: () => { self._back = true; toast('Removed from your wishlist', { wishes: st.wishes.filter((q) => q.id !== w0.id), plans: st.plans.map((q) => (q.wid === w0.id ? Object.assign({}, q, { wid: null, goal: w0.target }) : q)), nav: nav.slice(0, -1) }); } })]],
plan: [['Add pieces', () => go('pick', { id: plan.id })], ['Delete plan', () => open('confirm', { t: 'Delete this plan?', b: 'Its pieces stay in your collection, and sales you’ve made stay recorded.', cta: 'Delete plan', run: () => { self._back = true; toast('Deleted the plan', { plans: st.plans.filter((q) => q.id !== plan.id), nav: nav.slice(0, -1) }); } })]]
};
const nameOf = (n) => ({ home: 'Collection', cat: SETN[n.k], chart: 'Chart', groups: 'Groups', piece: (find(n.id) || {}).model || 'Piece', soldp: (solds.find((x) => x.id === n.id) || {}).model || 'Sold', wishes: 'Wishlist', wish: (wishes.find((x) => x.id === n.id) || {}).model || 'Wish', plans: 'Plans', plan: 'Plan', pick: 'Add pieces', log: 'Log', report: 'Records', settings: 'Settings', review: 'Value check' }[n.s] || 'Back');
const area = { home: 'C', cat: 'C', chart: 'C', groups: 'C', piece: 'C', soldp: 'C', log: 'C', report: 'C', settings: 'C' }[top.s] || (top.s === 'wishes' || top.s === 'wish' ? 'W' : 'P');
const rootArea = nav[0].s === 'wishes' ? 'W' : (nav[0].s === 'plans' ? 'P' : 'C');
const mode = (st.look || (this.props.mode === 'dark' ? 'dark' : 'light'));
const auto = mode === 'auto' ? (typeof matchMedia === 'function' && matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light') : mode;
const is = (s) => top.s === s;
const emptyAll = !items.length && !solds.length;
const csv = (t) => () => set({ csv: t });
const r = {
mode: auto, scRef: (el) => { self._sc = el; }, onScroll: () => self.mark(),
isHome: is('home') && !emptyAll, isEmpty: is('home') && emptyAll, isCat: is('cat'), isGroups: is('groups'), isPiece: is('piece'), isSoldP: is('soldp'), isReview: is('review'), isChart: is('chart'), isWishes: is('wishes'), isWish: is('wish'), isPlans: is('plans'), isPlan: is('plan') && !!pl0, isPick: is('pick') && !!pl0, isLog: is('log'), isReport: is('report'), isSettings: is('settings'),
top: { show: !is('review'), back: nav.length > 1, backL: prev ? nameOf(prev) : '', go: back, title: nameOf(top), search: is('home') && !emptyAll || is('cat') || is('wishes'), log: is('home') && !emptyAll, settings: is('home'), more: !!MENU[top.s], menu: st.menu && !!MENU[top.s], toggle: () => set({ menu: !st.menu }), items: (MENU[top.s] || []).map((m) => ({ t: m[0], f: m[1] })), openSearch: () => set({ searching: true, q: '', scope: top.s === 'cat' ? top.k : (top.s === 'wishes' ? 'wish' : 'all'), menu: false }), goLog: () => go('log'), goSet: () => go('settings') },
bar: { show: ['review', 'wish', 'pick'].indexOf(top.s) < 0, c: 'tb' + (rootArea === 'C' ? ' on' : ''), w: 'tb' + (rootArea === 'W' ? ' on' : ''), p: 'tb' + (rootArea === 'P' ? ' on' : ''), goC: () => root([{ s: 'home' }]), goW: () => root([{ s: 'wishes' }]), goP: () => root([{ s: 'plans' }]), add: () => (rootArea === 'P' && area === 'P' ? open('newplan') : open('add', { mode: rootArea === 'W' && area === 'W' ? 'wish' : 'one' })), addL: rootArea === 'P' && area === 'P' ? 'New plan' : (rootArea === 'W' && area === 'W' ? 'Add a wish' : 'Add a piece') },
home: { meta: plural(items.length, 'piece') + ' in 3 categories', stale: staleL.length > 0, staleT: staleL.length === 1 ? '1 value is over 6 months old' : staleL.length + ' values are over 6 months old', staleS: 'About ' + (staleL.length > 11 ? '2 minutes' : 'a minute') + ' to check ' + (staleL.length === 1 ? 'it' : 'them all'), check: () => go('review', {}, { rv: { q: staleL.map((x) => x.id), i: 0, n: 0 } }), rep: () => go('report', {}, { exported: false }) },
vc: is('cat') ? chart(cat.its.concat(cat.sk), ck, 338, 124, false, false) : (is('home') && !emptyAll ? chart(items.concat(solds), 'all', 338, 124, false, false) : {}),
ranges: seg(['1M', '6M', '1Y', '3Y', 'All'].map((x) => [x, x]), st.range, (x) => set({ range: x, mk: '', scrub: null })),
cats: cats, cat: cat, tabs: seg([['overview', 'Overview'], ['pieces', 'Pieces'], ['sold', 'Sold']], tab, (t) => set({ catTab: Object.assign({}, st.catTab, { [ck]: t }) })), tOver: tab === 'overview' && cat.has, tPieces: tab === 'pieces' && cat.has, tSold: tab === 'sold' && cat.hasSold, tSoldNone: tab === 'sold' && !cat.hasSold, tNone: tab !== 'sold' && !cat.has,
orgs: seg([['groups', 'Groups'], ['type', 'Type'], ['keep', 'Keep'], ['value', 'Value']], org, (o) => set({ orgBy: Object.assign({}, st.orgBy, { [ck]: o }) })), sections: sections, byGroup: org === 'groups', vl: view === 'list' ? 'ic on' : 'ic', vs: view === 'squares' ? 'ic on' : 'ic', vlOn: view === 'list', vsOn: view === 'squares', asList: () => set({ viewBy: Object.assign({}, st.viewBy, { [ck]: 'list' }) }), asSq: () => set({ viewBy: Object.assign({}, st.viewBy, { [ck]: 'squares' }) }), goGroups: () => go('groups', { k: ck }),
egs: editGroups, addG: () => setG(gl.concat([{ id: 'g' + (Date.now() % 1e7), name: 'New shelf' }])), suggest: suggest, sugYes: () => toast('Made “Bags & straps”', { groups: Object.assign({}, st.groups, { Photo: st.groups.Photo.concat([{ id: 'bags', name: 'Bags & straps' }]) }), pieces: updP('bag', { group: 'bags' }), nav: nav }), sugNo: () => set({ noSug: true }),
piece: piece, sp: soldPiece, review: review,
cx: is('chart') ? (top.k === 'all' ? chart(items.concat(solds), 'all', 338, 230, st.cmode === 'gain', true) : chart(cat.its.concat(cat.sk), ck, 338, 230, st.cmode === 'gain', true)) : { parts: [], rows: [], buys: [], sales: [] }, cxOf: top.k === 'all' ? 'Collection' : SETN[ck],
modes: seg([['value', 'Value'], ['gain', 'Gain']], st.cmode, (m) => set({ cmode: m, mk: '', scrub: null })), mkOn: st.showMk, mkCls: 'btn quiet sm' + (st.showMk ? ' on' : ''), mkL: st.showMk ? 'Markers on' : 'Markers off', mkT: () => set({ showMk: !st.showMk, mk: '' }), how: st.how, howT: () => set({ how: !st.how }), howS: st.how ? 'chev' : 'chev shut',
wl: { meta: plural(wishes.length, 'wish'), none: !wishes.length, any: wishes.length > 0, all: fmt(wishes.reduce((a, w) => a + w.target, 0)), next: fmt(wishes.filter((w) => w.level === 3).reduce((a, w) => a + w.target, 0)), secs: wsecs, got: st.got.map((g) => ({ name: g.name, open: () => go('piece', { id: g.id }) })), hasGot: st.got.length > 0, add: () => open('add', { mode: 'wish' }) }, wish: wish,
plans: plansV, noPlans: !plansV.length, plansMeta: plural(plansV.length, 'plan'), newPlan: () => open('newplan'), plan: plan, picks: picks, noPicks: !picks.length, pickF: seg([[false, 'Rated 1 or 2'], [true, 'All pieces']], st.pickAll, (v) => set({ pickAll: v })), done: back,
logs: logs, noLogs: !logs.length, rec: rec,
looks: seg([['light', 'Light'], ['dark', 'Dark'], ['auto', 'Automatic']], mode, (m) => set({ look: m })), csv: st.csv, hasCsv: !!st.csv, exCsv: csv('Saved a spreadsheet with ' + plural(items.length, 'piece') + ', ' + plural(solds.length, 'sale') + ' and ' + plural(wishes.length, 'wish') + '.'), imCsv: csv('This would open Files so you can pick a spreadsheet. You’d see what it adds before anything is saved.'), tpCsv: csv('Saved a blank spreadsheet with the right column names.'),
wipe: () => open('confirm', { t: 'Delete everything?', b: plural(items.length, 'piece') + ', ' + plural(solds.length, 'sale') + ', ' + plural(wishes.length, 'wish') + ' and ' + plural(plansV.length, 'plan') + ' go from this phone and iCloud. Export a spreadsheet first if you might want them back.', cta: 'Delete everything', run: () => toast('Everything is deleted', { pieces: [], sold: [], wishes: [], plans: [], log: [], got: [], nav: [{ s: 'home' }] }) }),
startOne: () => open('add', { mode: 'one' }), startMany: () => open('add', { mode: 'several' }), startCsv: () => go('settings'),
searching: st.searching, search: search, sheetOn: !!sheet, sh: sh, close: close, toast: st.toast || {}, toastOn: !!st.toast, toastC: ['review', 'wish', 'pick'].indexOf(top.s) < 0 ? 'toast' : 'toast hi', back: back, closeMenu: () => set({ menu: false })
};
return r;
}
}

</script>
</body>
</html>
