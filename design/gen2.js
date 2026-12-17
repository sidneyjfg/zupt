// Gera as telas do canvas do Zupt (v2) e uma prévia local. Uso: node gen2.js
const fs = require('fs'), path = require('path'), assert = require('assert'), cp = require('child_process');
const out = path.join(__dirname, 'project'); fs.mkdirSync(out, { recursive: true });
const LOGO = JSON.parse(fs.readFileSync(path.join(__dirname, 'logo', 'logo.json'), 'utf8'));

const IMG = { campo: ['468ca53c13a22ffdba82b6e765988594', 'campo'], lagoa: ['575653b19a795422e458c9712d3424ab', 'lagoa'], jardim: ['b403e096810d368101f80dbcf5c1588a', 'jardim'], mapa: ['2f82f8c1cdec63334e345091d2bf38e6', 'mapa'], icones: ['0e6c55551307ff6f82265c5004b8201e', 'icones-t'], lanc: ['efd6d660f1e190295d8cd4390756f1e2', 'lancadores'] };
const url = n => '/_blob/' + IMG[n][0];
const INK = '#2b1255';
const C = ['#ff3b47', '#33d649', '#1e9bff', '#ffd11a'];
const BODY = "font-family: Fredoka, 'Trebuchet MS', sans-serif";
const BUB = 'font-family: Modak, Fredoka, sans-serif; font-weight: 400';
const OUT = `text-shadow: -2px 0 ${INK}, 2px 0 ${INK}, 0 -2px ${INK}, 0 2px ${INK}, -2px -2px ${INK}, 2px -2px ${INK}, -2px 2px ${INK}, 2px 2px ${INK}, 0 5px ${INK}`;
const KIND = { green: ['#7dea4f', '#27b83a', '#14791f'], purple: ['#b45cff', '#7a1fe0', '#4b0f93'], blue: ['#4cc4ff', '#1479e8', '#0a4a9c'], yellow: ['#ffe14a', '#ffab0f', '#b96a00'], red: ['#ff6a6f', '#e3202f', '#93101c'], white: ['#ffffff', '#e9e3ff', '#a99cd6'] };
const candy = (k, extra = '') => { const [a, b, d] = KIND[k]; return `display: flex; align-items: center; justify-content: center; gap: 8px; box-sizing: border-box; border: 3px solid #fff; border-radius: 22px; background: linear-gradient(180deg, ${a}, ${b}); box-shadow: 0 6px 0 ${d}, inset 0 3px 0 rgba(255,255,255,.55), 0 10px 18px rgba(20,8,50,.35); color: ${k === 'white' ? INK : '#fff'}; ${k === 'white' ? '' : OUT + ';'} cursor: pointer; text-decoration: none; ${BODY}; font-weight: 700; ${extra}`; };
const bubble = (t, size, extra = '') => `<h1 style="margin: 0; ${BUB}; font-size: ${size}px; line-height: 1.1; color: #fff; ${OUT}; ${extra}">${t}</h1>`;

// ícones da cartela 3x3 gerada
const ICON = { chest: [187, 190], bomb: [510, 182], clock: [838, 188], joker: [180, 502], heart: [512, 502], coin: [843, 505], gem: [170, 815], gift: [506, 822], trophy: [838, 826] };
const ic = (n, s, extra = '') => `<span aria-hidden="true" style="display: block; flex: none; width: ${s}px; height: ${s}px; overflow: hidden; position: relative; ${extra}"><img src="${url('icones')}" alt="" style="position: absolute; max-width: none; width: ${1024 * s / 320}px; height: ${1024 * s / 320}px; left: ${-(ICON[n][0] - 160) * s / 320}px; top: ${-(ICON[n][1] - 160) * s / 320}px"></span>`;
const gradStar = (s, on = true) => `<svg aria-hidden="true" width="${s}" height="${s}" viewBox="0 0 48 48" style="flex: none"><path d="M24 7l5.500 11 12 1.800-8.700 8.500 2 12L24 34.600 13.200 40.300l2-12L6.500 19.800l12-1.800z" transform="translate(0 4)" fill="${on ? '#d96b00' : '#8f88a8'}" stroke="${on ? '#d96b00' : '#8f88a8'}" stroke-width="7" stroke-linejoin="round"/><path d="M24 7l5.500 11 12 1.800-8.700 8.500 2 12L24 34.600 13.200 40.300l2-12L6.500 19.800l12-1.800z" fill="${on ? '#ffd11a' : '#d9d4ea'}" stroke="${on ? '#ffd11a' : '#d9d4ea'}" stroke-width="5" stroke-linejoin="round"/><path d="M24 10l4 8.500-10 2z" fill="#fff" opacity=".65"/></svg>`;
const line = (d, s = 24, c = 'currentColor') => `<svg aria-hidden="true" width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"><path d="${d}"/></svg>`;
const BACK = 'M15 5l-7 7 7 7', PAUSE = 'M8 5v14M16 5v14', LOCK = 'M6 11h12v9H6zM9 11V8a3 3 0 0 1 6 0v3', GEAR = 'M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8M12 3v2M12 19v2M3 12h2M19 12h2M6 6l1 1M17 17l1 1M18 6l-1 1M7 17l-1 1', HOME = 'M4 11l8-7 8 7v9H4z', MAP = 'M9 4L3 6v14l6-2 6 2 6-2V4l-6 2zM9 4v14M15 6v14';

