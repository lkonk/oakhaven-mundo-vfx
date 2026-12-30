// base.js — abre o jogo web sem janela, com o Three.js local, e devolve a página pronta a ser lida.
const { chromium } = require('playwright'), fs = require('fs'), http = require('http'), path = require('path');
const WEB = process.env.WEB || '/home/user/game-/jogo_web', TRES = process.env.TRES || '/tmp/w/node_modules/three';
const SAI = process.env.SAI || '/tmp/coz/sai';
const TIPO = { '.js': 'text/javascript', '.html': 'text/html', '.json': 'application/json', '.css': 'text/css', '.webmanifest': 'application/json' };
/** Trocas feitas só na cópia que o navegador recebe: a malha não é esquecida depois de ir para a placa. */
const TROCAS = {
  'world-oficina.js': (s) => s.replace(/\.onUpload\(solta\)/g, ''),
  'core-longe.js': (s) => s + '\nexport { no as noDaGrelha, No as NoDaGrelha };',
  'world-terra.js': (s) => s.replace(/#(semeia|larga|marca)\b/g, '$1_') + '\nexport { TINTAS, TINTA_PEDRA };',
  'world-cidade.js': (s) => s.replace(/#ergue\b/g, 'ergue_').replace(/#apaga\b/g, 'apaga_'),
};
exports.abre = async ({ entra = true } = {}) => {
  const srv = http.createServer((q, r) => {
    if (q.method === 'POST') { const b = []; q.on('data', (d) => b.push(d)); q.on('end', () => { fs.mkdirSync(SAI, { recursive: true }); fs.writeFileSync(path.join(SAI, path.basename(q.url)), Buffer.concat(b)); r.end('ok'); }); return; }
    const u = decodeURIComponent(q.url.split('?')[0]); const f = path.join(WEB, u === '/' ? 'index.html' : u);
    if (!f.startsWith(WEB) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.writeHead(404); return r.end(); }
    let b = fs.readFileSync(f); const t = TROCAS[path.basename(f)]; if (t) b = t(b.toString()); r.writeHead(200, { 'content-type': TIPO[path.extname(f)] || 'application/octet-stream' }); r.end(b);
  }); await new Promise((k) => srv.listen(0, k)); const base = `http://localhost:${srv.address().port}/`;
  const nav = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--js-flags=--max-old-space-size=6000'] });
  const p = await (await nav.newContext({ serviceWorkers: 'block', viewport: { width: 640, height: 360 } })).newPage(); p.setDefaultTimeout(0); p.on('console', (m) => { if (m.text().startsWith('::')) console.log(m.text()); }); p.on('pageerror', (e) => console.log('ERRO', e.stack.slice(0, 400)));
  await p.route('**/*', (r) => { const u = r.request().url(); if (u.startsWith(base)) return r.continue(); const m = u.match(/three@0\.180\.0\/(.*)$/); if (m) return r.fulfill({ body: fs.readFileSync(path.join(TRES, m[1].split('?')[0])), contentType: 'text/javascript', headers: { 'access-control-allow-origin': '*' } }); return r.abort(); });
  await p.goto(base); if (entra) await p.waitForFunction(() => window.b1 && !b1.hidden && !b1.disabled, null, { timeout: 240000, polling: 500 });
  return { p, base, fecha: async () => { await nav.close(); srv.close(); } };
};
