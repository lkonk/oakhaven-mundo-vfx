// cidades.js: ergue no jogo web as cinco fortalezas (Penhalta, Rubral, Vidral, Altalua, Carvalhosa) e escreve as malhas e as caixas.
// Uso: SAI=pasta node cidades.js   (depois: converte.py, assa.gd e junta_cidades.gd)
const { abre } = require('./base.js');
(async () => {
  const { p, fecha } = await abre({ entra: false });
  await p.waitForFunction(() => window.b1 && !b1.hidden && !b1.disabled, null, { timeout: 240000, polling: 500 });
  const r = await p.evaluate(async () => {
    const manda = (n, b) => fetch('/' + n, { method: 'POST', body: b }), url = performance.getEntriesByType('resource').map((e) => e.name).find((e) => /world-marca\.js/.test(e)) ?? '/src/world-marca.js', W = await import(url), jogo = window.jogo;
    const C = jogo.cena, D = C.cidade, S = C.sol, ind = [], pes = []; let pv = 0, lote = 0;
    const poe = (g, op) => { const A = g.attributes, n = A.position.count, P = new Float32Array(n * 3), R = new Int8Array(n * 4), K = new Uint8Array(n * 4), U = new Float32Array(n * 2), mm = op.mat, v = { x: 0, y: 0, z: 0 }; const V3 = A.position.constructor; const VV = new (D.obra && C.s.position.constructor)(), NV = VV.clone(), nm = mm && new (C.s.normalMatrix.constructor)().getNormalMatrix(mm);
      for (let i = 0; i < n; i++) { VV.fromBufferAttribute(A.position, i); if (mm) VV.applyMatrix4(mm); P[i * 3] = VV.x; P[i * 3 + 1] = VV.y; P[i * 3 + 2] = VV.z; if (A.normal) { NV.fromBufferAttribute(A.normal, i); if (nm) NV.applyMatrix3(nm).normalize(); R[i * 4] = NV.x * 127; R[i * 4 + 1] = NV.y * 127; R[i * 4 + 2] = NV.z * 127; } R[i * 4 + 3] = A.pad ? A.pad.getX(i) : 0; if (A.color) { const f = (c) => 255 * Math.pow(Math.min(1, Math.max(0, c)), 1 / 2.2) + 0.5; K[i * 4] = f(A.color.getX(i)); K[i * 4 + 1] = f(A.color.getY(i)); K[i * 4 + 2] = f(A.color.getZ(i)); } else K.fill(255, i * 4, i * 4 + 4); if (A.uv) { U[i * 2] = A.uv.getX(i); U[i * 2 + 1] = A.uv.getY(i); } }
      const I = g.index ? Uint32Array.from(g.index.array) : Uint32Array.from({ length: n }, (_, i) => i); ind.push({ ...op, mat: undefined, lote, em: pv, n, i: I.length }); for (const b of [P, R, K, U, I]) { pes.push(b.buffer); pv += b.byteLength; } };
    const chave = (m) => { let q = ''; try { q = m.material.customProgramCacheKey?.() ?? ''; } catch (e) {} return q; }, todas = () => { const l = new Set(); C.s.traverse((m) => m.isMesh && l.add(m)); return l; }, solos = () => { const l = new Set(); for (const g of S.g.values()) for (const c of g) l.add(c); return l; };
    const cx = [], luzes = [], conta = {};
    for (let k = 0; k < 5; k++) {
      const a = todas(), b = solos(), nb = new Set(C.brasas); const E = W.erguePenha(C, k); C.s.updateMatrixWorld(true); const fora = new Set(); const visto = new Set(), cava = (v, d) => { if (!v || typeof v !== 'object' || d > 4 || visto.has(v)) return; visto.add(v); if (v.isObject3D) return v.traverse((q) => fora.add(q)); for (const q of Object.values(v)) cava(q, d + 1); }; for (const q of [E.grade, E.portas, E.pedregulhos, E.arcas]) cava(q, 0);
      for (const m of todas()) { if (a.has(m) || fora.has(m) || m.isSkinnedMesh) continue; const c = chave(m), n = c + '|' + (m.isInstancedMesh ? 'inst' + m.count : ''); conta[n] = (conta[n] ?? 0) + 1; if (c !== 'obra' && !/^mfalse/.test(c)) continue; if (c.includes('true')) continue;
        if (m.isInstancedMesh) { if (m.count < 400) for (let i = 0; i < m.count; i++) { const w = m.matrixWorld.clone(), q = m.matrixWorld.clone(); m.getMatrixAt(i, q); poe(m.geometry, { t: 'obra', o: 900 + k, k: c, longe: 700, mat: w.multiply(q) }); } continue; }
        if (m.visible) poe(m.geometry, { t: 'obra', o: 900 + k, k: c, longe: 700, mat: m.matrixWorld.clone() }); }
      for (const c of solos()) if (!b.has(c)) cx.push([c.x0, c.x1, c.y0, c.y1, c.z0, c.z1].map((v) => +v.toFixed(2)).concat((c.on ? 1 : 0) + (c.cam ? 2 : 0), k));
      for (const l of C.brasas) if (!nb.has(l)) luzes.push({ x: l.x, y: l.y, z: l.z, c: l.c, f: l.forca, r: l.raio, k });
      E.desfaz();
    }
    await manda('obras0.bin', new Blob(pes)); await manda('obras.json', JSON.stringify(ind)); await manda('caixas.json', JSON.stringify(cx)); await manda('luzes.json', JSON.stringify(luzes));
    return { pecas: ind.length, caixas: cx.length, luzes: luzes.length, conta };
  });
  console.log(JSON.stringify(r).slice(0, 1500)); await fecha();
})();