const gear = `<svg aria-hidden="true" width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor"><circle cx="12" cy="12" r="9" stroke-width="3.5" stroke-dasharray="3.6 3.47"/><circle cx="12" cy="12" r="5.5" stroke-width="4"/></svg>`;
const badge = t => `<span style="position: absolute; right: -6px; top: -8px; min-width: 24px; height: 24px; padding: 0 5px; box-sizing: border-box; border-radius: 999px; background: #e3202f; border: 2px solid #fff; color: #fff; font-size: 13px; font-weight: 700; display: flex; align-items: center; justify-content: center; text-shadow: none">${t}</span>`;
const link = (to, inner, style, label) => `<a href="${to}.dc.html"${label ? ` aria-label="${label}"` : ''} style="${style}">${inner}</a>`;
const big = (to, inner, k = 'green', extra = '') => link(to, inner, candy(k, 'min-height: 62px; font-size: 24px; ' + extra));
const sq = (to, inner, label, k = 'yellow') => link(to, inner, candy(k, 'width: 50px; height: 50px; flex: none; border-radius: 16px'), label);
const money = (icon, v) => `<a href="Loja.dc.html" aria-label="${v}, comprar mais" style="display: flex; align-items: center; gap: 4px; height: 36px; padding: 0 4px 0 0; border-radius: 999px; background: rgba(30,10,70,.82); border: 2px solid #fff; color: #fff; text-decoration: none; font-weight: 700; font-size: 16px; ${BODY}">${ic(icon, 34, 'margin-left: -6px')}<span style="min-width: 40px; text-align: center">${v}</span><span style="width: 24px; height: 24px; border-radius: 50%; background: #27b83a; display: flex; align-items: center; justify-content: center; font-size: 20px; line-height: 1">+</span></a>`;
const wallet = () => `<div style="display: flex; gap: 14px">${money('coin', '1.250')}${money('gem', '12')}</div>`;
const top = (title, back = 'Main') => `<div style="display: flex; align-items: center; justify-content: space-between">${sq(back, line(BACK), 'Voltar')}${wallet()}</div>${bubble(title, 46, 'text-align: center')}`;
const panel = (inner, extra = '') => `<div style="position: relative; box-sizing: border-box; background: linear-gradient(180deg, #ffffff, #f1ecff); border-radius: 30px; box-shadow: 0 8px 0 #b7a6e6, 0 16px 28px rgba(20,8,50,.4); padding: 18px; color: ${INK}; ${extra}">${inner}</div>`;
const bg = (n, veil = 0, extra = '') => `<img src="${url(n)}" alt="" style="position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; ${extra}">` + (veil ? `<div style="position: absolute; inset: 0; background: rgba(30,10,70,${veil})"></div>` : '');
const col = (inner, gap = 16, pad = '22px 20px 26px') => `<div style="position: absolute; inset: 0; box-sizing: border-box; padding: ${pad}; display: flex; flex-direction: column; gap: ${gap}px">${inner}</div>`;
const orb = (c, s) => `<span style="display: block; flex: none; width: ${s}px; height: ${s}px; box-sizing: border-box; border: 3px solid ${INK}; border-radius: 50%; background: radial-gradient(circle at 34% 28%, #fff 0 8%, rgba(255,255,255,0) 30%), ${c}"></span>`;
const art = d => `<svg aria-hidden="true" width="34" height="34" viewBox="0 0 32 32" stroke="${INK}" stroke-width="2" stroke-linejoin="round" stroke-linecap="round">${d}</svg>`;
const HOUSE = art('<path d="M7 15v11a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V15z" fill="#ffd11a"/><path d="M3 16L16 4l13 12z" fill="#ff3b47"/><path d="M13 28v-6a3 3 0 0 1 6 0v6z" fill="#1e9bff"/>');
const ATLAS = art('<path d="M3 8l8-3 10 3 8-3v19l-8 3-10-3-8 3z" fill="#7dea4f"/><path d="M11 5v19M21 8v19" fill="none"/><path d="M16 17s-4-4-4-6.5a4 4 0 0 1 8 0c0 2.500-4 6.500-4 6.500z" fill="#ff3b47"/>');
const nav = active => `<nav style="position: absolute; left: 14px; right: 14px; bottom: 12px; height: 70px; display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); border-radius: 999px; background: linear-gradient(180deg, #ffffff, #ece4ff); box-shadow: 0 6px 0 #a58fe0, 0 14px 24px rgba(20,8,50,.45)">${[['Loja', ic('gem', 34), 'Loja'], ['Mapa', ATLAS, 'Mapa'], ['Main', HOUSE, 'Início'], ['Premios', ic('gift', 34), 'Prêmios']].map(([to, i, l]) => { const on = to === active; return link(to, `<span style="display: flex; align-items: center; justify-content: center; flex: none; ${on ? 'width: 62px; height: 62px; margin-top: -30px; box-sizing: border-box; border-radius: 50%; border: 4px solid #fff; background: linear-gradient(180deg, #b45cff, #7a1fe0); box-shadow: 0 5px 0 #4b0f93' : 'width: 40px; height: 40px'}">${i}</span><span style="${on ? 'color: #7a1fe0; font-weight: 700' : 'color: ' + INK}">${l}</span>`, `display: flex; flex-direction: column; align-items: center; justify-content: center; gap: ${on ? 6 : 1}px; text-decoration: none; font-size: 13px; font-weight: 600; ${BODY}`); }).join('')}</nav>`;

// Z animado: bolinhas percorrem o traçado (offset-path); parado se o sistema pedir menos movimento
const zed = size => {
  const k = size / 256;
  const balls = Array.from({ length: 12 }, (_, i) => `<span class="zb" style="position: absolute; left: 0; top: 0; width: 30px; height: 30px; box-sizing: border-box; border: 4px solid ${INK}; border-radius: 50%; background: radial-gradient(circle at 34% 28%, #fff 0 8%, rgba(255,255,255,0) 30%), ${C[i % 3]}; offset-path: path('${LOGO.Z}'); offset-rotate: 0deg; offset-distance: ${(i * 100 / 11).toFixed(2)}%; animation-delay: ${-i * .5}s"></span>`).join('');
  const s = (w, c, e = '') => `<path d="${LOGO.Z}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${e}/>`;
  return `<div role="img" aria-label="Z de Zupt com bolinhas em movimento" style="width: ${size}px; height: ${size}px; flex: none"><div style="position: relative; width: 256px; height: 256px; transform: scale(${k}); transform-origin: 0 0"><svg aria-hidden="true" width="256" height="256" viewBox="0 0 256 256" style="overflow: visible">${s(66, INK, 'transform="translate(5 10)"')}${s(66, INK)}${s(52, '#fff')}${s(37, '#cdb6ff')}</svg>${balls}</div></div>`;
};
const wordmark = size => `<div style="display: flex; align-items: center; justify-content: center">${zed(size)}<svg role="img" aria-label="upt" width="${size * 318 / 256}" height="${size * 260 / 256}" viewBox="272 0 318 260">${LOGO.word}</svg></div>`;
const ZCSS = '@keyframes zrun{0%{offset-distance:0%;opacity:0}6%{opacity:1}94%{opacity:1}100%{offset-distance:100%;opacity:0}}.zb{animation:zrun 6s linear infinite}@media (prefers-reduced-motion:reduce){.zb{animation:none}}';

