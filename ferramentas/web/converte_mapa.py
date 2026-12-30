#!/usr/bin/env python3
"""converte_mapa.py: relevo, cores das terras, flora, caixas de colisão, rios e tabelas do mundo de 6 km.
Uso: converte_mapa.py SAI PRE   (depois: assa_mapa.gd PRE)"""
import json, sys, struct, numpy as np
from scipy.ndimage import gaussian_filter, zoom
from PIL import Image
SAI, PRE = sys.argv[1:3]
X0, Z0, N, PS = -3072, -662, 1537, 4
H = np.fromfile(f'{SAI}/alt.f32', '<f4').reshape(N, N); V = np.fromfile(f'{SAI}/via.f32', '<f4').reshape(N, N)
B = np.fromfile(f'{SAI}/bio.u8', 'u1').reshape(N, N); nomes = json.load(open(f'{SAI}/bio.json'))['nomes']
T = json.load(open(f'{SAI}/tabelas.json'))
# Erva (cor, altura), chão, rocha, flor (cor, quantas), neve, brasa. Cores de aventura: vivas, com a sombra fria.
TERRAS = {
 'miolo': ('9fbb40', 1.25, '7c7b3c', '928c7a', 'f4d84e', .40, 0, 0), 'cidade': ('9fbb40', .8, '7c7b3c', '928c7a', 'f4d84e', .3, 0, 0),
 'breu': ('3f9160', 1.15, '34603f', '5c7a6e', '86e6cc', .22, 0, 0), 'm_neve': ('b9cac4', .35, 'e4edf6', '7d91aa', 'ffffff', 0, 1, 0),
 'm_brasa': ('8a5030', .4, '4c3837', '5c474a', 'ff7a30', 0, 0, 1), 'm_lumes': ('34aaa2', 1.05, '295b6a', '4a7086', '7cf7de', .34, 0, 0),
 'm_reis': ('dcba50', 1.35, 'a98f50', 'b7a47c', 'f8eabc', .2, 0, 0), 'm_roxo': ('a786ca', 1.6, '6a577c', '7b718f', 'b571e4', .62, 0, 0),
 'm_papoila': ('9dba4b', 1.25, '7f7b40', 'aa9c7e', 'ea402c', 1, 0, 0), 'm_azul': ('3ea2aa', 1.35, '2e6572', '5a7d86', '88b6ff', .66, 0, 0),
 'm_lua': ('70ba92', 1.1, '4a7b67', '8398a2', 'f2f7ff', .4, 0, 0), 'm_outono': ('dc9c3c', 1.25, '9c6b38', '8d7b67', 'ffc44c', .34, 0, 0),
 'arcos': ('b7c163', .95, '9b9159', 'c6b794', 'fff3cb', .24, 0, 0), 'ossario': ('d4ae5d', .34, 'dbb272', 'cb9c64', 'fff0c0', .04, 0, 0),
 'olhos': ('c45641', .8, '914131', '8b4b43', 'ff6b52', .5, 0, 0), 'penedia': ('cb9c49', .7, 'ba693d', 'c6693d', 'ffc272', .2, 0, 0),
 'sorvedouro': ('8b6dc2', .7, '554b7a', '5d5582', 'c28eff', .3, 0, 0), 'laminas': ('9eb06b', 1.1, '707559', '7b8591', 'c6d2e6', .2, 0, 0),
 'cascatas': ('5dba63', 1.3, '45794b', '6b8b81', 'd2f2ff', .44, 0, 0), 'fontes': ('a8d261', 1.3, '7b9b4b', 'b2aa9a', 'ffbadb', .85, 0, 0),
 'pontes': ('92aa71', 1, '67795b', '7d8b8d', 'd2baf2', .24, 0, 0), 'prumo': ('70a2b6', .8, '4d6b82', '4f6986', '92eaff', .28, 0, 0),
 'geada': ('b9cac4', .35, 'e4edf6', '7d95b2', 'ffffff', 0, 1, 0), 'ilhas': ('4dc6aa', 1.35, '3b8575', '79998d', 'fff2a2', .5, 0, 0),
 'bruma': ('7b9e86', 1.15, '57716b', '677d82', 'c2d6ea', .24, 0, 0)}
cor = lambda s: [int(s[i:i + 2], 16) / 255 for i in (0, 2, 4)]
def var(tipo, a, t='<f4'):
    a = np.ascontiguousarray(a); return struct.pack('<II', tipo, len(a)) + a.astype(t).tobytes()
