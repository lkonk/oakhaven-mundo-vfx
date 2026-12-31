# Terceira leva: fogo, gelo, água e areia. Correr da raiz:  python ferramentas/personagens/gente_mais.py
import math, random, os, sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Matrix
from inimigos import Boneco, V, TAU
from gente_nova import muda, apaga, saia, longo, chifre, lado_de, DE_PE

X = Matrix.Rotation(math.pi / 2, 3, 'Y')  # anel à volta de um braço
LADOS = ((1, 'l'), (-1, 'r'))


def novo(base='cinzeira', troca=None, corta=None, sem=()):
    b = Boneco(base, sem=sem)
    if troca:
        muda(b, troca)
    if corta:
        apaga(b, corta)
    return b


def membros(b, m, braco=0.05, perna=0.08, lados=6, pernas=True, junta=1.3):
    for lado, k in LADOS:
        cadeias = [('upperarm_', 'lowerarm_', 'hand_', braco)]
        if pernas:
            cadeias.append(('thigh_', 'calf_', 'foot_', perna))
        for c0, c1, c2, r in cadeias:
            p0, p1, p2 = b.osso(c0 + k), b.osso(c1 + k), b.osso(c2 + k)
            b.tubo([p0, p0.lerp(p1, 0.5), p1], [r, r * 0.8, r * 0.7], c0 + k, m, lados)
            b.tubo([p1, p1.lerp(p2, 0.45), p2], [r * 0.7, r * 0.75, r * 0.45], c1 + k, m, lados)
            b.rocha(p1, (r * junta,) * 3, c1 + k, m, sub=1, rugoso=0.2)


def maos(b, m, comp=0.14, r=0.018):
    for lado, k in LADOS:
        h = b.osso('hand_' + k)
        b.rocha(h + V(lado * 0.04, 0, 0), (0.05, 0.045, 0.028), 'hand_' + k, m, sub=1, rugoso=0.1)
        for i in range(4):
            d = h + V(lado * 0.07, (i - 1.5) * 0.028, 0)
            chifre(b, [d, d + V(lado * comp * 0.6, (i - 1.5) * 0.02, 0), d + V(lado * comp, (i - 1.5) * 0.03, -comp * 0.5)], r, 'hand_' + k, m, 4)


def pes(b, m):
    for lado, k in LADOS:
        f = b.osso('foot_' + k)
        b.rocha(f + V(0, -0.05, -0.04), (0.075, 0.13, 0.05), 'foot_' + k, m, sub=1, rugoso=0.15)


def caveira(b, c, m, olho, r=0.1, o='Head'):
    b.rocha(c, (r * 0.95, r * 1.05, r * 1.1), o, m, sub=3, rugoso=0)
    b.rocha(c + V(0, -r * 0.45, -r * 0.85), (r * 0.6, r * 0.55, r * 0.4), o, m, sub=2, rugoso=0)
    for x in (-0.38, 0.38):
        b.rocha(c + V(x * r, -r * 0.95, 0.05 * r), (r * 0.27, r * 0.15, r * 0.25), o, 'breu', sub=2, rugoso=0)
        b.rocha(c + V(x * r, -r * 1.08, 0.05 * r), (r * 0.1,) * 3, o, olho, sub=1, rugoso=0)
    b.tubo([c + V(-r * 0.4, -r * 0.95, -r * 0.7), c + V(0, -r * 1.02, -r * 0.72), c + V(r * 0.4, -r * 0.95, -r * 0.7)], [r * 0.07] * 3, o, 'breu', 4)


def costelas(b, m, n=6, larg=0.13):
    s1, s3 = b.osso('spine_01'), b.osso('spine_03')
    pel, nec = b.osso('pelvis'), b.osso('neck_01')
    b.tubo([pel, s1, s3 + V(0, 0.05, 0), nec], [0.03, 0.028, 0.028, 0.022], 'spine_02', m, 6)
    for i in range(n):
        z = s3.z + 0.14 - i * 0.055
        w = larg * (1.0 - abs(i - 2) * 0.09)
        for d in (-1, 1):
            b.tubo([V(0, 0.06, z + 0.02), V(d * w, 0.02, z), V(d * w * 0.8, -0.09, z - 0.03), V(d * 0.015, -0.12, z - 0.02)], [0.013] * 4, 'spine_03' if i < 3 else 'spine_02', m, 5)
    b.tubo([V(0, -0.12, s3.z + 0.15), V(0, -0.12, s3.z - 0.12)], [0.018, 0.014], 'spine_03', m, 5)
    b.rocha(pel + V(0, 0, -0.02), (0.13, 0.08, 0.075), 'pelvis', m, sub=2, rugoso=0.2)
    b.tubo([b.osso('upperarm_l'), nec - V(0, 0, 0.05), b.osso('upperarm_r')], [0.022] * 3, 'spine_03', m, 5)


def chamas(b, c, m, n, r, alt, o='Head', semente=1):
    g = random.Random(semente)
    for i in range(n):
        p = c + V(g.uniform(-r, r), g.uniform(-r, r), g.uniform(-r, r) * 0.5)
        h = alt * g.uniform(0.6, 1.2)
        chifre(b, [p, p + V(g.uniform(-0.05, 0.05), 0.02, h * 0.45), p + V(g.uniform(-0.08, 0.08), g.uniform(0, 0.07), h)], r * 0.55, o, m[i % len(m)], 5)


def cristais(b, c, n, comp, r, o, m, d=None, abre=0.8, semente=2):
    g = random.Random(semente)
    d = V(*(d or (0, 0, 1))).normalized()
    for i in range(n):
        e = (d + V(g.uniform(-abre, abre), g.uniform(-abre, abre), g.uniform(-abre, abre))).normalized()
        h = comp * g.uniform(0.55, 1.15)
        b.tubo([c, c + e * h * 0.35, c + e * h], [r * 0.7, r, 0.001], o, m if isinstance(m, str) else m[i % len(m)], 4)


def trapos(b, m, n, comp, raio=0.15, z=0.02, o=None, semente=5, larg=0.05):
    g = random.Random(semente)
    base = b.osso('pelvis')
    for i in range(n):
        a = TAU * i / n
        d, l = V(math.cos(a), math.sin(a) * 0.75, 0), V(-math.sin(a), math.cos(a), 0)
        p = base + d * raio + V(0, 0, z)
        h = comp * g.uniform(0.55, 1.15)
        b.fita([p, p + d * 0.05 - V(0, 0, h * 0.5), p + d * g.uniform(0.05, 0.16) - V(0, 0, h)], [larg, larg * 0.8, 0.002], o or lado_de(math.cos(a)), m if isinstance(m, str) else m[i % len(m)], l)


def peitoral(b, cores, z=0.13, r=0.11):
    s3 = b.osso('spine_03')
    for i, m in enumerate(cores):
        b.anel(s3 + V(0, -0.005, z - i * 0.032), r + i * 0.032, 0.019, 'spine_03', m, seg=32)


def toucado(b, c, a_, b_, n=13, comp=0.27, o='Head'):
    for i in range(n):
        a = math.radians(-10 + 200 * i / (n - 1))
        d = V(math.cos(a), 0, math.sin(a))
        b.fita([c + d * 0.09 + V(0, 0, 0.05), c + d * comp + V(0, 0.02, 0.08)], [0.018, 0.034], o, a_ if i % 2 else b_, V(-d.z, 0, d.x))
    b.anel(c + V(0, 0, 0.07), 0.102, 0.018, o, b_)


def pavês(b, k, m, borda, det, alt=0.95, larg=0.21):
    p = b.osso('hand_' + k) + V((1 if k == 'l' else -1) * 0.03, -0.09, -0.05)
    perfil = [(-larg, -alt / 2), (larg, -alt / 2), (larg, alt / 4), (larg * 0.7, alt / 2 - 0.05), (0, alt / 2), (-larg * 0.7, alt / 2 - 0.05), (-larg, alt / 4)]
    n = len(perfil)
    vs = [p + V(x, y, z) for y in (-0.025, 0.02) for x, z in perfil]
    fs = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    b.peca(vs, fs, 'hand_' + k, m)
    b.tubo(vs[:n] + vs[:1], [0.02] * (n + 1), 'hand_' + k, borda, 5)
    b.tubo([p + V(0, -0.035, -alt / 2), p + V(0, -0.035, alt / 2 - 0.02)], [0.028, 0.028], 'hand_' + k, borda, 5)
    for i in range(5):
        a = math.radians(30 + i * 30)
        b.tubo([p + V(0, -0.04, alt * 0.2), p + V(math.cos(a) * larg * 0.85, -0.04, alt * 0.2 + math.sin(a) * alt * 0.22)], [0.016, 0.02], 'hand_' + k, det, 4)
    caveira(b, p + V(0, -0.055, alt * 0.14), 'marfim', 'breu', 0.05, 'hand_' + k)