const KF = '0%{transform:scale(1,1)}30%{transform:scale(1.3,1.16)}55%{transform:scale(.84,1.2)}75%{transform:scale(1.08,.92)}100%{transform:scale(1,1)}';
const SPIT = `@keyframes spitA{${KF}}@keyframes spitB{${KF}}@media (prefers-reduced-motion:reduce){img[alt=Lançador]{animation:none}}`;
function board(name, title, inner, logic = 'return {};', extra = '', w = 390) {
  fs.writeFileSync(path.join(out, name + '.dc.html'), `<!doctype html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<title>${title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Modak&family=Fredoka:wght@500;600;700&display=swap">
<style>
body{margin:0}
a{color:inherit}a:hover{filter:brightness(1.08)}
${inner.includes('class="zb"') ? ZCSS : ''}${inner.includes('{{ anim }}') ? SPIT : ''}
</style>
</helmet>
<div style="position: relative; overflow: hidden; width: ${w}px; height: 844px; box-sizing: border-box; color: ${INK}; ${BODY}">
${inner}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":${w},"height":844}}'>
class Component extends DCLogic {
${extra}
renderVals() {
${logic}
}
}
</script>
</body>
</html>
`);
}

board('Loading', 'Carregando', bg('jardim', .25) + col(`<div style="flex: 1; display: flex; align-items: center; justify-content: center">${wordmark(150)}</div>
<div style="height: 28px; border-radius: 999px; background: ${INK}; border: 3px solid #fff; padding: 3px; box-sizing: border-box"><div style="width: 62%; height: 100%; border-radius: 999px; background: linear-gradient(180deg, #7dea4f, #27b83a)"></div></div>
${bubble('Carregando...', 30, 'text-align: center')}`, 14, '22px 36px 70px'));

// painel principal
const side = (to, icon, tag, k, n) => link(to, `<span style="position: relative; width: 68px; height: 68px; border-radius: 50%; background: radial-gradient(circle at 50% 35%, #fff, #d9ccff); border: 3px solid #fff; box-shadow: 0 5px 0 #6a4bb0; display: flex; align-items: center; justify-content: center">${ic(icon, 52)}${n ? badge(n) : ''}</span><span style="${candy(k, 'margin-top: -10px; position: relative; min-height: 24px; padding: 0 8px; font-size: 13px; border-width: 2px; border-radius: 999px; box-shadow: none')}">${tag}</span>`, 'display: flex; flex-direction: column; align-items: center; text-decoration: none; width: 80px', tag);
board('Main', 'Painel principal', bg('jardim') + col(`<div style="display: flex; align-items: center; justify-content: space-between; gap: 8px">${link('Painel', orb(C[2], 34), candy('blue', 'width: 50px; height: 50px; flex: none; border-radius: 16px'), 'Meu perfil')}${wallet()}${sq('Ajustes', gear, 'Ajustes')}</div>
<div style="${candy('blue', 'height: 56px; padding: 0 10px; justify-content: space-between; cursor: default')}">${gradStar(40)}<div style="position: relative; flex: 1; height: 26px; border-radius: 999px; background: #0a3a7c; overflow: hidden"><div style="width: 63%; height: 100%; background: linear-gradient(180deg, #7dea4f, #27b83a)"></div><span style="position: absolute; left: 0; right: 0; top: 2px; text-align: center; font-size: 16px">19/30</span></div>${link('Premios', ic('chest', 44), 'display: block', 'Baú de estrelas do mundo 1')}</div>
<div style="flex: 1; display: flex; justify-content: space-between">
<div style="display: flex; flex-direction: column; gap: 18px">${side('Premios', 'gift', 'Pegar', 'red', '1')}${side('Premios', 'trophy', 'Missões', 'purple', '2')}${side('Premios', 'clock', '3 dias', 'blue')}</div>
<div style="display: flex; flex-direction: column; gap: 18px">${side('Premios', 'chest', 'Abrir', 'green', '1')}${side('Loja', 'joker', 'Poderes', 'purple')}</div>
</div>
${big('Jogo', `<span style="display: flex; flex-direction: column; align-items: center; line-height: 1.05"><span style="font-size: 38px">Fase 8</span><span style="font-size: 17px">Difícil</span></span>`, 'purple', 'min-height: 92px; margin: 0 34px')}`, 18, '22px 16px 118px') + nav('Main'));

// mapa: mundo 1 abaixo do rio, mundo 2 depois da ponte
const ROAD = 'M80 800C90 740 100 715 130 705S270 700 290 645S250 580 195 560S70 540 80 480S180 440 190 400S290 370 275 325S195 310 195 285L195 165C195 140 130 145 115 120S200 80 280 100';
const node = (n, x, y, state, stars = 0) => {
  const lock = state === 'lock', now = state === 'now', k = lock ? 'white' : now ? 'green' : 'blue';
  return `<div style="position: absolute; left: ${x - 34}px; top: ${y - 30}px; width: 68px; height: 60px; border-radius: 50%; background: linear-gradient(180deg, #d98a45, #8a4a1d); box-shadow: 0 6px 10px rgba(20,8,50,.4)"></div>` +
    link('Jogo', lock ? line(LOCK, 20, '#6d6789') : String(n), candy(k, `position: absolute; left: ${x - 28}px; top: ${y - 27}px; width: 56px; height: 46px; border-radius: 50%; font-size: 24px; box-shadow: 0 4px 0 ${KIND[k][2]}`), 'Fase ' + n) +
    (stars ? `<div style="position: absolute; left: ${x - 36}px; top: ${y - 52}px; display: flex; align-items: flex-end">${gradStar(24, stars > 0)}${gradStar(28, stars > 1)}${gradStar(24, stars > 2)}</div>` : '');
};
board('Mapa', 'Mapa de fases', `${bg('mapa')}
<svg aria-hidden="true" width="390" height="844" style="position: absolute; inset: 0" fill="none" stroke-linecap="round"><path d="${ROAD.split('L')[0]}" stroke="#c98d46" stroke-width="42"/><path d="${ROAD.split('L')[0]}" stroke="#ffe3a3" stroke-width="32"/><path d="M195 165${ROAD.split('L195 165')[1]}" stroke="#c98d46" stroke-width="42"/><path d="M195 165${ROAD.split('L195 165')[1]}" stroke="#ffe3a3" stroke-width="32"/></svg>
${node(4, 130, 706, 'done', 3)}${node(5, 290, 645, 'done', 2)}${node(6, 195, 560, 'done', 1)}${node(7, 82, 484, 'done', 3)}${node(8, 192, 400, 'now')}${node(9, 276, 325, 'lock')}${node(10, 195, 285, 'lock')}${node(11, 116, 122, 'lock')}${node(12, 280, 100, 'lock')}
<svg aria-label="Você está aqui" role="img" width="44" height="54" viewBox="0 0 44 54" style="position: absolute; left: 170px; top: 326px"><path d="M22 52C10 36 3 29 3 20a19 19 0 0 1 38 0c0 9-7 16-19 32z" fill="#33d649" stroke="#fff" stroke-width="4"/><circle cx="22" cy="20" r="7" fill="#fff"/></svg>
<div style="position: absolute; left: 14px; right: 14px; top: 16px; display: flex; justify-content: space-between; align-items: center">${sq('Ajustes', gear, 'Ajustes')}${wallet()}</div>
<div style="position: absolute; left: 70px; right: 70px; top: 176px; ${candy('purple', 'min-height: 38px; font-size: 17px; cursor: default')}">Mundo 2 · Lagoa</div>
${nav('Mapa')}`);