saida = open(f'{PRE}/mapa.bin', 'wb'); ind = {}
def guarda(nome, b, **q): ind[nome] = dict(em=saida.tell(), n=len(b), **q); saida.write(b)
def imagem(nome, a, f): guarda(nome, np.clip(a * 255 + .5, 0, 255).astype('u1').tobytes(), w=a.shape[1], h=a.shape[0], f=f)

guarda('alt', H.astype('<f4').tobytes()); guarda('via', np.minimum(V * 10, 255).astype('u1').tobytes()); guarda('bio', B.tobytes())
# Cores: cada terra desfaz-se na vizinha em ~40 m.
S = 768; tab = np.array([[*cor(TERRAS[n][0]), min(1, TERRAS[n][1] / 1.6), *cor(TERRAS[n][2]), TERRAS[n][6], *cor(TERRAS[n][3]), TERRAS[n][7], *cor(TERRAS[n][4]), TERRAS[n][5]] for n in nomes], np.float32)
F = tab[B]; F = np.stack([gaussian_filter(F[..., i], 5)[::2, ::2][:S, :S] for i in range(16)], -1)
C = np.fromfile(f'{SAI}/chao.rgb', 'u1').reshape(3072, 3072, 3).astype(np.float32) / 255
# cinza das terras queimadas: tira a erva e escurece o chão
q = np.clip(C[..., 2].reshape(768, 4, 768, 4).mean((1, 3)) * 1.7, 0, 1); F[..., 3] *= 1 - q; F[..., 4:7] = F[..., 4:7] * (1 - q[..., None] * .8) + np.array([.10, .085, .085]) * (q[..., None] * .8)
imagem('relva', F[..., :4], 'RGBA8'); imagem('chao', F[..., 4:8], 'RGBA8'); imagem('rocha', F[..., 8:12], 'RGBA8'); imagem('flor', F[..., 12:16], 'RGBA8')
# Normais e concavidade.
gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) / (2 * PS); gz = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) / (2 * PS); l = 1 / np.sqrt(gx ** 2 + gz ** 2 + 1)
s1, s2, s3 = gaussian_filter(H, 1.6), gaussian_filter(H, 4), gaussian_filter(H, 11); ao = np.clip((s1 - H) * .16 + (s2 - H) * .05 + (s3 - H) * .016, -.4, .6) + .4
via = np.clip(V / 24, 0, 1); imagem('nor', np.stack([-gx * l * .5 + .5, -gz * l * .5 + .5, ao, via], -1), 'RGBA8')
# Um só canal: 0 campo, 0.5 terra batida, 1 calçada.
# ruas da cidade em calçada
from PIL import Image, ImageDraw
ru = json.load(open(f'{PRE}/mundo.json'))['ruas']
im = Image.new('L', (3072, 3072)); dr = ImageDraw.Draw(im); px = lambda n: ((n['x'] - X0) / 2, (n['z'] - Z0) / 2)
dr.rectangle([*px(dict(x=-54, z=-113)), *px(dict(x=54, z=-6))], fill=215)
for a, b in [(ru['n'][i], ru['n'][j]) for i, v in enumerate(ru['viz']) for j in v]: dr.line([px(a), px(b)], fill=255, width=4)
for n in ru['n']: x, y = px(n); dr.ellipse([x - 2, y - 2, x + 2, y + 2], fill=255)
im = gaussian_filter(np.asarray(im, np.float32) / 255, .8); C[..., 1] = np.maximum(C[..., 1], im)
imagem('masc', np.where(C[..., 1] > .12, .5 + .5 * C[..., 1], .5 * C[..., 0]), 'L8')
# Flora: 12 bytes cada, por casas de 64 m.
Q = 96; f = np.fromfile(f'{SAI}/flora.f32', '<f4').reshape(-1, 13); tipos = json.load(open(f'{SAI}/flora.json'))['tipos']
x, z = f[:, 10] - X0, f[:, 12] - Z0; i = np.clip(x // 64, 0, Q - 1).astype(int); k = np.clip(z // 64, 0, Q - 1).astype(int); casa = k * Q + i; o = np.argsort(casa * 64 + f[:, 0], kind='stable')
f, x, z, i, k, casa = f[o], x[o], z[o], i[o], k[o], casa[o]; r = np.zeros(len(f), np.dtype([('x', '<u2'), ('z', '<u2'), ('y', '<u2'), ('g', 'u1'), ('t', 'u1'), ('e', '<u2'), ('a', '<u2')]))
r['x'] = np.clip((x - i * 64) * 512 + 8192, 0, 65535); r['z'] = np.clip((z - k * 64) * 512 + 8192, 0, 65535); r['y'] = np.clip((f[:, 11] + 40) * 160, 0, 65535)
r['g'] = np.round((np.arctan2(-f[:, 3], f[:, 1]) % (2 * np.pi)) / (2 * np.pi) * 256).astype(int) % 256; r['t'] = f[:, 0]; r['e'] = np.hypot(f[:, 1], f[:, 3]) * 4096; r['a'] = f[:, 5] * 4096
guarda('flora', r.tobytes()); guarda('flora_em', np.searchsorted(casa, np.arange(Q * Q + 1)).astype('<i4').tobytes())
# Caixas de colisão, por casas de 32 m (pelo centro; as grandes entram em todas as que tocam).
bx = json.load(open(f'{SAI}/caixas.json')); l = []; W = 192
for b in bx:
    if not b[6] & 1 or abs(b[0]) > 3100: continue
    a = b[:6] + [float(b[6] >> 1 & 1)]
    for kk in range(int((b[4] - Z0) // 32), int((b[5] - Z0) // 32) + 1):
        for ii in range(int((b[0] - X0) // 32), int((b[1] - X0) // 32) + 1):
            if 0 <= kk < W and 0 <= ii < W: l.append([kk * W + ii] + a)
l = np.array(l, np.float32); l = l[np.argsort(l[:, 0], kind='stable')]; guarda('caixas', l[:, 1:].astype('<f4').tobytes()); guarda('caixas_em', np.searchsorted(l[:, 0], np.arange(W * W + 1)).astype('<i4').tobytes())
print('caixas', len(l), 'flora', len(f))
# Rios: fitas com a corrente ao longo de v; a cor leva a terra e o declive.
import collections
rios = []; AG = dict(padrao='1f7f8c', olhos='7a2a20', brasa='3a2a24', lumes='1fb0a8', breu='1c6a58', roxo='54479a', geada='4aa6c8', neve='4aa6c8', ossario='3f9c90', ilhas='22b0a0')
for R in T['core-rios-fixos']['RIOS_FIXOS'] if isinstance(T['core-rios-fixos']['RIOS_FIXOS'], list) else T['core-rios']['RIOS']:
    P = R['pts']; q = []; c = lambda i: P[max(0, min(len(P) - 1, i))]
    for a in range(len(P) - 1):
        p0, p1, p2, p3 = c(a - 1), c(a), c(a + 1), c(a + 2)
        for t in (0, .5):
            g = lambda j: .5 * (2 * p1[j] + (p2[j] - p0[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t * t + (3 * p1[j] - p0[j] - 3 * p2[j] + p3[j]) * t ** 3)
            q.append([g(0), g(1), p1[2] + (p2[2] - p1[2]) * t, p1[3] + (p2[3] - p1[3]) * t])
    q.append(P[-1]); q = np.array([e[:4] for e in q], float); L = 0.0
    for s in range(0, len(q) - 1, 32):
        m = q[s:min(len(q), s + 33)]; v, n, u, u2, co, I = [], [], [], [], [], []
        for a in range(len(m)):
            g = s + a; pa, pb = q[max(0, g - 1)], q[min(len(q) - 1, g + 1)]; d = pb[:2] - pa[:2]; dd = np.hypot(*d) or 1; d = d / dd; w = m[a][3] + 1.4; dc = max(0, pa[2] - pb[2]) / dd
            if a: L += np.hypot(*(m[a][:2] - m[a - 1][:2]))
            gi, gk = int(np.clip((m[a][0] - X0) / PS, 0, N - 1)), int(np.clip((m[a][1] - Z0) / PS, 0, N - 1)); no = nomes[B[gk, gi]].replace('m_', ''); cc = cor(AG.get(no, AG['padrao']))
            for j in range(9):
                e = j / 4 - 1; v.append([m[a][0] - d[1] * e * w, m[a][2], m[a][1] + d[0] * e * w]); n.append([0, 1, 0]); u.append([e * w, L]); u2.append(d); co.append([*cc, min(1, dc * 2)])
                if a and j: b = a * 9 + j; I += [b - 10, b - 1, b - 9, b - 9, b - 1, b]
        v = np.array(v); mid = np.round((v.min(0) + v.max(0)) / 2); mid[1] = 0
        rios.append(dict(o=mid.tolist(), tipo=R.get('tipo', ''), raio=float(np.hypot(*(v.max(0) - v.min(0))[[0, 2]]) / 2), em=[]))
        for b in (var(36, v - mid), var(36, np.array(n)), var(37, np.array(co)), var(35, np.array(u)), var(35, np.array(u2)), var(30, np.array(I), '<i4')): rios[-1]['em'] += [saida.tell(), len(b)]; saida.write(b)
print('rios', len(rios), collections.Counter(r['tipo'] for r in rios))
# Tabelas de lugares, estradas, pontes e luzes.
M, L_ = T['core-mapa'], T['core-longe']; arr = lambda v: [round(float(e), 2) for e in v]
def lug(l, fora): return {k: l[k] for k in ('id', 'nome', 'x', 'z', 'r', 'y', 'fogo', 'altar', 'bioma', 'tipo', 'camada', 'perigo', 'poder', 'loc') if k in l} | {'fora': fora}
mundo = dict(nomes=nomes, tipos=tipos, lugares=[lug(l, False) for l in M['LUGARES']] + [lug(l, True) for l in L_['LONGES']], sitios=M['SITIOS'], regioes=M['REGIOES'], colegios=T['core-colegios']['COLEGIOS'], recantos=T['core-recantos']['RECANTOS'],
  estradas=[[arr(p[:3]) for p in e] for e in M['ESTRADAS']] + [[arr(p[:3]) for p in e] for e in L_['VIAS']], trilhos=[[arr(p[:2]) for p in e] for e in T['core-trilhos']['TRILHOS_PE']],
  pontes=[dict(v=[arr(p[:3]) for p in p_['v']], l=p_['l']) for p_ in T['core-rios']['PONTES']], ruas=M['RUAS'], colunas=M['COLUNAS'], luzes=json.load(open(f'{SAI}/luzes.json')), fogos=T['core']['FOGOS'])
json.dump(mundo, open(f'{PRE}/mundo.json', 'w')); json.dump(dict(blocos=ind, rios=rios), open(f'{PRE}/mapa.json', 'w'))
print({k: len(v) for k, v in mundo.items()}, saida.tell() / 1e6)
# Mapa pintado, para o pergaminho e o minimapa.
s = 1024; hh = zoom(gaussian_filter(H, .8), s / N, order=1)[:s, :s]; g = [zoom(F[..., i], s / S, order=1)[:s, :s] for i in range(16)]; dx, dz = np.gradient(hh)[1], np.gradient(hh)[0]
cl = np.clip(.86 - (dx + dz) * .05, .42, 1.25)[..., None]; ro = np.clip((np.hypot(dx, dz) - 3) / 4, 0, 1)[..., None]; r1 = np.stack(g[0:3], -1) * .62 + np.stack(g[4:7], -1) * .38; ne = np.stack([g[7]] * 3, -1); r1 = r1 * (1 - ne) + np.array([.92, .95, .98]) * ne
a = (r1 * (1 - ro) + np.stack(g[8:11], -1) * ro) * cl; ag = np.clip((-.75 - hh) / .6 + .5, 0, 1)[..., None]; pr = np.clip((-.75 - hh) / 6, 0, 1)[..., None]; a = a * (1 - ag) + (np.array([.42, .72, .74]) * (1 - pr) + np.array([.16, .42, .56]) * pr) * ag
im = Image.fromarray(np.clip(a * 255, 0, 255).astype('u1')).resize((2048, 2048), Image.BICUBIC); from PIL import ImageDraw; d = ImageDraw.Draw(im); e = 2048 / (N * PS); p2 = lambda p: ((p[0] - X0) * e, (p[1] - Z0) * e)
for rr in T['core-rios']['RIOS']:
    if rr.get('tipo') != 'lava': d.line([p2(p) for p in rr['pts']], fill=(58, 142, 160), width=4)
for es, wd, co in ((mundo['trilhos'], 2, (196, 170, 112)), (mundo['estradas'], 5, (120, 92, 58)), (mundo['estradas'], 3, (232, 208, 150))):
    for p in es: d.line([p2(q) for q in p], fill=co, width=wd, joint='curve')
im.resize((1024, 1024), Image.LANCZOS).save(f'{PRE}/mapa.png')