# ---------- fogo ----------
def ceifador_alado():  # espectro de quatro braços, asas rasgadas e fogo roxo
    b = novo(corta=lambda p: True)
    s3, pel = b.osso('spine_03'), b.osso('pelvis')
    costelas(b, 'noite', 7, 0.16)
    caveira(b, b.osso('Head') + V(0, -0.01, 0.10), 'noite', 'luz_roxa', 0.11)
    membros(b, 'noite', 0.04, pernas=False)
    maos(b, 'breu', 0.17, 0.02)
    for lado, k in LADOS:
        p0 = s3 + V(lado * 0.10, -0.02, -0.14)
        p1, p2 = p0 + V(lado * 0.28, -0.05, -0.16), p0 + V(lado * 0.50, -0.22, -0.04)
        b.tubo([p0, p1, p2], [0.04, 0.03, 0.022], 'spine_02', 'noite', 6)
        for i in range(3):
            chifre(b, [p2, p2 + V(lado * 0.08, (i - 1) * 0.05 - 0.04, 0.02), p2 + V(lado * 0.11, (i - 1) * 0.08 - 0.05, 0.11)], 0.018, 'spine_02', 'breu', 4)
        chamas(b, p2 + V(lado * 0.07, -0.05, 0.08), ('luz_roxa', 'roxo_claro'), 9, 0.05, 0.24, 'spine_02', 3)
        h = b.osso('hand_' + k)
        chamas(b, h + V(lado * 0.12, 0, 0.06), ('luz_roxa', 'roxo_claro'), 9, 0.05, 0.26, 'hand_' + k, 7)
        raiz = s3 + V(lado * 0.07, 0.11, 0.08)
        cot = raiz + V(lado * 0.38, 0.12, 0.62)
        pontas = [cot + V(lado * 0.72, 0.03, 0.28), cot + V(lado * 0.74, 0.06, -0.18), cot + V(lado * 0.52, 0.07, -0.52), raiz + V(lado * 0.30, 0.08, -0.18)]
        b.tubo([raiz, cot], [0.045, 0.035], 'spine_03', 'noite', 6)
        for p in pontas[:3]:
            b.tubo([cot, cot.lerp(p, 0.55) + V(0, 0, 0.05), p], [0.026, 0.015, 0.002], 'spine_03', 'breu', 5)
        borda = [raiz] + pontas[::-1]
        g = random.Random(11 + lado)
        for a_, c_ in zip(borda, borda[1:]):  # membrana com rasgos
            for i in range(7):
                t0, t1 = i / 7, (i + 1) / 7
                e0, e1 = a_.lerp(c_, t0).lerp(cot, 0.10), a_.lerp(c_, t1).lerp(cot, 0.10)
                for j in range(3):
                    if g.random() < 0.16:
                        continue
                    u, w = j / 3, (j + 1) / 3
                    q = [cot.lerp(e0, u), cot.lerp(e1, u), cot.lerp(e1, w), cot.lerp(e0, w)]
                    if j == 0:
                        q = [cot, q[2], q[3]]
                    k4 = len(q)
                    b.peca(q + [v + V(0, 0.006, 0) for v in q], [tuple(range(k4)), tuple(range(2 * k4 - 1, k4 - 1, -1))], 'spine_03', 'asa')
    z = pel.z
    b.tubo([V(0, 0.02, z), V(0, 0.04, z - 0.25), V(0.04, 0.07, z - 0.50)], [0.10, 0.07, 0.004], 'pelvis', 'noite', 8)
    trapos(b, ('noite', 'breu'), 16, 0.55, 0.11)
    b.grava('ceifador_alado')


def vazio_roxo():
    b = novo(troca={'ranger': 'breu', 'pele': 'vazio_vivo', 'olhos': 'luz_branca'}, corta=lambda p: p.z < 0.85 or (p.z > 1.52 and abs(p.x) < 0.2), sem=('cabelo',))
    s3, s1, pel, cab = b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis'), b.osso('Head')
    c = cab + V(0, 0, 0.10)
    b.rocha(c, (0.085, 0.085, 0.11), 'Head', 'luz_roxa', sub=2, rugoso=0.12)
    b.tubo([c + V(0, 0.07, -0.12), c + V(0, 0.05, 0.05), c + V(0, -0.01, 0.15), c + V(0, -0.11, 0.12)], [0.12, 0.135, 0.09, 0.01], 'Head', 'pano', 10)
    for d in (-1, 1):
        b.fita([c + V(d * 0.11, -0.04, 0.09), c + V(d * 0.12, -0.08, -0.06), c + V(d * 0.02, -0.14, -0.20)], [0.04, 0.05, 0.03], 'Head', 'pano')
        chamas(b, s3 + V(d * 0.20, 0.07, 0.14), ('luz_roxa', 'roxo_claro', 'luz_roxa'), 16, 0.07, 0.48, 'spine_03', d + 4)
    b.rocha(s3 + V(0, -0.14, -0.02), (0.07, 0.03, 0.07), 'spine_03', 'roxo_claro', sub=2, rugoso=0.15)
    for i, (z, r) in enumerate(((0.16, 0.13), (-0.14, 0.15))):
        b.anel(s3 + V(0, 0, z), r, 0.02, 'spine_03', 'pano', Matrix.Rotation(0.25 - i * 0.5, 3, 'Y'), seg=24)
    for z, m in ((0.02, 'cinza'), (-0.04, 'breu')):
        b.anel(s1 + V(0, 0, z - 0.06), 0.145, 0.02, 'spine_01', m, seg=24)
    for lado, k in LADOS:
        a, h = b.osso('lowerarm_' + k), b.osso('hand_' + k)
        maos(b, 'vazio_vivo', 0.15) if lado == 1 else None
        for i in range(3):
            b.anel(a.lerp(h, 0.1 + i * 0.3), 0.06 - i * 0.008, 0.012, 'lowerarm_' + k, 'cinza', X)
        p = [a.lerp(h, 0.3), a + V(lado * 0.22, 0.02, -0.30), a + V(lado * 0.20, -0.04, -0.72), a + V(lado * 0.02, -0.12, -1.02)]
        b.fita(p, [0.03, 0.085, 0.06, 0.002], 'lowerarm_' + k, 'luz_roxa', V(1, 0, 0.25 * lado))
        b.tubo(p, [0.014, 0.018, 0.012, 0.001], 'lowerarm_' + k, 'roxo_claro', 5)
    trapos(b, ('breu', 'pano', 'breu'), 26, 0.95, 0.13)
    b.fita([pel + V(0, -0.17, 0), pel + V(0.02, -0.24, -0.45), pel + V(-0.02, -0.25, -0.82)], [0.07, 0.05, 0.002], 'pelvis', 'vazio_vivo')
    b.grava('vazio_roxo')