// jogo
const gameBtn = (i, k, label) => `<button onClick="{{ b${i} }}" aria-label="Disparar ${label}" style="${candy(k, 'width: 92px; height: 84px; border-radius: 50%; border-width: 6px')}"></button>`;
const pow = (icon, q, label) => `<button aria-label="${label}" style="${candy('white', 'position: relative; width: 62px; height: 48px; border-radius: 16px; padding: 0')}">${ic(icon, 40)}${badge(q)}</button>`;
const TRACK = 'M195 580C40 535 50 454 190 427S370 364 300 292S60 265 90 175S260 121 230 40';
// boca de cada lançador na cartela 1536x1024
const LAUNCH = [[258, 130], [767, 125], [1280, 128], [260, 610], [770, 620], [1277, 615]];
const starsFor = (time, [t3, t2]) => time <= t3 ? 3 : time <= t2 ? 2 : 1;
const LS = 140 / 430;
const gameLogic = `const S = this.state;
const mouth = ${JSON.stringify(LAUNCH)}[(S.level - 1) % 6];
const at = d => this.at(d);
const C = ${JSON.stringify(C)};
const css = c => 'radial-gradient(circle at 34% 28%, #fff 0 8%, rgba(255,255,255,0) 30%), ' + C[c];
const item = (d, c, s) => { const p = at(d); return { x: p[0] - s / 2, y: p[1] - s / 2, s: s, bg: css(c) }; };
const trail = [];
S.shots.filter(q => q.d >= 0).forEach(q => { for (let k = 5; k >= 1; k--) { if (q.d - k * 16 > 0) { const t = item(q.d - k * 16, q.c, 28 - k * 3); t.o = 0.65 - k * 0.1; trail.push(t); } } });
const won = !S.orbs.length;
return {
  orbs: S.orbs.map(o => item(o.d, o.c, 38)),
  shots: S.shots.filter(q => q.d >= 0).map(q => item(q.d, q.c, Math.min(36, 18 + q.d * 0.4))),
  lx: -(mouth[0] - 215) * ${LS}, ly: -(mouth[1] - 80) * ${LS}, level: S.level,
  anim: S.n ? (S.n % 2 ? 'spitA' : 'spitB') : 'none',
  next: () => { this.componentWillUnmount(); this.setState(this.fresh(S.level + 1)); },
  trail: trail,
  pops: S.pops.map(f => { const p = at(f.d), s = 32 + f.t * 7; return { x: p[0] - s / 2, y: p[1] - s / 2, s: s, col: C[f.c], o: 1 - f.t / 10, txt: f.ok ? '+' + f.pts : '−1' }; }),
  h1: S.lives > 0 ? 1 : .2, h2: S.lives > 1 ? 1 : .2, h3: S.lives > 2 ? 1 : .2,
  time: Math.floor(S.time) + 's', score: S.score,
  msg: S.lives <= 0 ? 'Sem vidas. Toque numa cor para recomeçar' : won ? 'Fase concluída: ' + this.stars(S.time) + ' estrela(s)' : S.started ? (S.streak > 1 ? 'Sequência x' + S.streak : 'Vai!') : 'Toque numa cor para jogar',
  b0: () => this.fire(0), b1: () => this.fire(1), b2: () => this.fire(2)
};`;
// a fila inteira começa na trilha, então o tempo de conclusão depende só do jogador
const gameClass = `constructor(props) { super(props); this.state = this.fresh(); }
fresh(level) {
  const seq = [2, 0, 1, 1, 2, 0, 2, 1, 0, 2, 1, 0];
  return { orbs: seq.map((c, i) => ({ c: c, d: 320 + i * 41 })), shots: [{ c: 2, d: 170 }], pops: [], level: level || 8, n: 0, lives: 3, started: false, time: 0, score: 0, streak: 0 };
}
stars(time) { return time <= 14 ? 3 : time <= 22 ? 2 : 1; }
table() {
  if (this.t) return this.t;
  const n = ${JSON.stringify(TRACK)}.match(/-?\\d+/g).map(Number);
  const t = [[0, n[0], n[1]]];
  const seg = (a, b, c, e) => { for (let k = 1; k <= 40; k++) { const u = k / 40, v = 1 - u; const q = [0, 1].map(j => v*v*v*a[j] + 3*v*v*u*b[j] + 3*v*u*u*c[j] + u*u*u*e[j]); const l = t[t.length - 1]; t.push([l[0] + Math.hypot(q[0] - l[1], q[1] - l[2]), q[0], q[1]]); } };
  seg([n[0], n[1]], [n[2], n[3]], [n[4], n[5]], [n[6], n[7]]);
  let p = [n[6], n[7]], c2 = [n[4], n[5]];
  for (let i = 8; i + 3 < n.length; i += 4) { const b = [2*p[0] - c2[0], 2*p[1] - c2[1]], c = [n[i], n[i+1]], e = [n[i+2], n[i+3]]; seg(p, b, c, e); p = e; c2 = c; }
  return (this.t = t);
}
at(d) {
  const t = this.table(), L = t[t.length - 1][0];
  if (d >= L) return [t[t.length - 1][1], t[t.length - 1][2] - (d - L)];
  let i = 1; while (t[i][0] < d) i++;
  const a = t[i - 1], b = t[i], u = (d - a[0]) / (b[0] - a[0] || 1);
  return [a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u];
}
fire(c) {
  if (this.state.lives <= 0 || !this.state.orbs.length) { this.setState(this.fresh(this.state.orbs.length ? this.state.level : this.state.level + 1)); return; }
  this.setState({ shots: this.state.shots.concat([{ c: c, d: -70 }]), n: this.state.n + 1, started: true });
  if (!this.timer) this.timer = setInterval(() => this.step(0.03), 30);
}
step(dt) {
  const s = this.state;
  let orbs = s.orbs.map(o => ({ c: o.c, d: o.d - 14 * dt })), lives = s.lives, streak = s.streak, score = s.score;
  const time = orbs.length ? s.time + dt : s.time;
  const shots = [], pops = s.pops.map(f => Object.assign({}, f, { t: f.t + 1 })).filter(f => f.t < 10);
  s.shots.forEach(q => {
    const d = q.d + 560 * dt, front = orbs[0];
    if (front && d >= front.d - 36) {
      const ok = front.c === q.c;
      let pts = 0;
      if (ok) { orbs = orbs.slice(1); streak++; pts = 100 * (1 + Math.floor(streak / 5)); score += pts; } else { lives--; streak = 0; }
      pops.push({ d: front.d, c: q.c, ok: ok, pts: pts, t: 0 });
    } else shots.push({ c: q.c, d: d });
  });
  if (orbs[0] && orbs[0].d <= 0) { pops.push({ d: 0, c: orbs[0].c, ok: false, pts: 0, t: 0 }); orbs = orbs.slice(1); lives--; streak = 0; }
  this.setState({ orbs: orbs, shots: shots, pops: pops, lives: lives, streak: streak, score: score, time: time });
  if (lives <= 0 || (!orbs.length && !pops.length)) this.componentWillUnmount();
}
componentWillUnmount() { clearInterval(this.timer); this.timer = null; }`;
const dots = (list, op, bd) => `<sc-for list="{{ ${list} }}" as="o" hint-placeholder-count="3"><span style="position: absolute; left: {{ o.x }}px; top: {{ o.y }}px; width: {{ o.s }}px; height: {{ o.s }}px; box-sizing: border-box; border: ${bd}; border-radius: 50%; background: {{ o.bg }}; opacity: ${op}"></span></sc-for>`;
const hud = inner => `<div style="display: flex; align-items: center; gap: 4px; height: 38px; padding: 0 10px; border-radius: 999px; background: rgba(30,10,70,.82); border: 2px solid #fff; color: #fff; font-weight: 700; font-size: 16px">${inner}</div>`;
board('Jogo', 'Jogo', `${bg('campo')}
<svg aria-hidden="true" width="390" height="844" style="position: absolute; inset: 0" fill="none" stroke-linecap="round"><path d="${TRACK}" stroke="rgba(20,8,50,.28)" stroke-width="58" transform="translate(0 7)"/><path d="${TRACK}" stroke="#fff" stroke-width="56"/><path d="${TRACK}" stroke="#b45cff" stroke-width="47"/><path d="${TRACK}" stroke="#e7d6ff" stroke-width="41"/></svg>
<div style="position: absolute; left: 125px; top: 554px; width: 140px; height: 140px; transform-origin: 50% 90%; animation: {{ anim }} .34s ease-out"><div style="position: relative; width: 140px; height: 140px; overflow: hidden"><img src="${url('lanc')}" alt="Lançador" style="position: absolute; max-width: none; width: ${1536 * 140 / 430}px; height: ${1024 * 140 / 430}px; left: {{ lx }}px; top: {{ ly }}px"></div></div>
${dots('trail', '{{ o.o }}', '0')}${dots('orbs', 1, '3px solid ' + INK)}${dots('shots', 1, '3px solid #fff')}
<sc-for list="{{ pops }}" as="f" hint-placeholder-count="0"><span style="position: absolute; left: {{ f.x }}px; top: {{ f.y }}px; width: {{ f.s }}px; height: {{ f.s }}px; box-sizing: border-box; border: 6px dotted {{ f.col }}; border-radius: 50%; opacity: {{ f.o }}; display: flex; align-items: center; justify-content: center; white-space: nowrap; color: #fff; ${BUB}; font-size: 28px; ${OUT}">{{ f.txt }}</span></sc-for>
<div style="position: absolute; left: 12px; right: 12px; top: 18px; display: flex; justify-content: space-between; align-items: center">${hud(`<span role="img" aria-label="Vidas" style="display: flex"><span style="display: flex; opacity: {{ h1 }}">${ic('heart', 28)}</span><span style="display: flex; opacity: {{ h2 }}">${ic('heart', 28)}</span><span style="display: flex; opacity: {{ h3 }}">${ic('heart', 28)}</span></span>`)}<button onClick="{{ next }}" aria-label="Ver a próxima fase" style="${candy('yellow', 'height: 38px; padding: 0 10px; font-size: 15px; border-width: 2px')}">Fase {{ level }} ›</button>${hud(ic('clock', 28) + '<span style="min-width: 34px">{{ time }}</span>')}${sq('Pausa', line(PAUSE), 'Pausar')}</div>
<div style="position: absolute; left: 12px; top: 68px">${hud(gradStar(24) + '{{ score }}')}</div>
<div style="position: absolute; left: 0; right: 0; top: 118px; padding-right: 16px; text-align: right; color: #fff; font-size: 16px; font-weight: 700; ${OUT}">{{ msg }}</div>
<div style="position: absolute; left: 20px; right: 20px; top: 696px; display: flex; justify-content: space-between">${gameBtn(0, 'red', 'vermelho')}${gameBtn(1, 'green', 'verde')}${gameBtn(2, 'blue', 'azul')}</div>
<div style="position: absolute; left: 0; right: 0; top: 795px; display: flex; justify-content: center; gap: 22px">${pow('bomb', 2, 'Usar bomba')}${pow('clock', 1, 'Usar câmera lenta')}${pow('joker', 3, 'Usar coringa')}</div>`, gameLogic, gameClass);

