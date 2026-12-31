#!/usr/bin/env python3
"""converte.py: passa os ficheiros crus do jogo web para blocos que o Godot lê de uma vez (bytes_to_var).
Uso: converte.py SAI PRE   (SAI: o que exporta.js escreveu; PRE: pasta de passagem lida por assa.gd)"""
import json, sys, struct, collections, numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
SAI, PRE = sys.argv[1:3]
V2, V3, COR, I32 = 35, 36, 37, 30


def var(tipo, a):
    a = np.ascontiguousarray(a)
    n = len(a)
    return struct.pack('<II', tipo, n) + a.astype('<i4' if tipo == I32 else '<f4').tobytes()


class Malha:
    def __init__(s, P, N, K, C, U, I): s.P, s.N, s.K, s.C, s.U, s.I = P, N, K, C, U, I

    def blocos(s):
        c = np.concatenate([s.C[:, :3] / 255.0, ((s.K * 8) / 255.0)[:, None]], 1)
        return [var(V3, s.P), var(V3, s.N), var(COR, c), var(V2, s.U), var(I32, s.I.reshape(-1, 3)[:, ::-1].reshape(-1))]


def junta(l):
    b, I = 0, []
    for m in l: I.append(m.I + b); b += len(m.P)
    return Malha(*[np.concatenate([getattr(m, q) for m in l]) for q in 'PNKCU'], np.concatenate(I))


def pedacos(m):
    """Cada peça solta (caixa, tubo, telhado) e o seu tamanho."""
    _, w = np.unique(np.round(m.P * 200).astype(np.int64), axis=0, return_inverse=True)
    w = w.reshape(-1); T = w[m.I].reshape(-1, 3); n = w.max() + 1
    g = coo_matrix((np.ones(len(T) * 2), (np.r_[T[:, 0], T[:, 1]], np.r_[T[:, 1], T[:, 2]])), (n, n))
    k, r = connected_components(g, False); q = r[T[:, 0]]
    lo = np.full((k, 3), 1e9); hi = np.full((k, 3), -1e9); rv = r[w]
    for e in range(3): np.minimum.at(lo[:, e], rv, m.P[:, e]); np.maximum.at(hi[:, e], rv, m.P[:, e])
    return q, np.linalg.norm(hi - lo, axis=1)


def so(m, tris):
    I = m.I.reshape(-1, 3)[tris].reshape(-1); u, v = np.unique(I, return_inverse=True)
    return Malha(m.P[u], m.N[u], m.K[u], m.C[u], m.U[u], v.reshape(-1))


ind = json.load(open(f'{SAI}/obras.json')); lotes = {}
def le(e):
    b = lotes.setdefault(e['lote'], np.memmap(f"{SAI}/obras{e['lote']}.bin", np.uint8, 'r')); o, n = e['em'], e['n']
    def f(t, q, k):
        nonlocal o
        t = np.dtype(t); a = np.frombuffer(b[o:o + n * k * t.itemsize].tobytes() if q is None else b[o:o + q * t.itemsize].tobytes(), t); o += a.nbytes; return a
    P = f('<f4', None, 3).reshape(-1, 3); R = f('i1', None, 4).reshape(-1, 4); C = f('u1', None, 4).reshape(-1, 4); U = f('<f4', None, 2).reshape(-1, 2); I = f('<u4', e['i'], 1).astype(np.int64)
    return Malha(P, R[:, :3] / 127.0, R[:, 3].astype(int), C, U, I)


saida, peças = open(f'{PRE}/malhas.bin', 'wb'), []
def guarda(m):
    r = []
    for b in m.blocos(): r += [saida.tell(), len(b)]; saida.write(b)
    return r


def poe(nome, m, **q):
    meio, r = (m.P.min(0) + m.P.max(0)) / 2, None
    o = np.array([round(float(meio[0])), 0, round(float(meio[2]))]); m.P = (m.P - o).astype(np.float32)
    pe, d = pedacos(m); luz = m.K[m.I.reshape(-1, 3)[:, 0]] == 5; t = {'nome': nome, 'o': o.tolist(), 'perto': guarda(m), **q}
    n = len(m.I) // 3
    for k, corte in (('meio', 1.7), ('longe', 5.0)):
        s = (d[pe] > corte) | (luz & (k == 'meio')); a = so(m, s)
        if s.sum() < n * 0.8 and s.sum() > 8: t[k] = guarda(a); n = int(s.sum())
    t['tris'] = len(m.I) // 3; t['alto'] = float(m.P[:, 1].max()); t['baixo'] = float(m.P[:, 1].min()); peças.append(t)


fixas = collections.defaultdict(list); dentro = []; conta = collections.Counter()
for e in ind:
    if e['i'] < 3: continue
    m = le(e)
    if e['t'] == 'obra':
        if e.get('pos'): m.P = m.P + np.array(e['pos'], np.float32)
        poe(f"o{e['o']:03d}", m, longe_m=e['longe'], lugar=e['o'])
    elif e['t'] == 'fixa':
        c = (m.P.min(0) + m.P.max(0)) / 2
        if e['pai'] == 'Group' or not e['ver'] or c[0] == 1450: continue  # arcas, melhorias e a barca têm vida própria
        if abs(c[0]) > 3100: dentro.append(m); conta['dentro ' + e['k'][:12]] += 1; continue
        conta['fixa ' + e['k'][:12]] += 1; print('fixa', e['k'][:14], e['pai'], e['ver'], c.round(1).tolist(), (m.P.max(0) - m.P.min(0)).round(1).tolist(), len(m.I) // 3) if len(m.P) > 1500 else None
        fixas[(e['k'][:5], int(c[0] // 256), int(c[2] // 256))].append(m)
for i, (k, l) in enumerate(sorted(fixas.items(), key=lambda q: q[0])): poe(f'f{i:03d}', junta(l), longe_m=600, liso=k[0] != 'obra')
json.dump({'pecas': peças}, open(f'{PRE}/malhas.json', 'w')); print(len(peças), sum(p['tris'] for p in peças), conta, saida.tell() / 1e6)
if dentro: print('dentro', [((m.P.min(0) + m.P.max(0)) / 2).round().tolist() for m in dentro][:3])