def cornuda():  # corpo de brasa em cascas de carvão, chifres de carneiro, sem pés
    b = novo(troca={'ranger': 'lava', 'pele': 'lava', 'olhos': 'lava', 'cabelo': 'carvao'}, corta=lambda p: p.z < 0.55)
    cab, s3, s1, pel = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    c = cab + V(0, 0, 0.11)
    b.rocha(c + V(0, -0.075, 0.015), (0.092, 0.05, 0.05), 'Head', 'carvao', sub=2, rugoso=0.05)
    for d in (-1, 1):
        chifre(b, [c + V(d * 0.07, 0, 0.07), c + V(d * 0.17, 0.02, 0.17), c + V(d * 0.25, 0.04, 0.09), c + V(d * 0.23, 0.02, -0.03), c + V(d * 0.16, -0.05, -0.03), c + V(d * 0.14, -0.08, 0.03)], 0.055, 'Head', 'carvao', 7)
    chamas(b, c + V(0, 0.03, 0.11), ('lava', 'luz_amarela', 'brasa_viva'), 16, 0.07, 0.24)
    b.rocha(s3 + V(0, -0.075, -0.01), (0.12, 0.07, 0.11), 'spine_03', 'carvao', sub=1, rugoso=0.15)
    for lado, k in LADOS:
        u, a, h = b.osso('upperarm_' + k), b.osso('lowerarm_' + k), b.osso('hand_' + k)
        cristais(b, u + V(0, 0, 0.04), 6, 0.17, 0.028, 'upperarm_' + k, 'carvao', (lado, 0, 0.8), 0.5, 3)
        b.tubo([a, a.lerp(h, 0.5), h], [0.055, 0.095, 0.075], 'lowerarm_' + k, 'carvao', 7)
        b.anel(a.lerp(h, 0.55), 0.096, 0.008, 'lowerarm_' + k, 'brasa_viva', X)
        maos(b, 'carvao', 0.19, 0.035) if lado == 1 else None
        b.anel(h, 0.07, 0.008, 'hand_' + k, 'luz_amarela', X)
        j = b.osso('calf_' + k)
        cristais(b, j + V(0, -0.05, 0), 7, 0.14, 0.03, 'calf_' + k, 'carvao', (0, -0.6, 0.5), 0.9, 8)
    for i in range(4):
        z = s1.z + 0.02 - i * 0.075
        for d in (-1, 1):
            chifre(b, [V(0, -0.17, z - 0.04), V(d * 0.10, -0.15, z), V(d * 0.19, -0.06, z + 0.07)], 0.022, 'pelvis' if i else 'spine_01', 'carvao', 4)
    z = 0.58
    b.tubo([V(0, 0.02, z + 0.04), V(0.03, 0.02, z - 0.2), V(-0.02, 0.02, z - 0.40), V(0, 0, 0.02)], [0.10, 0.065, 0.035, 0.002], 'pelvis', 'lava', 8)
    for i in range(14):
        g = random.Random(i)
        b.rocha(V(g.uniform(-0.09, 0.09), g.uniform(-0.09, 0.05), 0.08 + i * 0.033), (0.028, 0.02, 0.04), 'pelvis', 'carvao', sub=1, rugoso=0.4, semente=i)
    b.grava('cornuda')


def forjadeira():  # ferreira de lava: máscara de carvão, juba em fogo, grilhões
    b = novo(troca={'ranger': 'lava', 'pele': 'lava', 'olhos': 'luz_amarela', 'cabelo': 'brasa_viva'})
    cab, s3, s1, pel = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    c = cab + V(0, 0, 0.10)
    b.rocha(c + V(0, -0.07, -0.01), (0.085, 0.055, 0.11), 'Head', 'carvao', sub=2, rugoso=0.3)
    for x in (-0.035, 0.035):
        b.rocha(c + V(x, -0.125, 0.015), (0.022, 0.012, 0.012), 'Head', 'luz_amarela', sub=1, rugoso=0)
    b.rocha(c + V(0, -0.125, -0.06), (0.035, 0.012, 0.022), 'Head', 'brasa_viva', sub=1, rugoso=0.3)
    chamas(b, c + V(0, 0.03, 0.10), ('brasa_viva', 'luz_amarela', 'brasa_viva', 'sangue_vivo'), 30, 0.09, 0.40)
    b.rocha(s3 + V(0, -0.07, 0.0), (0.135, 0.078, 0.10), 'spine_03', 'ferro_negro', sub=2, rugoso=0.1)
    b.rocha(b.osso('upperarm_r') + V(-0.02, 0, 0.06), (0.12, 0.11, 0.08), 'upperarm_r', 'carvao', sub=1, rugoso=0.3)
    a, h = b.osso('lowerarm_l'), b.osso('hand_l')
    b.tubo([a, a.lerp(h, 0.9)], [0.07, 0.055], 'lowerarm_l', 'ferro_negro', 8)
    cristais(b, a.lerp(h, 0.3), 3, 0.13, 0.025, 'lowerarm_l', 'ferro_negro', (0.3, 0, 1), 0.3)
    b.anel(s1 + V(0, 0, -0.07), 0.14, 0.025, 'spine_01', 'carvao')
    b.anel(s1 + V(0, -0.15, -0.09), 0.04, 0.01, 'spine_01', 'prata', DE_PE, seg=16)
    for d in (-1, 1):
        b.fita([pel + V(0, d * 0.16, 0), pel + V(0, d * 0.21, -0.32), pel + V(0.04, d * 0.22, -0.66)], [0.09, 0.075, 0.01], 'pelvis', 'pano')
    for lado, k in LADOS:
        j, f = b.osso('calf_' + k), b.osso('foot_' + k)
        b.tubo([j.lerp(f, 0.15), j.lerp(f, 0.9)], [0.085, 0.065], 'calf_' + k, 'couro', 8)
        for t in (0.15, 0.9):
            b.anel(j.lerp(f, t), 0.085 if t < 0.5 else 0.067, 0.018, 'calf_' + k, 'ferro_negro')
        chifre(b, [j, j + V(lado * 0.08, -0.02, 0.11)], 0.04, 'calf_' + k, 'sangue_vivo')
        b.corrente(f + V(lado * 0.07, 0, 0.04), f + V(lado * 0.25, 0.08, -0.04), 'foot_' + k, 'ferro_negro', elo=0.028)
    b.grava('forjadeira')


def dama_lago():  # espírito verde de cabelos a flutuar, serpente em halo
    b = novo(troca={'ranger': 'espirito', 'pele': 'espirito', 'olhos': 'luz_verde', 'cabelo': 'espirito'}, corta=lambda p: p.z < 0.9)
    cab, pel = b.osso('Head'), b.osso('pelvis')
    g = random.Random(6)
    for i in range(44):
        d = 1 if i % 2 else -1
        p = cab + V(d * g.uniform(0.02, 0.09), 0.05, g.uniform(0.08, 0.19))
        e = V(d * g.uniform(0.35, 0.9), g.uniform(0.0, 0.2), g.uniform(-0.55, 0.12))
        b.fita([p, p + V(e.x * 0.25, e.y, 0.03), p + V(e.x * 0.6, e.y, e.z * 0.35 - 0.05), p + e], [0.018, 0.028, 0.016, 0.001], 'Head', 'espirito' if i % 3 else 'luz_verde', V(0, 0, 1))
    c = cab + V(0, 0.05, 0.24)
    b.tubo([c + V(math.cos(t) * 0.16, 0, math.sin(t) * 0.15) for t in (math.radians(a) for a in range(130, 411, 28))], [0.004] + [0.02] * 9 + [0.03], 'Head', 'folha', 6)
    z = pel.z
    b.tubo([V(0, 0.01, z + 0.06), V(0, 0.01, z - 0.14), V(0.03, 0.02, z - 0.42), V(-0.04, 0.03, z - 0.68), V(0.03, 0.02, 0.03)], [0.14, 0.15, 0.085, 0.045, 0.003], 'pelvis', 'espirito', 12)
    for k in range(3):
        b.tubo([V(math.cos(i * 0.6 + k * 2.1) * (0.34 - i * 0.008), math.sin(i * 0.6 + k * 2.1) * (0.26 - i * 0.006), 0.2 + i * 0.05 + k * 0.1) for i in range(19)],
               [0.001] + [0.012] * 16 + [0.006, 0.001], 'root', 'luz_verde' if k == 0 else 'espirito', 4)
    for i in range(12):
        p = V(g.uniform(-0.55, 0.55), g.uniform(-0.2, 0.2), g.uniform(0.2, 1.3))
        b.fita([p - V(0.05, 0, 0), p, p + V(0.035, 0, 0), p + V(0.06, 0, 0.025)], [0.002, 0.022, 0.002, 0.016], 'root', 'folha', V(0, 0, 1))
    b.grava('dama_lago')