// pausa e telas de resultado
board('Pausa', 'Pausa', bg('campo', .65) + col(`<div style="flex: 1; display: flex; flex-direction: column; justify-content: center">${bubble('Pausado', 56, 'text-align: center; margin-bottom: 14px')}${panel(`<div style="display: flex; flex-direction: column; gap: 20px">${big('Jogo', 'Continuar')}${big('Jogo', 'Reiniciar', 'yellow')}${big('Ajustes', 'Ajustes', 'blue')}${big('Mapa', 'Sair para o mapa', 'purple')}</div>`, 'padding: 26px 24px 32px')}</div>`));
const wood = `<div style="position: absolute; inset: 0; background: radial-gradient(circle at 50% 35%, rgba(255,190,60,.55), rgba(0,0,0,0) 60%), repeating-linear-gradient(180deg, rgba(0,0,0,0) 0 92px, rgba(40,10,20,.45) 92px 96px, rgba(255,255,255,.10) 96px 99px), linear-gradient(180deg, #6b1f4a, #b4551a 45%, #6b1f4a)"></div>`;
const result = ({ level, stars, title, time, label, score, cta, k }) => wood + col(`<div style="display: flex; justify-content: space-between; align-items: center">${sq('Mapa', line(BACK), 'Voltar ao mapa', 'white')}<div style="${candy('yellow', 'min-height: 46px; padding: 0 26px; font-size: 20px; cursor: default')}">${level}</div>${sq('Ajustes', gear, 'Ajustes', 'white')}</div>
<div style="display: flex; justify-content: center; align-items: flex-end; margin: 40px 0 -62px; position: relative; z-index: 1">${gradStar(108, stars > 0)}<span style="margin: 0 -6px 26px">${gradStar(144, stars > 1)}</span>${gradStar(108, stars > 2)}</div>
${panel(`<div style="display: flex; flex-direction: column; align-items: center; gap: 12px; padding-top: 44px">${bubble(title, 40)}<div style="display: flex; align-items: center; gap: 10px; ${BUB}; font-size: 56px; line-height: 1">${ic('clock', 54)}${time}</div><div style="align-self: stretch; border-radius: 30px; background: #e6defb; box-shadow: inset 0 5px 0 #c9bcee; padding: 14px; text-align: center"><div style="font-size: 15px; font-weight: 700">${label}</div><div style="${BUB}; font-size: 48px; line-height: 1.1">${score}</div></div></div>`)}
<div style="margin: -4px 30px 0">${big('Jogo', cta, k, 'min-height: 72px; font-size: 28px')}</div>
<div style="flex: 1"></div>
<div style="display: flex; justify-content: space-between; padding: 0 6px">${[['bomb', 2, 'red', 'Bomba'], ['clock', 1, 'blue', 'Câmera lenta'], ['joker', 3, 'purple', 'Coringa'], ['heart', 1, 'green', 'Vida extra']].map(([i, n, c, l]) => link('Loja', ic(i, 50) + badge(n), candy(c, 'position: relative; width: 66px; height: 66px; border-radius: 50%'), l)).join('')}</div>`);
board('Vitoria', 'Vitória', result({ level: 'Fase 8', stars: 2, title: 'Mandou bem!', time: '19s', label: 'PONTUAÇÃO TOTAL', score: '2.150', cta: 'Próxima fase', k: 'green' }));
board('Derrota', 'Derrota', result({ level: 'Fase 8', stars: 0, title: 'Quase lá!', time: '27s', label: 'FALTARAM', score: '4 bolinhas', cta: 'Tentar de novo', k: 'yellow' }));