def aurea():  # donzela de luz: um chifre, cabelo claro, fitas e borboletas
    b = novo(troca={'ranger': 'ouro_vivo', 'pele': 'ouro_vivo', 'olhos': 'luz_branca', 'cabelo': 'loiro'})
    cab, s3, s1, pel = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    chifre(b, [cab + V(0, -0.095, 0.17), cab + V(0, -0.13, 0.27), cab + V(0, -0.12, 0.38)], 0.03, 'Head', 'brasa_viva')
    longo(b, 'loiro', 24, 0.78, larg=0.03, fora=0.14)
    b.tubo([pel + V(0, 0, 0.02), s1, s1.lerp(s3, 0.6), s3 + V(0, -0.01, 0.04)], [0.16, 0.115, 0.135, 0.145], 'spine_01', 'couro', 12)
    for d in (-1, 1):
        chifre(b, [s1 + V(d * 0.08, -0.06, -0.08), s1 + V(d * 0.25, -0.04, -0.04)], 0.06, 'spine_01', 'couro', 5)
        for i in range(2):
            p = pel + V(d * (0.15 + i * 0.03), -0.04 + i * 0.09, 0)
            b.fita([p, p + V(d * 0.14, 0, -0.35), p + V(d * 0.08, -0.02, -0.66), p + V(d * 0.20, 0, -0.84)], [0.02, 0.026, 0.02, 0.003], 'pelvis', 'loiro' if i else 'luz_amarela')
    b.fita([pel + V(0, 0.13, 0), pel + V(0, 0.24, -0.45), pel + V(0, 0.28, -0.92)], [0.11, 0.12, 0.10], 'pelvis', 'couro')
    g = random.Random(12)
    for i in range(9):
        p = V(g.choice((-1, 1)) * g.uniform(0.35, 0.8), g.uniform(-0.2, 0.1), g.uniform(1.2, 2.0))
        for d in (-1, 1):
            b.peca([p, p + V(d * 0.07, 0, 0.055), p + V(d * 0.05, 0, -0.01)], [(0, 1, 2), (2, 1, 0)], 'root', 'luz_amarela')
    b.grava('aurea')


# ---------- gelo e água ----------
def senhor_geada():  # alto capelo pontiagudo, leque de cristais e caixões à cinta
    b = novo('cavaleiro', {n: 'ardosia' for n in ('ranger', 'campones', 'pele', 'ferro', 'metal', 'couro')}, lambda p: p.z < 0.9 or p.z > 1.55, ('osso',))
    cab, s3, pel = b.osso('Head'), b.osso('spine_03'), b.osso('pelvis')
    c = cab + V(0, 0, 0.08)
    b.tubo([c + V(0, 0, -0.08), c + V(0, 0, 0.08), c + V(0, 0.02, 0.26), c + V(0, 0.05, 0.60)], [0.12, 0.13, 0.08, 0.002], 'Head', 'ardosia', 6)
    b.rocha(c + V(0, -0.11, 0.02), (0.055, 0.04, 0.09), 'Head', 'breu', sub=2, rugoso=0)
    for x, z in ((-0.025, 0.04), (0.025, 0.04), (0, -0.01)):
        b.rocha(c + V(x, -0.15, z), (0.014, 0.01, 0.014), 'Head', 'luz_vermelha', sub=1, rugoso=0)
    chifre(b, [c + V(0, -0.13, -0.03), c + V(0, -0.19, -0.13)], 0.04, 'Head', 'ouro', 4)
    for d in (-1, 1):
        cristais(b, s3 + V(d * 0.14, 0.11, 0.08), 16, 0.55, 0.055, 'spine_03', ('gelo_vivo', 'gelo_pele'), (d, 0.2, 0.55), 0.6, d + 9)
        cristais(b, b.osso('lowerarm_' + ('l' if d > 0 else 'r')), 7, 0.22, 0.035, 'lowerarm_' + ('l' if d > 0 else 'r'), 'gelo_vivo', (d * 0.3, 0.6, 0.6), 0.5, 4)
    membros(b, 'gelo_vivo', 0.045, pernas=False)
    maos(b, 'gelo_pele', 0.16)
    for lado, k in LADOS:
        a, h = b.osso('lowerarm_' + k), b.osso('hand_' + k)
        b.tubo([a.lerp(h, 0.4), a.lerp(h, 0.9)], [0.075, 0.06], 'lowerarm_' + k, 'ouro', 6)
    for i in range(7):
        t = math.radians(-160 + i * 23.3)
        p = pel + V(math.cos(t) * 0.24, math.sin(t) * 0.20, -0.08)
        roda = Matrix.Rotation(t + math.pi / 2, 3, 'Z')
        forma = [(-0.035, 0.13), (0.035, 0.13), (0.065, 0.06), (0.04, -0.15), (-0.04, -0.15), (-0.065, 0.06)]
        vs = [p + roda @ V(x, y, z) for y in (-0.022, 0.02) for x, z in forma]
        fs = [tuple(range(6)), tuple(range(11, 5, -1))] + [(j, (j + 1) % 6, (j + 1) % 6 + 6, j + 6) for j in range(6)]
        b.peca(vs, fs, 'pelvis', 'breu')
        b.tubo(vs[:6] + vs[:1], [0.01] * 7, 'pelvis', 'ouro', 4)
        b.rocha(p + roda @ V(0, -0.035, 0.02), (0.018, 0.012, 0.035), 'pelvis', 'ouro', sub=1, rugoso=0)
    b.tubo([pel + V(0, 0, 0.05), pel + V(0, 0.03, -0.45), pel + V(0, 0.05, -0.93)], [0.17, 0.27, 0.36], 'pelvis', 'ardosia', 14)
    for x in (-0.09, 0.09):
        b.tubo([pel + V(x, -0.22, -0.2), pel + V(x * 2.2, -0.28, -0.4), pel + V(x * 0.4, -0.30, -0.55), pel + V(x * 1.6, -0.34, -0.75)], [0.012] * 4, 'pelvis', 'ouro', 4)
    g = random.Random(13)
    for i in range(14):
        a = TAU * i / 14
        cristais(b, V(math.cos(a) * 0.36, math.sin(a) * 0.3 + 0.04, 0.02), 2, g.uniform(0.12, 0.26), 0.045, 'root', 'gelo_pele', (0, 0, 1), 0.3, i)
    b.grava('senhor_geada')


def mare_viva():  # massa de água, galhada morta e braços enormes
    b = novo(corta=lambda p: True)
    cab, s3, s1, pel = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    b.rocha(s3 + V(0, 0.02, 0.03), (0.30, 0.20, 0.24), 'spine_03', 'agua', sub=3, rugoso=0.12)
    b.rocha(s1, (0.19, 0.15, 0.18), 'spine_01', 'agua', sub=3, rugoso=0.1)
    b.tubo([pel + V(0, 0, 0.08), V(0, 0.02, 0.6), V(0, 0.02, 0.25), V(0, 0, 0.02)], [0.17, 0.14, 0.20, 0.42], 'pelvis', 'agua', 14)
    g = random.Random(14)
    for i in range(26):
        a = TAU * i / 26
        p = V(math.cos(a) * 0.34, math.sin(a) * 0.30, 0.02)
        chifre(b, [p, p * 1.15 + V(0, 0, g.uniform(0.06, 0.2)), p * 1.35 + V(0, 0, g.uniform(0.04, 0.12))], 0.05, 'root', 'espuma' if i % 3 == 0 else 'agua', 5)
    c = cab + V(0, -0.08, 0.04)
    caveira(b, c, 'faixa', 'luz_ciano', 0.085)
    for d in (-1, 1):
        r = c + V(d * 0.05, 0.02, 0.07)
        tronco = [r, r + V(d * 0.14, 0, 0.14), r + V(d * 0.32, 0.02, 0.19), r + V(d * 0.46, 0, 0.34)]
        chifre(b, tronco, 0.045, 'Head', 'cinza_galho')
        for p, e in ((tronco[1], V(d * -0.02, 0, 0.26)), (tronco[2], V(d * 0.02, -0.03, 0.24)), (tronco[2], V(d * 0.18, 0, -0.01)), (tronco[1], V(d * 0.14, -0.05, 0.06))):
            chifre(b, [p, p + e * 0.55 + V(d * 0.04, 0, 0), p + e], 0.026, 'Head', 'cinza_galho', 5)
    for lado, k in LADOS:
        u, a, h = b.osso('upperarm_' + k), b.osso('lowerarm_' + k), b.osso('hand_' + k)
        b.tubo([s3 + V(lado * 0.2, 0, 0.08), u, u.lerp(a, 0.6), a], [0.17, 0.15, 0.09, 0.085], 'upperarm_' + k, 'agua', 9)
        b.tubo([a, a.lerp(h, 0.6), h], [0.09, 0.17, 0.11], 'lowerarm_' + k, 'agua', 9)
        maos(b, 'agua', 0.24, 0.05) if lado == 1 else None
        b.tubo([u + V(0, 0.08, 0.1), u + V(lado * 0.14, 0.1, 0.42), u + V(lado * 0.06, 0.08, 0.72)], [0.05, 0.03, 0.002], 'upperarm_' + k, 'agua', 6)
    for i in range(16):
        x = g.uniform(-0.25, 0.25)
        b.tubo([V(x, -0.2, s3.z + g.uniform(-0.05, 0.15)), V(x * 1.1, -0.23, g.uniform(0.25, 0.8))], [0.008, 0.002], 'spine_01', 'luz_ciano' if i % 4 == 0 else 'espuma', 4)
    b.grava('mare_viva')


def abissal():  # delgado, coroa de tentáculos e um braço inteiro de cristal
    b = novo('carnical', {'pele': 'abismo', 'campones': 'abismo', 'osso': 'abismo'})
    cab, s3 = b.osso('Head'), b.osso('spine_03')
    c = cab + V(0, -0.02, 0.10)
    b.rocha(c, (0.095, 0.11, 0.14), 'Head', 'abismo', sub=2, rugoso=0.05)
    chifre(b, [c + V(0, -0.09, 0.03), c + V(0, -0.15, -0.09)], 0.05, 'Head', 'ardosia', 4)
    for x in (-0.035, 0.035):
        b.rocha(c + V(x, -0.11, 0.015), (0.03, 0.012, 0.012), 'Head', 'luz_branca', sub=1, rugoso=0)
    for d in (-1, 1):
        for i, (ax, az) in enumerate(((0.62, 0.02), (0.50, 0.34), (0.26, 0.28))):
            p = c + V(d * 0.05, 0.03 + i * 0.02, 0.07)
            chifre(b, [p, p + V(d * ax * 0.35, 0.02, az * 0.2 + 0.12), p + V(d * ax * 0.75, 0.03, az * 0.3), p + V(d * ax, 0.03, az * 0.75 - 0.08), p + V(d * (ax + 0.08), 0.02, az + 0.03)], 0.048 - i * 0.008, 'Head', 'abismo')
    b.tubo([s3 + V(x, -0.155, z) for x, z in ((-0.09, 0.08), (0.09, 0.08), (0, -0.08), (-0.09, 0.08))], [0.008] * 4, 'spine_03', 'luz_ciano', 4)
    b.anel(s3 + V(0, -0.16, 0.03), 0.028, 0.006, 'spine_03', 'luz_ciano', DE_PE, seg=12)
    u, a, h = b.osso('upperarm_l'), b.osso('lowerarm_l'), b.osso('hand_l')
    b.tubo([u, a, h], [0.085, 0.10, 0.09], 'lowerarm_l', 'abismo', 8)
    cristais(b, a, 14, 0.50, 0.05, 'lowerarm_l', ('gelo_vivo', 'gelo_pele', 'gelo_vivo'), (0.5, 0.1, 1), 0.55, 15)
    cristais(b, u.lerp(a, 0.5), 8, 0.34, 0.045, 'upperarm_l', 'gelo_vivo', (0.1, 0.2, 1), 0.5, 16)
    maos(b, 'abismo', 0.22, 0.03)
    cristais(b, b.osso('pelvis') + V(0.13, 0, -0.03), 6, 0.2, 0.03, 'thigh_l', 'gelo_vivo', (1, 0, 0.3), 0.5)
    for lado, k in LADOS:
        t, j = b.osso('thigh_' + k), b.osso('calf_' + k)
        for i in range(5):
            b.rocha(t.lerp(j, 0.2 + i * 0.15) + V(lado * 0.075, -0.03, 0), (0.012, 0.012, 0.022), 'thigh_' + k, 'luz_ciano', sub=1, rugoso=0)
    b.grava('abissal')


def sentinela_gelo():  # golem de rocha escura com veios e lascas de gelo
    b = novo(corta=lambda p: True)
    cab, s3, s1, pel = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    membros(b, 'carvao', 0.085, 0.10, 5, junta=1.5)
    b.rocha(s3 + V(0, 0.01, 0.02), (0.27, 0.17, 0.21), 'spine_03', 'carvao', sub=2, rugoso=0.3)
    b.rocha(s1 + V(0, 0, -0.01), (0.12, 0.10, 0.15), 'spine_01', 'gelo_pele', sub=2, rugoso=0.2)
    b.rocha(pel, (0.17, 0.12, 0.11), 'pelvis', 'carvao', sub=1, rugoso=0.3)
    b.rocha(s3 + V(0, -0.16, 0), (0.09, 0.04, 0.11), 'spine_03', 'gelo_pele', sub=2, rugoso=0.15)
    b.rocha(s3 + V(0, -0.20, 0.02), (0.035, 0.015, 0.04), 'spine_03', 'breu', sub=1, rugoso=0)
    b.tubo([cab + V(0, 0, -0.04), cab + V(0, 0, 0.10), cab + V(0, 0.02, 0.38)], [0.08, 0.11, 0.002], 'Head', 'gelo_vivo', 5)
    cristais(b, cab, 6, 0.2, 0.045, 'Head', 'carvao', (0, 0.3, 0.6), 0.7)
    for lado, k in LADOS:
        u, a, h, j, f = (b.osso(n + k) for n in ('upperarm_', 'lowerarm_', 'hand_', 'calf_', 'foot_'))
        cristais(b, u + V(lado * 0.03, 0, 0.07), 9, 0.27, 0.055, 'upperarm_' + k, ('gelo_vivo', 'carvao'), (lado * 0.4, 0, 1), 0.6, 20 + lado)
        cristais(b, a.lerp(h, 0.45), 5, 0.17, 0.04, 'lowerarm_' + k, 'gelo_vivo', (0, 0.4, 0.6), 0.8, 22)
        cristais(b, j.lerp(f, 0.75), 7, 0.22, 0.05, 'calf_' + k, 'gelo_vivo', (0, 0, -1), 0.7, 23)
    maos(b, 'gelo_vivo', 0.14, 0.035)
    pes(b, 'gelo_vivo')
    b.grava('sentinela_gelo')


def glacia():  # pele de gelo, cabelo prata, couro escuro e saia rasgada
    b = novo(troca={'ranger': 'gelo_carne', 'pele': 'gelo_carne', 'olhos': 'luz_branca', 'cabelo': 'prata_cabelo'})
    cab, s3, s1, pel = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    longo(b, 'prata_cabelo', 20, 0.60, larg=0.028)
    b.rocha(s3 + V(0, -0.065, -0.01), (0.14, 0.08, 0.095), 'spine_03', 'breu', sub=2, rugoso=0.08)
    for d in (-1, 1):
        b.tubo([s3 + V(d * 0.13, -0.06, 0.1), s3 + V(-d * 0.09, -0.16, -0.07)], [0.012] * 2, 'spine_03', 'couro', 5)
        e = cab + V(d * 0.09, -0.01, 0.09)
        chifre(b, [e, e + V(d * 0.11, 0.03, 0.05)], 0.022, 'Head', 'gelo_carne', 4)
    for z, m in ((-0.03, 'couro'), (-0.085, 'breu')):
        b.anel(s1 + V(0, 0, z), 0.14, 0.024, 'spine_01', m, Matrix.Rotation(0.14, 3, 'Y'), seg=24)
    b.rocha(s1 + V(0, -0.16, -0.06), (0.028, 0.012, 0.035), 'spine_01', 'ouro', sub=1, rugoso=0)
    trapos(b, ('breu', 'carvao'), 22, 0.68, 0.14, -0.02, larg=0.055)
    cristais(b, b.osso('upperarm_r') + V(0, 0, 0.03), 6, 0.17, 0.03, 'upperarm_r', 'gelo_vivo', (-0.6, 0, 1), 0.5)
    maos(b, 'gelo_carne', 0.15, 0.016)
    b.anel(b.osso('hand_l') - V(0.04, 0, 0), 0.045, 0.012, 'lowerarm_l', 'ouro', X)
    for i in range(12):
        a = TAU * i / 12
        cristais(b, V(math.cos(a) * 0.27, math.sin(a) * 0.22, 0.01), 3, 0.24, 0.05, 'root', ('gelo_vivo', 'gelo_carne'), (0, 0, 1), 0.35, i + 30)
    b.grava('glacia')