// loja
const buy = (inner, k = 'green') => `<button style="${candy(k, 'min-height: 40px; padding: 0 10px; font-size: 16px; border-radius: 16px; border-width: 2px; gap: 2px')}">${inner}</button>`;
const item = (i, name, desc, price) => panel(`<div style="display: flex; align-items: center; gap: 12px">${ic(i, 60)}<div style="flex: 1; display: flex; flex-direction: column"><strong style="font-size: 19px">${name}</strong><span style="font-size: 13px">${desc}</span></div>${buy(ic('coin', 24) + price)}</div>`, 'padding: 10px 14px; border-radius: 24px');
const pack = (i, qty, price) => panel(`<div style="display: flex; flex-direction: column; align-items: center; gap: 6px">${ic(i, 84)}<strong style="${BUB}; font-size: 30px; line-height: 1.1">${qty}</strong>${buy(price)}</div>`, 'padding: 10px; border-radius: 24px');
const tab = (i, label) => `<button onClick="{{ t${i} }}" aria-pressed="{{ on${i} }}" style="${candy('yellow', 'flex: 1; min-height: 46px; font-size: 18px')}; opacity: {{ o${i} }}">${label}</button>`;
const grid = inner => `<div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 18px">${inner}</div>`;
board('Loja', 'Loja', bg('lagoa', .35) + col(`${top('Loja')}
<div style="display: flex; gap: 10px">${tab(0, 'Poderes')}${tab(1, 'Gemas')}${tab(2, 'Moedas')}</div>
<sc-if value="{{ on0 }}" hint-placeholder-val="{{ true }}"><div style="display: flex; flex-direction: column; gap: 16px">${item('bomb', 'Bomba', 'Estoura 3 da frente', '150')}${item('clock', 'Câmera lenta', 'Fila lenta por 8 s', '120')}${item('joker', 'Coringa', 'Acerta qualquer cor', '100')}${item('heart', 'Vida extra', 'Mais uma vida', '200')}</div></sc-if>
<sc-if value="{{ on1 }}" hint-placeholder-val="{{ false }}">${grid([20, 60, 150, 400].map(q => pack('gem', q, '[PREÇO]')).join(''))}</sc-if>
<sc-if value="{{ on2 }}" hint-placeholder-val="{{ false }}">${grid([['500', 5], ['1.500', 12], ['4.000', 30], ['10.000', 70]].map(([q, g]) => pack('coin', q, ic('gem', 24) + g)).join(''))}</sc-if>`, 14, '18px 18px 90px') + nav('Loja'),
  `const t = this.state ? this.state.tab : 0;
const v = {};
[0, 1, 2].forEach(i => { v['on' + i] = t === i; v['o' + i] = t === i ? 1 : .6; v['t' + i] = () => this.setState({ tab: i }); });
return v;`, 'state = { tab: 0 };');

// prêmios e missões (offline)
const mission = (i, name, pct, txt, reward) => `<div style="display: flex; align-items: center; gap: 10px">${ic(i, 46)}<div style="flex: 1; display: flex; flex-direction: column; gap: 4px"><strong style="font-size: 15px">${name}</strong><div style="height: 14px; border-radius: 999px; background: #d8cdf5; overflow: hidden"><div style="width: ${pct}%; height: 100%; background: #27b83a"></div></div><span style="font-size: 12px">${txt}</span></div><div style="display: flex; align-items: center; font-weight: 700; font-size: 15px">${ic('coin', 24)}${reward}</div></div>`;
board('Premios', 'Prêmios e missões', bg('jardim', .5) + col(`${top('Prêmios')}
${panel(`<strong style="font-size: 18px">Presente diário · dia 3 de 7</strong><div style="display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 8px; margin: 10px 0 18px">${[['coin', '1'], ['coin', '2'], ['gift', '3'], ['joker', '4'], ['coin', '5'], ['bomb', '6'], ['gem', '7']].map(([i, d]) => `<div style="display: flex; flex-direction: column; align-items: center; border-radius: 16px; padding: 4px; background: ${d === '3' ? '#ffd11a' : '#e6defb'}; opacity: ${d < '3' ? .5 : 1}">${ic(i, 40)}<span style="font-size: 12px; font-weight: 700">Dia ${d}</span></div>`).join('')}</div><div style="display: grid">${buy('Pegar presente')}</div>`)}
${panel(`<div style="display: flex; flex-direction: column; gap: 14px"><strong style="font-size: 18px">Missões de hoje</strong>${mission('joker', 'Estoure 50 bolinhas', 70, '35 de 50', 60)}${mission('clock', 'Vença em menos de 20 s', 100, 'Concluída', 80)}${mission('trophy', 'Faça 10 acertos seguidos', 40, '4 de 10', 100)}</div>`)}`, 14, '18px 18px 90px') + nav('Premios'));

// perfil
const stat = (i, v, l) => panel(`<div style="display: flex; flex-direction: column; align-items: center">${i}<strong style="${BUB}; font-size: 38px; line-height: 1.2">${v}</strong><span style="font-size: 14px">${l}</span></div>`, 'padding: 14px');
const have = (i, n, q) => `<div style="display: flex; align-items: center; gap: 12px">${ic(i, 44)}<span style="flex: 1; font-size: 18px; font-weight: 600">${n}</span><strong style="${BUB}; font-size: 30px">×${q}</strong></div>`;
board('Painel', 'Meu perfil', bg('lagoa', .4) + col(`${top('Meu perfil')}
${grid(stat(gradStar(56), '19/90', 'estrelas') + stat(ic('trophy', 56), '12.480', 'melhor pontuação'))}
${panel(`<div style="display: flex; flex-direction: column; gap: 10px"><strong style="font-size: 19px">Meus poderes</strong>${have('bomb', 'Bomba', 2)}${have('clock', 'Câmera lenta', 1)}${have('joker', 'Coringa', 3)}${have('heart', 'Vida extra', 1)}</div>`)}
<div style="flex: 1"></div>${big('Jogo', 'Continuar')}`, 16));

// ajustes
const sw = (i, label) => `<div style="display: flex; align-items: center; justify-content: space-between; gap: 12px"><span style="font-size: 20px; font-weight: 600">${label}</span><button role="switch" aria-checked="{{ on${i} }}" aria-label="${label}" onClick="{{ t${i} }}" style="width: 74px; height: 44px; border-radius: 999px; border: 3px solid #fff; padding: 2px; cursor: pointer; display: flex; justify-content: {{ j${i} }}; background: {{ c${i} }}; box-shadow: 0 3px 0 #8f7fc4"><span style="width: 34px; height: 34px; border-radius: 50%; background: #fff; box-shadow: 0 2px 4px rgba(0,0,0,.4)"></span></button></div>`;
board('Ajustes', 'Ajustes', bg('jardim', .5) + col(`${top('Ajustes')}
${panel(`<div style="display: flex; flex-direction: column; gap: 22px">${sw(0, 'Música')}${sw(1, 'Efeitos')}${sw(2, 'Vibração')}${sw(3, 'Modo daltônico')}</div>`, 'padding: 24px')}
${panel('<p style="margin: 0; font-size: 15px">O modo daltônico põe um símbolo em cada cor.</p>')}`),
  `const on = this.state.on, v = {};
on.forEach((x, i) => { v['on' + i] = x; v['j' + i] = x ? 'flex-end' : 'flex-start'; v['c' + i] = x ? '#27b83a' : '#a9a1c4'; v['t' + i] = () => this.setState({ on: on.map((y, k) => k === i ? !y : y) }); });
return v;`, 'state = { on: [true, true, true, false] };');

// opções de logo
board('Logo', 'Logo', bg('jardim', .55) + col(`${bubble('Logo Zupt', 52, 'text-align: center')}<div style="display: flex; justify-content: center; padding: 30px 0">${wordmark(140)}</div>${panel(`<svg role="img" aria-label="Logo Zupt" width="100%" viewBox="0 0 600 260">${LOGO.sym.tubo}${LOGO.word}</svg>`, 'padding: 22px')}<div style="display: flex; justify-content: center; align-items: center; gap: 22px">${[140, 76, 48].map(s => `<div role="img" aria-label="Ícone do app em ${s} pixels" style="width: ${s}px; height: ${s}px; border-radius: ${s * .24}px; background: linear-gradient(180deg, #b45cff, #5a14b8); display: flex; align-items: center; justify-content: center"><svg aria-hidden="true" width="${s * .82}" height="${s * .82}" viewBox="0 0 256 256">${LOGO.sym.tubo}</svg></div>`).join('')}</div>`, 30, '40px 24px'));