def guizo():  # guerreiro de gelo: galhada azul, placas facetadas e chocalhos
    b = novo('cavaleiro', {'ranger': 'alvo', 'campones': 'alvo', 'pele': 'pele_morta', 'ferro': 'gelo_pele', 'metal': 'gelo_pele', 'couro': 'couro'}, sem=('osso',))
    cab, s3, s1, pel = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    longo(b, 'loiro', 18, 0.45, larg=0.025)
    for d in (-1, 1):
        p = cab + V(d * 0.07, -0.02, 0.19)
        tronco = [p, p + V(d * 0.12, 0, 0.10), p + V(d * 0.13, 0, 0.27), p + V(d * 0.08, 0, 0.37)]
        chifre(b, tronco, 0.048, 'Head', 'gelo_vivo', 5)
        chifre(b, [tronco[1], tronco[1] + V(d * 0.14, 0, 0.07)], 0.032, 'Head', 'gelo_vivo', 4)
    b.anel(cab + V(0, 0, 0.17), 0.108, 0.01, 'Head', 'couro')
    b.rocha(s3 + V(0, -0.04, 0.02), (0.21, 0.13, 0.17), 'spine_03', 'gelo_carne', sub=2, rugoso=0.2)
    for lado, k in LADOS:
        u, a, h, j, f = (b.osso(n + k) for n in ('upperarm_', 'lowerarm_', 'hand_', 'calf_', 'foot_'))
        cristais(b, u + V(lado * 0.04, 0, 0.05), 10, 0.28, 0.06, 'upperarm_' + k, ('gelo_carne', 'gelo_vivo'), (lado * 0.6, 0.1, 1), 0.55, 40 + lado)
        b.tubo([a, a.lerp(h, 0.55), h], [0.07, 0.10, 0.065], 'lowerarm_' + k, 'gelo_carne', 5)
        b.anel(a.lerp(h, 0.25), 0.085, 0.014, 'lowerarm_' + k, 'couro', X)
        b.tubo([j, j.lerp(f, 0.55), f], [0.085, 0.11, 0.09], 'calf_' + k, 'gelo_carne', 5)
        cristais(b, f + V(0, 0.02, 0.03), 5, 0.12, 0.04, 'foot_' + k, 'gelo_vivo', (lado * 0.4, 0.3, 0.4), 0.7)
    maos(b, 'gelo_carne', 0.18, 0.032)
    pes(b, 'gelo_carne')
    for z, t in ((0.0, 0.2), (-0.06, -0.22)):
        b.anel(s1 + V(0, 0, z - 0.05), 0.16, 0.014, 'spine_01', 'couro', Matrix.Rotation(t, 3, 'Y'), seg=24)
    for x, y in ((-0.18, -0.06), (0.17, -0.09), (0.09, -0.17)):
        p = pel + V(x, y, -0.02)
        b.tubo([p, p - V(0, 0, 0.04), p - V(0, 0, 0.12)], [0.022, 0.045, 0.055], 'pelvis', 'ouro', 8)
    b.fita([pel + V(0, -0.15, 0), pel + V(0, -0.2, -0.35), pel + V(0.03, -0.21, -0.68)], [0.10, 0.09, 0.02], 'pelvis', 'alvo')
    b.grava('guizo')


def colosso_gelo():  # gigante curvado com caveiras presas no gelo
    b = novo(corta=lambda p: True)
    cab, s3, s1, pel = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    b.rocha(s3 + V(0, 0.05, 0.14), (0.50, 0.30, 0.32), 'spine_03', 'gelo_vivo', sub=2, rugoso=0.28)
    b.rocha(s1, (0.22, 0.18, 0.21), 'spine_01', 'gelo_vivo', sub=2, rugoso=0.3)
    b.rocha(pel, (0.2, 0.15, 0.13), 'pelvis', 'gelo_vivo', sub=1, rugoso=0.3)
    for x, y, z, r, o in ((0.0, -0.27, 0.10, 0.085, 'Head'), (-0.19, -0.22, 0.27, 0.07, 'spine_03'), (0.21, -0.17, 0.37, 0.095, 'spine_03')):
        caveira(b, s3 + V(x, y, z), 'marfim', 'luz_ciano' if o == 'Head' else 'breu', r, o)
    for i in range(4):
        for d in (-1, 1):
            b.tubo([s3 + V(0, -0.24, -0.02 - i * 0.05), s3 + V(d * 0.09, -0.26, -0.03 - i * 0.05), s3 + V(d * 0.16, -0.19, -0.08 - i * 0.05)], [0.016] * 3, 'spine_03', 'marfim', 5)
    cristais(b, s3 + V(0, 0.14, 0.24), 26, 0.45, 0.08, 'spine_03', ('gelo_vivo', 'gelo_carne'), (0, 0.5, 0.8), 0.9, 50)
    for lado, k in LADOS:
        u, a, h, t, j, f = (b.osso(n + k) for n in ('upperarm_', 'lowerarm_', 'hand_', 'thigh_', 'calf_', 'foot_'))
        for i in range(2):
            p = s3 + V(lado * (0.33 + i * 0.1), 0, 0.35 - i * 0.1)
            chifre(b, [p, p + V(lado * 0.22, 0, 0.08), p + V(lado * 0.27, -0.03, 0.27)], 0.05, 'spine_03', 'faixa')
        b.tubo([s3 + V(lado * 0.3, 0, 0.14), u.lerp(a, 0.6), a], [0.19, 0.15, 0.11], 'upperarm_' + k, 'gelo_vivo', 6)
        b.tubo([a, a.lerp(h, 0.6), h], [0.12, 0.19, 0.13], 'lowerarm_' + k, 'gelo_vivo', 6)
        cristais(b, a.lerp(h, 0.5), 8, 0.28, 0.055, 'lowerarm_' + k, 'gelo_carne', (0, 0.4, 0.8), 0.7, 51)
        maos(b, 'gelo_carne', 0.26, 0.055) if lado == 1 else None
        b.tubo([t, j], [0.14, 0.11], 'thigh_' + k, 'gelo_vivo', 6)
        b.tubo([j, j.lerp(f, 0.6), f], [0.11, 0.16, 0.14], 'calf_' + k, 'gelo_vivo', 6)
        cristais(b, f + V(0, -0.02, 0.05), 9, 0.22, 0.06, 'foot_' + k, 'gelo_vivo', (lado * 0.3, -0.3, 0.3), 0.8, 52)
    pes(b, 'gelo_vivo')
    b.corrente(s3 + V(-0.3, -0.24, 0), s3 + V(0.28, -0.24, -0.08), 'spine_03', 'ferro_negro', elo=0.04, barriga=0.3)
    g = random.Random(53)
    for i in range(16):
        p = s3 + V(g.uniform(-0.4, 0.4), g.uniform(-0.25, -0.1), g.uniform(-0.12, 0.0))
        b.tubo([p, p - V(0, 0, g.uniform(0.06, 0.18))], [0.02, 0.001], 'spine_03', 'espuma', 4)
    b.grava('colosso_gelo')


def rimado():  # carniçal de armadura com o rosto meio tapado de gelo
    b = novo('carnical', {'pele': 'gelo_pele', 'campones': 'carvao', 'osso': 'gelo_vivo'})
    cab, s3, s1, pel = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    cristais(b, cab + V(0, 0.05, 0.14), 14, 0.2, 0.045, 'Head', ('carvao', 'gelo_vivo'), (0, 0.3, 1), 0.7, 60)
    for x in (-0.035, 0.035):
        b.rocha(cab + V(x, -0.118, 0.10), (0.018, 0.01, 0.012), 'Head', 'luz_vermelha', sub=1, rugoso=0)
    for lado, k in LADOS:
        u, j, f = b.osso('upperarm_' + k), b.osso('calf_' + k), b.osso('foot_' + k)
        b.rocha(u + V(lado * 0.05, 0, 0.05), (0.16, 0.14, 0.09), 'upperarm_' + k, 'ardosia', sub=1, rugoso=0.15)
        cristais(b, u + V(lado * 0.08, 0, 0.09), 6, 0.2, 0.035, 'upperarm_' + k, 'gelo_vivo', (lado * 0.7, 0, 1), 0.4, 61)
        b.tubo([j, j.lerp(f, 0.85)], [0.075, 0.06], 'calf_' + k, 'gelo_vivo', 5)
        cristais(b, j.lerp(f, 0.4), 4, 0.13, 0.03, 'calf_' + k, 'gelo_pele', (lado * 0.6, 0.3, 0.5), 0.5, 62)
    maos(b, 'gelo_vivo', 0.17, 0.022)
    b.tubo([s3 + V(-0.17, -0.11, 0.13), s3 + V(0.03, -0.17, -0.03), s1 + V(0.14, -0.11, -0.03)], [0.022] * 3, 'spine_03', 'couro', 5)
    for i in range(4):
        b.tubo([s3 + V(-0.14 + i * 0.03, -0.15, 0.10 - i * 0.04), s3 + V(-0.02 + i * 0.05, -0.16, 0.16 - i * 0.03)], [0.012, 0.002], 'spine_03', 'cinza', 4)
    trapos(b, ('couro', 'carvao'), 14, 0.42, 0.12)
    b.grava('rimado')


def palido():  # alto e branco, saiote de placas verdes
    b = novo('carnical', {'pele': 'palido_pele', 'campones': 'jade', 'osso': 'palido_pele'})
    cab, pel = b.osso('Head'), b.osso('pelvis')
    longo(b, 'alvo', 16, 0.45, larg=0.012)
    for x in (-0.035, 0.035):
        b.rocha(cab + V(x, -0.118, 0.10), (0.018, 0.01, 0.011), 'Head', 'breu', sub=1, rugoso=0)
    b.tubo([cab + V(-0.05, -0.11, 0.035), cab + V(0, -0.125, 0.025), cab + V(0.05, -0.11, 0.035)], [0.01] * 3, 'Head', 'breu', 4)
    for lado, k in LADOS:
        u, a, h, j, f = (b.osso(n + k) for n in ('upperarm_', 'lowerarm_', 'hand_', 'calf_', 'foot_'))
        for i in range(3):
            cristais(b, u.lerp(a, i * 0.25) + V(0, 0, 0.05), 3, 0.08, 0.025, 'upperarm_' + k, 'palido_pele', (lado * 0.3, 0, 1), 0.5, 70 + i)
        cristais(b, a.lerp(h, 0.4), 5, 0.09, 0.022, 'lowerarm_' + k, 'palido_pele', (0, 0.6, 0.3), 0.7, 74)
        b.tubo([j, j.lerp(f, 0.9)], [0.068, 0.048], 'calf_' + k, 'jade', 7)
        for i in range(3):
            chifre(b, [f + V((i - 1) * 0.04, -0.06, -0.04), f + V((i - 1) * 0.11, -0.20, -0.07)], 0.028, 'foot_' + k, 'palido_pele', 4)
    for d in (-1, 1):
        for i in range(4):
            p = pel + V(d * 0.16, 0, 0.03 - i * 0.07)
            b.rocha(p + V(d * i * 0.012, 0, 0), (0.07, 0.13, 0.028), 'thigh_l' if d > 0 else 'thigh_r', 'jade', sub=1, rugoso=0.1)
    b.fita([pel + V(0, -0.14, 0.05), pel + V(0, -0.18, -0.2), pel + V(0, -0.18, -0.34)], [0.10, 0.07, 0.003], 'pelvis', 'jade')
    b.fita([pel + V(0, -0.135, 0), pel + V(0.02, -0.155, -0.55)], [0.07, 0.008], 'pelvis', 'alvo')
    b.anel(pel + V(0, 0, 0.07), 0.155, 0.028, 'pelvis', 'jade')
    b.grava('palido')


# ---------- cera, fogo e areia ----------
def vela():  # esqueleto cuja cabeça é um círio aceso
    b = novo(corta=lambda p: True)
    s3, s1, pel, cab = b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis'), b.osso('Head')
    membros(b, 'faixa', 0.028, pernas=False)
    maos(b, 'faixa', 0.13, 0.012)
    costelas(b, 'faixa')
    c = cab + V(0, 0, 0.02)
    b.tubo([c + V(0, 0, -0.08), c + V(0, 0, 0.10), c + V(0, 0, 0.30)], [0.13, 0.10, 0.06], 'Head', 'vinho', 10)
    b.tubo([c + V(0, -0.02, 0.05), c + V(0, -0.02, 0.30), c + V(0, -0.02, 0.60)], [0.075, 0.062, 0.05], 'Head', 'cera', 10)
    g = random.Random(80)
    for i in range(10):
        a = TAU * i / 10
        p = c + V(math.cos(a) * 0.055, -0.02 + math.sin(a) * 0.055, 0.59)
        b.tubo([p, p - V(0, 0, g.uniform(0.07, 0.24))], [0.017, 0.008], 'Head', 'cera', 5)
    chamas(b, c + V(0, -0.02, 0.66), ('luz_amarela', 'luz_branca'), 7, 0.028, 0.22)
    b.rocha(c + V(0, -0.11, 0.10), (0.035, 0.015, 0.08), 'Head', 'luz_amarela', sub=2, rugoso=0.2)
    b.rocha(s3 + V(0, 0, 0.09), (0.21, 0.14, 0.10), 'spine_03', 'purpura_viva', sub=2, rugoso=0.08)
    for i in range(3):
        b.tubo([s3 + V(-0.16, -0.10, 0.10 - i * 0.07), s3 + V(0, -0.17, 0.02 - i * 0.07), s3 + V(0.16, -0.10, 0.10 - i * 0.07)], [0.01] * 3, 'spine_03', 'ouro', 5)
    b.tubo([pel + V(0, 0, 0.08), V(0, 0.01, 0.55), V(0, 0.02, 0.06)], [0.11, 0.17, 0.24], 'pelvis', 'vinho', 16)
    b.fita([pel + V(0, -0.13, 0.06), V(0, -0.215, 0.55), V(0, -0.265, 0.05)], [0.045, 0.055, 0.05], 'pelvis', 'cera')
    trapos(b, ('vinho', 'sangue'), 20, 0.92, 0.19, -0.05, 'pelvis', larg=0.04)
    for x, o in ((-0.2, 'spine_01'), (0.2, 'spine_01')):
        b.corrente(s1 + V(x, -0.05, 0), s1 + V(x * 3, 0.1, -0.35), o, 'ferrugem', elo=0.032, barriga=0.2)
    chamas(b, b.osso('hand_r') + V(-0.08, 0, 0.07), ('brasa_viva', 'luz_amarela'), 6, 0.035, 0.18, 'hand_r')
    b.grava('vela')


def farao_fogo():  # múmia em chamas, couraça dourada e dois braseiros
    b = novo(troca={'ranger': 'alvo', 'pele': 'alvo'}, corta=lambda p: p.z < 0.5 or (p.z > 1.55 and abs(p.x) < 0.2), sem=('cabelo', 'olhos'))
    cab, s3, s1, pel = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    c = cab + V(0, -0.01, 0.10)
    caveira(b, c, 'brasa_viva', 'luz_branca', 0.098)
    chamas(b, c + V(0, 0.07, 0.02), ('luz_amarela', 'brasa_viva', 'sangue_vivo'), 26, 0.11, 0.38)
    peitoral(b, ('ouro', 'sangue_vivo', 'ouro', 'jade_vivo', 'ouro'), 0.17, 0.10)
    b.rocha(s3 + V(0, -0.07, -0.05), (0.14, 0.085, 0.10), 'spine_03', 'ouro', sub=2, rugoso=0.08)
    for lado, k in LADOS:
        u, a, h = b.osso('upperarm_' + k), b.osso('lowerarm_' + k), b.osso('hand_' + k)
        for i, m in enumerate(('ouro', 'sangue_vivo', 'ouro')):
            b.rocha(u + V(lado * (0.04 + i * 0.05), 0, 0.075 - i * 0.02), (0.11 - i * 0.015, 0.14 - i * 0.02, 0.028), 'upperarm_' + k, m, sub=1, rugoso=0)
        p = u + V(lado * 0.17, 0, 0.18)
        b.tubo([u + V(lado * 0.12, 0, 0.06), p, p + V(0, 0, 0.05)], [0.02, 0.025, 0.07], 'upperarm_' + k, 'ouro', 8)
        chamas(b, p + V(0, 0, 0.1), ('brasa_viva', 'luz_amarela', 'sangue_vivo'), 9, 0.045, 0.28, 'upperarm_' + k, 90 + lado)
        b.tubo([a.lerp(h, 0.45), a.lerp(h, 0.92)], [0.065, 0.055], 'lowerarm_' + k, 'ouro', 8)
        chamas(b, h + V(lado * 0.09, 0, 0.02), ('brasa_viva', 'luz_amarela'), 8, 0.045, 0.18, 'hand_' + k, 92)
        b.fita([s3 + V(lado * 0.09, -0.14, 0.05), pel + V(lado * 0.2, -0.16, -0.05), pel + V(lado * 0.3, -0.12, -0.5)], [0.024, 0.028, 0.018], 'pelvis', 'sangue_vivo')
    b.anel(s1 + V(0, 0, -0.07), 0.14, 0.04, 'spine_01', 'ouro', seg=28)
    b.anel(s1 + V(0, -0.17, -0.07), 0.055, 0.018, 'spine_01', 'ouro', DE_PE, seg=20)
    b.rocha(s1 + V(0, -0.18, -0.07), (0.04, 0.022, 0.05), 'spine_01', 'luz_vermelha', sub=2, rugoso=0)
    for x, l, m in ((0.0, 0.50, 'jade'), (-0.11, 0.34, 'azul'), (0.11, 0.34, 'azul')):
        p = pel + V(x, -0.17, -0.03)
        pts = [p, p + V(x * 0.3, -0.04, -l), p + V(x * 0.3, -0.045, -l - 0.09)]
        b.fita(pts, [0.06, 0.055, 0.004], 'pelvis', m)
        b.tubo(pts, [0.008] * 3, 'pelvis', 'ouro', 4)
    trapos(b, ('cinza', 'vinho'), 20, 0.78, 0.15, -0.02)
    b.tubo([V(0, 0, 0.52), V(0, 0.02, 0.30), V(0.02, 0.02, 0.06)], [0.085, 0.05, 0.01], 'pelvis', 'alvo', 8)
    for i in range(6):
        b.anel(V(0, 0.02, 0.46 - i * 0.07), 0.08 - i * 0.01, 0.011, 'pelvis', 'cinza', Matrix.Rotation(0.2 if i % 2 else -0.2, 3, 'Y'), seg=16)
    b.grava('farao_fogo')