board('Lancadores', 'Lançadores', bg('campo', .5) + col(`${bubble('Lançadores', 48, 'text-align: center')}${grid(['Barril · fase 1', 'Pedra · fase 2', 'Neon · fase 3', 'Coral · fase 4', 'Cristal · fase 5', 'Circo · fase 6'].map((n, i) => panel(`<div style="display: flex; flex-direction: column; align-items: center"><div style="position: relative; width: 140px; height: 140px; overflow: hidden"><img src="${url('lanc')}" alt="${n}" style="position: absolute; max-width: none; width: ${1536 * 140 / 430}px; height: ${1024 * 140 / 430}px; left: ${-(LAUNCH[i][0] - 215) * 140 / 430}px; top: ${-(LAUNCH[i][1] - 80) * 140 / 430}px"></div><strong style="font-size: 16px">${n}</strong></div>`, 'padding: 10px')).join(''))}<p style="margin: 0; color: #fff; text-align: center; font-size: 15px; font-weight: 600">O desenho muda a cada fase e o ciclo se repete.</p>`, 20));

// índice do canvas
const rows = [['Loading', 'Main', 'Mapa', 'Jogo'], ['Pausa', 'Vitoria', 'Derrota', 'Loja'], ['Premios', 'Painel', 'Ajustes', 'Logo'], ['Lancadores']];
const titles = { Loading: 'Carregando', Main: 'Painel principal', Mapa: 'Mapa', Jogo: 'Jogo (jogável)', Pausa: 'Pausa', Vitoria: 'Vitória', Derrota: 'Derrota', Loja: 'Loja', Premios: 'Prêmios', Painel: 'Perfil', Ajustes: 'Ajustes', Logo: 'Logo', Lancadores: 'Lançadores' };
const boards = {}, order = [];
rows.forEach((r, y) => r.forEach((n, x) => { const f = n + '.dc.html'; order.push(f); boards[f] = { x: x * 470, y: y * 964, w: 390, h: 844, title: titles[n], ...(['Loading', 'Logo', 'Lancadores'].includes(n) ? {} : { is_interactive: true }) }; }));
fs.writeFileSync(path.join(out, 'canvas.json'), JSON.stringify({ v: 3, createdOnFiles: { v: 1, at: '2026-12-17T14:05:00Z' }, title: 'Zupt - telas do jogo', launch: { view: 'canvas' }, pages: [], boards, order, notes: {}, designSystems: [] }));

// autoverificação da regra + prévia local das telas
const load = n => {
  const h = fs.readFileSync(path.join(out, n + '.dc.html'), 'utf8');
  const code = h.split('data-dc-script')[1].split('>').slice(1).join('>').split('</script>')[0];
  const K = new Function('DCLogic', 'setInterval', 'clearInterval', code + '; return Component;')(class { setState(s) { Object.assign(this.state, s); } }, () => 1, () => {});
  const c = new K({}); c.props = {};
  return { h, c, K };
};
const run = color => { const g = load('Jogo').c; g.state.shots = []; g.fire(color); g.step(.03); assert.equal(g.state.orbs.length, 12, 'o tiro leva tempo'); for (let i = 0; i < 60; i++) g.step(.03); return g; };
assert.equal(load('Jogo').c.fresh(9).level, 9);
let g = run(2); assert.equal(g.state.orbs.length, 11); assert.equal(g.state.lives, 3); assert.equal(g.state.score, 100);
g = run(0); assert.equal(g.state.orbs.length, 12); assert.equal(g.state.lives, 2);
assert.deepEqual([10, 14, 15, 22, 23].map(t => g.stars(t)), [3, 3, 2, 2, 1]);
assert.equal(starsFor(5, [14, 22]), 3);

const get = (v, k) => k.split('.').reduce((o, p) => o[p], v);
const fill = (s, v) => s.replace(/\{\{ ([\w.]+) \}\}/g, (_, k) => get(v, k));
const shots = order.map(f => {
  const { h, c } = load(f.replace('.dc.html', ''));
  const vals = c.renderVals();
  let body = h.split('</helmet>')[1].split('</x-dc>')[0];
  body = body.replace(/<sc-if value="\{\{ (\w+) \}\}"[^>]*>([\s\S]*?)<\/sc-if>/g, (_, k, inner) => vals[k] ? inner : '');
  body = body.replace(/<sc-for list="\{\{ (\w+) \}\}" as="(\w+)"[^>]*>([\s\S]*?)<\/sc-for>/g, (_, k, as, inner) => vals[k].map(it => fill(inner, { ...vals, [as]: it })).join(''));
  body = fill(body, vals);
  for (const n in IMG) body = body.split(url(n)).join('../assets/v2/' + IMG[n][1] + '.png');
  return `<figure style="margin:0"><figcaption style="font:600 16px sans-serif;color:#fff;padding:4px">${titles[f.replace('.dc.html', '')]}</figcaption>${body}</figure>`;
});
fs.mkdirSync(path.join(__dirname, 'preview'), { recursive: true });
const chrome = ['C:/Program Files/Google/Chrome/Application/chrome.exe', 'C:/Program Files (x86)/Google/Chrome/Application/chrome.exe', process.env.LOCALAPPDATA + '/Google/Chrome/Application/chrome.exe'].find(f => fs.existsSync(f));
[0, 1, 2, 3].forEach(i => {
  const file = path.join(__dirname, 'preview', `p${i}.html`);
  fs.writeFileSync(file, `<!doctype html><meta charset="utf-8"><link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Modak&family=Fredoka:wght@500;600;700&display=swap"><style>body{margin:0;background:#222;display:flex;gap:16px;padding:8px}${ZCSS.replace('zrun 6s linear infinite', 'none')}</style>${shots.slice(i * 4, i * 4 + 4).join('')}`);
  cp.execFileSync(chrome, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--window-size=1624,884', '--virtual-time-budget=8000', '--screenshot=' + path.join(__dirname, 'preview', `p${i}.png`), 'file:///' + file.replace(/\\/g, '/')], { stdio: 'ignore' });
});
console.log('ok', order.length, 'telas');