def rainha_areia():  # rainha mumificada de diadema alto e faixas ao vento
    b = novo(troca={'ranger': 'faixa_clara', 'pele': 'pele_morta', 'olhos': 'luz_branca', 'cabelo': 'breu'})
    cab, s3, s1, pel = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    c = cab + V(0, -0.01, 0.12)
    toucado(b, c + V(0, 0, 0.04), 'jade_vivo', 'ouro', 13, 0.26)
    b.anel(c + V(0, -0.03, 0.29), 0.055, 0.018, 'Head', 'ouro', DE_PE, seg=18)
    b.rocha(c + V(0, -0.03, 0.29), (0.042, 0.025, 0.042), 'Head', 'purpura_viva', sub=2, rugoso=0)
    longo(b, 'breu', 12, 0.3)
    peitoral(b, ('ouro', 'jade_vivo', 'ouro'), 0.15, 0.09)
    for lado, k in LADOS:
        u, a, h, t, j, f = (b.osso(n + k) for n in ('upperarm_', 'lowerarm_', 'hand_', 'thigh_', 'calf_', 'foot_'))
        cristais(b, u + V(lado * 0.02, 0, 0.04), 6, 0.17, 0.02, 'upperarm_' + k, 'prata', (lado, 0, 0.7), 0.45, 95)
        b.tubo([a.lerp(h, 0.45), a.lerp(h, 0.92)], [0.055, 0.045], 'lowerarm_' + k, 'ouro', 8)
        for i in range(8):
            p, o = (t.lerp(j, i / 4), 'thigh_') if i < 4 else (j.lerp(f, (i - 4) / 4), 'calf_')
            b.anel(p, 0.092 - i * 0.006, 0.009, o + k, 'pano_claro', Matrix.Rotation(0.3 * (-1) ** i, 3, 'Y'), seg=16)
    for z in (-0.02, -0.075):
        b.anel(s1 + V(0, 0, z), 0.14, 0.022, 'spine_01', 'ouro', seg=24)
    b.rocha(s1 + V(0, -0.16, -0.05), (0.035, 0.015, 0.045), 'spine_01', 'jade_vivo', sub=1, rugoso=0)
    b.fita([pel + V(0, -0.16, 0), pel + V(0, -0.2, -0.35), pel + V(0.04, -0.2, -0.75)], [0.07, 0.055, 0.02], 'pelvis', 'jade_vivo')
    b.fita([pel + V(0, 0.14, 0), pel + V(0.15, 0.25, -0.4), pel + V(0.42, 0.3, -0.85)], [0.12, 0.13, 0.01], 'pelvis', 'jade')
    g = random.Random(96)
    for i in range(8):
        d = 1 if i % 2 else -1
        p = s3 + V(d * 0.12, 0.1, g.uniform(-0.2, 0.1))
        e = V(d * g.uniform(0.45, 0.85), g.uniform(0.05, 0.3), g.uniform(-0.3, 0.45))
        b.fita([p, p + e * 0.35 + V(0, 0, 0.1), p + e * 0.7 - V(0, 0, 0.07), p + e], [0.025, 0.03, 0.022, 0.002], 'spine_03', 'pano_claro', V(0, 0, 1))
    b.grava('rainha_areia')


def esqueleto_areia(nome, escudo, semente):
    b = novo(corta=lambda p: True)
    cab, s3, s1, pel = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    membros(b, 'marfim', 0.028, 0.038, 6, junta=1.4)
    maos(b, 'marfim', 0.09, 0.012)
    pes(b, 'marfim')
    costelas(b, 'marfim')
    b.tubo([b.osso('neck_01'), cab + V(0, 0, 0.04)], [0.025, 0.025], 'neck_01', 'marfim', 6)
    c = cab + V(0, -0.01, 0.09)
    caveira(b, c, 'marfim', 'luz_ciano', 0.092)
    peitoral(b, ('ouro', 'jade_vivo', 'ouro'))
    for lado, k in LADOS:
        a, h = b.osso('lowerarm_' + k), b.osso('hand_' + k)
        b.tubo([a.lerp(h, 0.35), a.lerp(h, 0.9)], [0.045, 0.038], 'lowerarm_' + k, 'latao', 8)
    b.anel(pel + V(0, 0, 0.04), 0.14, 0.022, 'pelvis', 'ouro', seg=24)
    trapos(b, 'couro', 14, 0.32, 0.12, larg=0.03)
    return b, c, pel


def guarda_areia():
    b, c, pel = esqueleto_areia('guarda_areia', True, 1)
    toucado(b, c, 'jade_vivo', 'ouro', 15, 0.25)
    for d in (-1, 1):
        b.fita([c + V(d * 0.10, -0.03, 0.03), c + V(d * 0.11, -0.09, -0.14), c + V(d * 0.08, -0.13, -0.30)], [0.02, 0.022, 0.012], 'Head', 'jade_vivo')
    b.fita([pel + V(0, -0.14, 0.02), pel + V(0.02, -0.17, -0.35), pel + V(0.05, -0.17, -0.68)], [0.07, 0.055, 0.015], 'pelvis', 'jade')
    p = b.osso('hand_l') + V(0.02, -0.10, 0)
    for r, m in ((0.27, 'ouro'), (0.22, 'faixa'), (0.09, 'ouro')):
        b.rocha(p + V(0, -(0.27 - r) * 0.12, 0), (r, 0.03, r), 'hand_l', m, sub=3, rugoso=0)
    for i in range(10):
        t = TAU * i / 10
        b.tubo([p + V(math.cos(t) * 0.09, -0.06, math.sin(t) * 0.09), p + V(math.cos(t) * 0.21, -0.055, math.sin(t) * 0.21)], [0.012, 0.022], 'hand_l', 'jade_vivo', 4)
    caveira(b, p + V(0, -0.07, 0), 'ouro', 'breu', 0.05, 'hand_l')
    b.grava('guarda_areia')


def muralha_areia():
    b, c, pel = esqueleto_areia('muralha_areia', True, 2)
    toucado(b, c, 'sangue_vivo', 'ouro', 11, 0.21)
    b.anel(c + V(0, 0, 0.05), 0.1, 0.022, 'Head', 'azul')
    pavês(b, 'l', 'azul', 'ouro', 'sangue_vivo', 1.1, 0.22)
    for i in range(3):
        b.fita([pel + V(-0.08 + i * 0.08, -0.14, 0.02), pel + V(-0.09 + i * 0.09, -0.17, -0.28)], [0.03, 0.035], 'pelvis', 'latao')
    b.grava('muralha_areia')


TODOS = [ceifador_alado, vazio_roxo, cornuda, forjadeira, dama_lago, aurea, senhor_geada, mare_viva, abissal, sentinela_gelo,
         glacia, guizo, colosso_gelo, rimado, palido, vela, farao_fogo, rainha_areia, guarda_areia, muralha_areia]

if __name__ == '__main__':
    for f in (TODOS if len(sys.argv) < 2 else [x for x in TODOS if x.__name__ in sys.argv[1:]]):
        f()
