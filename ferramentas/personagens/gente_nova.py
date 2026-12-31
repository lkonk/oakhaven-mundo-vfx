# As restantes figuras das referências, em versão própria. Correr da raiz:  python ferramentas/personagens/gente_nova.py
import math, random, os, sys
import bpy, bmesh
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Matrix
from inimigos import Boneco, V, TAU, mat

DE_PE = Matrix.Rotation(math.pi / 2, 3, 'X')


def muda(b, troca):
    me = b.corpo.data
    for i, m in enumerate(me.materials):
        n = m.name.split('.')[0]
        if n in troca:
            me.materials[i] = mat(troca[n])


def apaga(b, quando):
    bm = bmesh.new()
    bm.from_mesh(b.corpo.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if quando(f.calc_center_median())], context='FACES')
    bm.to_mesh(b.corpo.data)
    bm.free()


def lado_de(c):
    return 'thigh_l' if c > 0.3 else 'thigh_r' if c < -0.3 else 'pelvis'


def saia(b, m, r0, r1, z1, n=16, orla=None, larg=(0.05, 0.085), abre=None):
    base = b.osso('pelvis')
    for i in range(n):
        a = TAU * i / n
        d = V(math.cos(a), math.sin(a) * 0.8, 0)
        if abre and math.sin(a) < -abre:
            continue
        l = V(-math.sin(a), math.cos(a), 0)
        p = base + d * r0 + V(0, 0, 0.04)
        q = base + d * (r0 + r1) / 2 * 1.02
        q.z = (base.z + z1) / 2
        f = base + d * r1
        f.z = z1
        o = lado_de(math.cos(a))
        b.fita([p, q, f], [larg[0], (larg[0] + larg[1]) / 2, larg[1]], o, m[i % len(m)], l)
        if orla:
            b.fita([f + d * 0.006 + V(0, 0, 0.05), f + d * 0.012], [larg[1] + 0.004] * 2, o, orla, l)


def aba(b, c, raio, m, forro, inclina=0.0, seg=28, onda=0.0):
    roda = Matrix.Rotation(inclina, 3, 'Y') @ Matrix.Rotation(math.radians(-12), 3, 'X')
    for z, mm in ((0.012, m), (-0.004, forro)):
        vs, fs = [], []
        for k, (r, h) in enumerate(((0.09, 0.02), (raio * 0.65, 0.0), (raio, -0.02))):
            for i in range(seg):
                a = TAU * i / seg
                vs.append(c + roda @ V(math.cos(a) * r, math.sin(a) * r, h + z + (math.sin(a * 9) * onda if k == 2 else 0)))
        for k in range(2):
            for i in range(seg):
                j = (i + 1) % seg
                fs.append((k * seg + i, k * seg + j, (k + 1) * seg + j, (k + 1) * seg + i))
        b.peca(vs, fs, 'Head', mm)


def chifre(b, pts, r, o, m, lados=6):
    b.tubo(pts, [r * (1 - i / len(pts)) + 0.002 for i in range(len(pts))], o, m, lados)


def longo(b, m, n, comp, o='Head', larg=0.022, fora=0.11):
    r, c = random.Random(n), b.osso('Head')
    for i in range(n):
        a = math.radians(-15 + 210 * i / (n - 1))
        d, l = V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0)
        p = c + d * 0.09 + V(0, 0.01, 0.17)
        b.fita([p, p + d * 0.06 - V(0, 0, 0.14), p + d * fora * r.uniform(0.6, 1.3) - V(0, -0.03, comp * r.uniform(0.75, 1.15))], [0.016, larg, 0.002], o, m, l)


# ---------- Bruxa de azul: chapéu de folhos, trança e saia rodada ----------
def bruxa():
    b = Boneco('cinzeira')
    muda(b, {'ranger': 'azul'})
    c = b.osso('Head') + V(0, 0.01, 0.18)
    aba(b, c, 0.46, 'azul', 'azul_escuro', onda=0.018)
    b.tubo([c, c + V(0, 0.02, 0.16), c + V(0.04, 0.05, 0.28), c + V(0.11, 0.08, 0.26)], [0.135, 0.085, 0.035, 0.006], 'Head', 'azul', 12)
    b.anel(c + V(0, 0, 0.045), 0.128, 0.012, 'Head', 'ouro')
    b.rocha(c + V(0, -0.14, 0.05), (0.025, 0.012, 0.03), 'Head', 'luz_ciano', sub=1, rugoso=0)
    for i in range(9):
        p = c + V(-0.10 - i * 0.012, 0.08 + i * 0.012, -0.25 - i * 0.065)
        b.rocha(p, (0.04 - i * 0.002, 0.035, 0.045), 'spine_03', 'cabelo_ruivo', sub=1, rugoso=0.1)
    s3 = b.osso('spine_03')
    for lado, k in ((1, 'l'), (-1, 'r')):
        b.rocha(b.osso('upperarm_' + k) + V(lado * 0.06, 0, 0), (0.10, 0.09, 0.09), 'upperarm_' + k, 'azul', sub=2, rugoso=0.08)
        b.anel(b.osso('hand_' + k) - V(lado * 0.04, 0, 0), 0.045, 0.016, 'lowerarm_' + k, 'pena', Matrix.Rotation(math.pi / 2, 3, 'Y'))
    b.anel(b.osso('neck_01') + V(0, 0, 0.01), 0.08, 0.022, 'neck_01', 'pena')
    b.rocha(s3 + V(0, -0.15, 0.13), (0.022, 0.012, 0.028), 'spine_03', 'ouro', sub=1, rugoso=0)
    saia(b, ['azul', 'azul', 'azul_escuro'], 0.13, 0.52, 0.34, 26, 'azul_escuro', (0.035, 0.075))
    saia(b, ['pena'], 0.10, 0.46, 0.26, 22, None, (0.02, 0.07))
    b.grava('bruxa')


# ---------- Carpideira: chapéu de ponta torta, manto verde-mar ----------
def carpideira():
    b = Boneco('cinzeira')
    muda(b, {'ranger': 'vinho'})
    c = b.osso('Head') + V(0, 0.01, 0.17)
    aba(b, c, 0.56, 'jade', 'vinho', onda=0.006)
    b.tubo([c, c + V(0, 0, 0.13), c + V(-0.02, 0.01, 0.25), c + V(0.02, 0.03, 0.37), c + V(-0.07, 0.05, 0.45), c + V(-0.16, 0.06, 0.40), c + V(-0.19, 0.06, 0.30)],
           [0.14, 0.11, 0.08, 0.06, 0.038, 0.018, 0.003], 'Head', 'jade', 10)
    b.anel(c + V(0, -0.115, 0.14), 0.045, 0.012, 'Head', 'ouro', DE_PE, seg=16)
    b.anel(c + V(0, 0, 0.05), 0.128, 0.012, 'Head', 'couro')
    s3, base = b.osso('spine_03'), b.osso('pelvis')
    for i in range(15):  # capa a abrir no chão em pontas
        t = i / 14 * 2 - 1
        p = s3 + V(t * 0.19, 0.10 - abs(t) * 0.05, 0.13)
        m1 = base + V(t * 0.36, 0.20 - abs(t) * 0.12, -0.25)
        f = V(t * 0.72, 0.26 - abs(t) * 0.2, 0.02)
        b.fita([p, m1, f, f + V(t * 0.16, 0, 0.11)], [0.04, 0.065, 0.055, 0.002], 'spine_01', 'jade' if i % 4 != 2 else 'vinho')
    for lado, k in ((1, 'l'), (-1, 'r')):
        a, h = b.osso('lowerarm_' + k), b.osso('hand_' + k)
        b.tubo([a - V(lado * 0.1, 0, 0), a.lerp(h, 0.4), a.lerp(h, 0.85)], [0.075, 0.085, 0.11], 'lowerarm_' + k, 'jade', 10)
        b.rocha(b.osso('upperarm_' + k) + V(lado * 0.03, 0, 0.02), (0.12, 0.11, 0.09), 'upperarm_' + k, 'jade', sub=2, rugoso=0.1)
    saia(b, ['vinho', 'vinho', 'jade'], 0.13, 0.30, 0.07, 18, None, (0.045, 0.07))
    for i in range(4):
        z = base.z - 0.08 - i * 0.14
        y = -0.17 - i * 0.04
        b.tubo([V(-0.06, y, z), V(0, y - 0.025, z - 0.05), V(0.06, y, z)], [0.008] * 3, 'pelvis', 'jade', 5)
    r = random.Random(4)
    for i in range(11):  # runas soltas
        p = c + V(r.uniform(-0.62, 0.62), r.uniform(-0.1, 0.2), r.uniform(-0.45, 0.25))
        b.tubo([p, p + V(0.02, 0, 0.03), p + V(-0.015, 0, 0.055)], [0.006] * 3, 'spine_03', 'luz_ciano', 4)
    longo(b, 'cabelo_ruivo', 10, 0.30)
    b.grava('carpideira')


# ---------- Viúva: chapelão branco com um rosto lá dentro, vestido justo e dois fantasmas ----------
def viuva():
    b = Boneco('cinzeira')
    muda(b, {'ranger': 'alvo', 'pele': 'pele_morta'})
    cab, base, s1 = b.osso('Head'), b.osso('pelvis'), b.osso('spine_01')
    c = cab + V(0, 0.09, 0.14)
    for dx, dz, rx, rz, m in ((0, 0, 0.33, 0.27, 'alvo'), (0.24, 0.20, 0.13, 0.30, 'alvo'), (-0.25, 0.14, 0.17, 0.25, 'alvo'), (0.12, -0.02, 0.28, 0.12, 'alvo'), (-0.12, -0.02, 0.24, 0.20, 'alvo')):
        b.rocha(c + V(dx, 0.04, dz), (rx, 0.055, rz), 'Head', m, sub=3, rugoso=0.05)
    b.rocha(c + V(0.25, -0.02, 0.27), (0.055, 0.02, 0.14), 'Head', 'veu', sub=2, rugoso=0.05)
    f = c + V(-0.19, -0.035, 0.07)
    b.rocha(f, (0.12, 0.03, 0.14), 'Head', 'ferro_negro', sub=2, rugoso=0.3)
    for dx, dz, t in ((-0.035, 0.03, 0.028), (0.045, 0.01, 0.022), (0.005, -0.055, 0.015)):
        b.rocha(f + V(dx, -0.03, dz), (t, 0.012, t * 1.2), 'Head', 'luz_ciano', sub=1, rugoso=0)
    longo(b, 'breu', 12, 0.14, fora=0.02)
    for lado, k in ((1, 'l'), (-1, 'r')):
        b.rocha(b.osso('upperarm_' + k) + V(lado * 0.04, 0, 0.01), (0.09, 0.085, 0.085), 'upperarm_' + k, 'alvo', sub=2, rugoso=0.05)
        h = b.osso('hand_' + k)
        for i in range(3):
            p = h + V(lado * 0.09, (i - 1) * 0.03, 0)
            b.tubo([p, p + V(lado * 0.14, (i - 1) * 0.03, -0.02)], [0.012, 0.001], 'hand_' + k, 'pele_morta', 4)
    b.tubo([s1 + V(0, 0, -0.04), s1 + V(0, 0, 0.09)], [0.125, 0.115], 'spine_01', 'veu', 18)
    z = base.z
    b.tubo([V(0, 0.02, z + 0.08), V(0, 0.02, z - 0.12), V(0, 0.02, z - 0.55)], [0.135, 0.19, 0.15], 'pelvis', 'alvo', 20)
    saia(b, ['alvo'], 0.14, 0.42, 0.02, 24, 'veu', (0.035, 0.065))
    pts = [V(0.05, -0.20, z - 0.02), V(0.11, -0.22, z - 0.28), V(0.04, -0.23, z - 0.55), V(0.12, -0.34, 0.1)]
    b.fita(pts, [0.03, 0.05, 0.04, 0.02], 'pelvis', 'veu')
    for x, zz in ((0.55, 0.55), (-0.52, 0.30)):
        p = V(x, -0.05, zz)
        b.rocha(p, (0.11, 0.09, 0.12), 'root', 'veu', sub=2, rugoso=0.05)
        b.tubo([p - V(0, 0, 0.07), p + V(x * 0.1, 0, -0.2), p + V(x * 0.3, 0, -0.27)], [0.095, 0.045, 0.002], 'root', 'veu', 8)
        for d in (-0.035, 0.035):
            b.rocha(p + V(d, -0.09, 0.02), (0.022, 0.012, 0.03), 'root', 'breu', sub=1, rugoso=0)
    b.grava('viuva')


# ---------- Penitente: vestido claro, xaile negro e o halo de eclipse ----------
def penitente():
    b = Boneco('cinzeira')
    muda(b, {'ranger': 'pena', 'pele': 'alvo'})
    cab, s3, s1 = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01')
    b.anel(cab + V(0, 0.16, 0.05), 0.36, 0.022, 'Head', 'luz_branca', DE_PE, seg=48, achata=0.6)
    b.anel(cab + V(0, -0.005, 0.15), 0.11, 0.014, 'Head', 'ouro', Matrix.Rotation(math.radians(20), 3, 'X'))
    for x in (-0.07, 0, 0.07):
        b.rocha(cab + V(x, -0.09 + abs(x) * 0.3, 0.20), (0.028, 0.02, 0.028), 'Head', 'marfim', sub=1, rugoso=0)
    for i in range(8):
        b.rocha(cab + V(-0.13 - i * 0.028, 0.02, 0.0 - i * 0.03), (0.03 - i * 0.002, 0.028, 0.032), 'Head', 'breu', sub=1, rugoso=0.1)
    for lado, k in ((1, 'l'), (-1, 'r')):  # xaile com escamas de latão
        u, a, h = b.osso('upperarm_' + k), b.osso('lowerarm_' + k), b.osso('hand_' + k)
        for i in range(8):
            p = u.lerp(h, i / 8)
            o = ('upperarm_' if i < 4 else 'lowerarm_') + k
            fim = p + V(0, 0.04, -0.16 - math.sin(i / 7 * math.pi) * 0.22)
            b.fita([p + V(0, 0.03, 0.02), fim], [0.04, 0.045], o, 'breu')
            for j in (0.45, 0.85):
                b.rocha(p.lerp(fim, j) + V(0, -0.014, 0), (0.014, 0.006, 0.018), o, 'ouro', sub=1, rugoso=0)
        b.anel(h - V(lado * 0.03, 0, 0), 0.042, 0.011, 'lowerarm_' + k, 'prata', Matrix.Rotation(math.pi / 2, 3, 'Y'))
        b.corrente(h, h + V(0, -0.02, -0.55), 'hand_' + k, 'prata', elo=0.025)
    b.tubo([s3 + V(0, -0.15, 0.08), s1 + V(0, -0.15, 0.02), s1 + V(0, -0.16, -0.16)], [0.02, 0.045, 0.001], 'spine_01', 'ouro', 4)
    saia(b, ['pena', 'pena', 'cinza'], 0.12, 0.26, 0.28, 18, 'ouro', (0.04, 0.06), 0.93)
    b.grava('penitente')


# ---------- Fundidor: anão-forja de barba em brasa ----------
def fundidor():
    b = Boneco('bruto', sem=('osso',))
    muda(b, {'ferro': 'ouro', 'ranger': 'ferro_negro', 'pele': 'pele_morta'})
    r = random.Random(9)
    cab, s3, s1 = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01')
    c = cab + V(0, -0.02, 0.10)
    apaga(b, lambda p: p.z > 1.62 and abs(p.x) < 0.25)
    b.rocha(c, (0.12, 0.12, 0.13), 'Head', 'pele_morta', sub=2, rugoso=0.08)
    for x in (-0.045, 0.045):
        b.rocha(c + V(x, -0.11, 0.01), (0.026, 0.012, 0.011), 'Head', 'luz_amarela', sub=1, rugoso=0)
        chifre(b, [c + V(x * 0.3, -0.12, 0.045), c + V(x * 2.6, -0.11, 0.09), c + V(x * 4.2, -0.06, 0.10)], 0.028, 'Head', 'brasa_viva')
    b.rocha(c + V(0, -0.12, -0.03), (0.028, 0.03, 0.035), 'Head', 'pele_morta', sub=1, rugoso=0)
    for i in range(46):  # juba e barba de fogo
        a = math.radians(-30 + 240 * i / 45)
        d = V(math.cos(a), max(math.sin(a), -0.2), 0.5 + math.sin(a))
        p = c + V(math.cos(a) * 0.11, 0.02, math.sin(a) * 0.11)
        chifre(b, [p, p + d * 0.10 + V(0, 0.05, 0.04), p + d * r.uniform(0.14, 0.27) + V(r.uniform(-0.05, 0.05), 0.09, 0.14)], 0.045, 'Head', ('brasa_viva', 'luz_amarela', 'brasa_viva')[i % 3], 5)
    for i in range(30):
        x = r.uniform(-0.13, 0.13)
        p = c + V(x, -0.12, -0.05)
        chifre(b, [p, p + V(x * 0.4, -0.12, -0.16), p + V(x * 0.2 + r.uniform(-0.03, 0.03), -0.09, -0.34 - r.random() * 0.2 + abs(x))], 0.042, 'Head', 'luz_amarela' if i % 4 == 0 else 'brasa_viva', 5)
    for lado, k in ((1, 'l'), (-1, 'r')):
        u = b.osso('upperarm_' + k)
        b.rocha(u + V(lado * 0.05, 0, 0.07), (0.20, 0.19, 0.12), 'upperarm_' + k, 'ferro_negro', sub=2, rugoso=0.05)
        b.anel(u + V(lado * 0.07, 0, 0.055), 0.18, 0.022, 'upperarm_' + k, 'ouro', Matrix.Rotation(math.radians(lado * 16), 3, 'Y'))
        chifre(b, [u + V(lado * 0.10, 0, 0.14), u + V(lado * 0.18, 0, 0.28), u + V(lado * 0.14, 0, 0.40)], 0.065, 'upperarm_' + k, 'ouro')
        h = b.osso('lowerarm_' + k).lerp(b.osso('hand_' + k), 0.7)
        b.anel(h, 0.09, 0.028, 'lowerarm_' + k, 'ouro', Matrix.Rotation(math.pi / 2, 3, 'Y'))
    for z, m in ((0.0, 'ouro'), (-0.07, 'ferro_negro')):
        b.anel(s1 + V(0, 0.0, z), 0.23, 0.035, 'spine_01', m, seg=32)
    for i in range(5):
        b.rocha(s1 + V((i - 2) * 0.085, -0.25 + abs(i - 2) * 0.025, 0), (0.028, 0.018, 0.035), 'spine_01', 'luz_vermelha', sub=1, rugoso=0)
    for i in range(14):
        a = TAU * i / 14
        d = V(math.cos(a), math.sin(a) * 0.75, 0)
        p = b.osso('pelvis') + d * 0.22
        b.fita([p, p + d * 0.06 - V(0, 0, 0.36)], [0.06, 0.07], lado_de(math.cos(a)), 'ferro_negro', V(-math.sin(a), math.cos(a), 0))
        b.fita([p + d * 0.065 - V(0, 0, 0.36), p + d * 0.075 - V(0, 0, 0.42)], [0.072, 0.02], lado_de(math.cos(a)), 'ouro', V(-math.sin(a), math.cos(a), 0))
    b.grava('fundidor')


# ---------- Alferes: couraça carmim e cabeleira em chamas ----------
def alferes():
    b = Boneco('cinzeira')
    muda(b, {'ranger': 'breu', 'cabelo': 'brasa_viva', 'pele': 'pele_morta'})
    r = random.Random(15)
    cab, s3, s1 = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01')
    for i in range(30):  # cabelo que arde, puxado para um lado
        p = cab + V(r.uniform(-0.04, 0.10), 0.09, r.uniform(0.08, 0.19))
        e = V(r.uniform(0.35, 0.85), r.uniform(0.1, 0.3), r.uniform(-0.55, 0.1))
        m = ('brasa_viva', 'brasa_viva', 'luz_amarela', 'sangue_vivo')[i % 4]
        chifre(b, [p, p + V(e.x * 0.35, e.y, 0.05), p + V(e.x * 0.75, e.y, e.z * 0.4), p + e], 0.055, 'Head', m, 5)
    b.rocha(s3 + V(0, -0.075, 0.0), (0.135, 0.075, 0.13), 'spine_03', 'sangue_vivo', sub=2, rugoso=0.12)
    b.anel(b.osso('neck_01'), 0.075, 0.025, 'neck_01', 'sangue_vivo')
    for lado, k in ((1, 'l'), (-1, 'r')):
        u, a, h = b.osso('upperarm_' + k), b.osso('lowerarm_' + k), b.osso('hand_' + k)
        for i in range(3):
            p = u + V(lado * i * 0.05, 0, 0.045 - i * 0.012)
            b.rocha(p, (0.065, 0.09, 0.035), 'upperarm_' + k, 'sangue_vivo', sub=1, rugoso=0.15)
            chifre(b, [p, p + V(lado * 0.06, 0, 0.10 - i * 0.02)], 0.028, 'upperarm_' + k, 'ferro_negro', 4)
        b.tubo([a, a.lerp(h, 0.9)], [0.058, 0.045], 'lowerarm_' + k, 'sangue_vivo', 8)
        t, j, f = b.osso('thigh_' + k), b.osso('calf_' + k), b.osso('foot_' + k)
        b.tubo([t.lerp(j, 0.35), j], [0.085, 0.066], 'thigh_' + k, 'sangue_vivo', 8)
        b.tubo([j, j.lerp(f, 0.92)], [0.07, 0.052], 'calf_' + k, 'sangue_vivo', 8)
        chifre(b, [j + V(0, -0.06, 0), j + V(0, -0.14, 0.09)], 0.035, 'calf_' + k, 'ferro_negro', 4)
    b.anel(s1 + V(0, 0, -0.08), 0.14, 0.018, 'spine_01', 'ouro')
    saia(b, ['breu'], 0.12, 0.25, 0.62, 16, None, (0.04, 0.05), 0.6)
    b.grava('alferes')


# ---------- Semeador: espírito do vento, sem rosto, folhas à volta ----------
def semeador():
    b = Boneco('cinzeira')
    muda(b, {'ranger': 'folha', 'pele': 'folha_clara', 'olhos': 'folha_clara'})
    apaga(b, lambda p: p.z < 0.62)
    r = random.Random(21)
    cab = b.osso('Head')
    b.rocha(cab + V(0, -0.015, 0.09), (0.105, 0.115, 0.135), 'Head', 'folha_clara', sub=3, rugoso=0)
    for i in range(34):
        p = cab + V(r.uniform(-0.08, 0.08), r.uniform(-0.09, 0.06), r.uniform(0.16, 0.22))
        e = V(r.uniform(0.3, 0.95), r.uniform(0.0, 0.3), r.uniform(-0.45, 0.15))
        b.fita([p, p + V(e.x * 0.3, e.y * 0.4, 0.05), p + V(e.x * 0.65, e.y, e.z * 0.3), p + e], [0.012, 0.022, 0.014, 0.001], 'Head', 'trigo', V(0, 0, 1))
    z = b.osso('pelvis').z
    b.tubo([V(0, 0.02, z), V(0.05, 0.02, z - 0.25), V(-0.06, 0.02, z - 0.48), V(0.05, 0.02, z - 0.68), V(0.0, 0.02, 0.06)], [0.16, 0.12, 0.085, 0.045, 0.004], 'pelvis', 'folha', 10)
    for k in range(3):
        b.tubo([V(math.cos(i * 0.8 + k * 2.1) * (0.18 - i * 0.012), math.sin(i * 0.8 + k * 2.1) * (0.14 - i * 0.01), z - i * 0.085) for i in range(11)],
               [0.016] * 9 + [0.008, 0.001], 'pelvis', 'folha_clara' if k else 'trigo', 5)
    for i in range(46):  # folhas em espiral
        a, h = i * 0.7, 0.15 + i * 0.026
        p = V(math.cos(a) * (0.26 + r.random() * 0.22), math.sin(a) * (0.22 + r.random() * 0.18), h)
        d = V(-math.sin(a), math.cos(a), r.uniform(-0.6, 0.6)) * 0.05
        b.fita([p - d, p, p + d], [0.002, 0.025, 0.002], 'root', 'folha_seca', V(math.cos(a), math.sin(a), 0.5).normalized())
    b.grava('semeador')


# ---------- Escudeiro: cavaleiro de névoa, sem pernas, com pavês ----------
def escudeiro():
    b = Boneco('cavaleiro', sem=('osso',))
    muda(b, {n: 'nevoa' for n in ('ranger', 'pele', 'campones', 'ferro', 'metal', 'couro')})
    apaga(b, lambda p: p.z < 0.9)
    cab, s3, base = b.osso('Head'), b.osso('spine_03'), b.osso('pelvis')
    c = cab + V(0, -0.01, 0.10)
    b.tubo([c + V(0, 0, z) for z in (-0.09, 0.02, 0.12, 0.17)], [0.11, 0.125, 0.09, 0.01], 'Head', 'nevoa_clara', 8)
    for a in (-0.7, 0, 0.7):
        chifre(b, [c + V(a * 0.06, 0, 0.14), c + V(a * 0.16, 0.02, 0.27), c + V(a * 0.24, 0.10, 0.30)], 0.03, 'Head', 'nevoa_clara', 4)
    b.tubo([c + V(-0.065, -0.122, 0.03), c + V(0.065, -0.122, 0.03)], [0.011, 0.011], 'Head', 'luz_ciano', 4)
    b.rocha(s3 + V(0, -0.10, 0.04), (0.18, 0.07, 0.15), 'spine_03', 'nevoa_clara', sub=2, rugoso=0.05)
    for lado, k in ((1, 'l'), (-1, 'r')):
        u = b.osso('upperarm_' + k)
        for i in range(3):
            b.rocha(u + V(lado * i * 0.06, 0, 0.06 - i * 0.015), (0.08, 0.12, 0.05), 'upperarm_' + k, 'nevoa_clara', sub=1, rugoso=0.1)
            chifre(b, [u + V(lado * i * 0.07, 0, 0.09), u + V(lado * (i * 0.07 + 0.07), 0, 0.20 - i * 0.03)], 0.03, 'upperarm_' + k, 'nevoa', 4)
    z = base.z
    b.tubo([V(0, 0, z + 0.08), V(0.03, 0.02, z - 0.2), V(-0.04, 0.06, z - 0.45), V(0.06, 0.12, z - 0.68), V(0.16, 0.18, z - 0.82)], [0.15, 0.13, 0.08, 0.04, 0.002], 'pelvis', 'nevoa_clara', 12)
    for x in (-0.14, 0.14):
        b.fita([base + V(x, -0.08, 0.06), base + V(x * 1.25, -0.11, -0.42)], [0.06, 0.004], 'pelvis', 'nevoa')
    h = b.osso('hand_l')
    p = h + V(0.04, -0.09, 0)  # pavês
    vs = [V(x, y, zz) for y in (-0.02, 0.02) for x, zz in ((-0.22, 0.30), (-0.14, 0.38), (0, 0.33), (0.14, 0.38), (0.22, 0.30), (0.19, -0.38), (0, -0.46), (-0.19, -0.38))]
    vs = [v + p for v in vs]
    fs = [tuple(range(8)), tuple(range(15, 7, -1))] + [(i, (i + 1) % 8, (i + 1) % 8 + 8, i + 8) for i in range(8)]
    b.peca(vs, fs, 'hand_l', 'nevoa')
    b.tubo(vs[:8] + vs[:1], [0.018] * 9, 'hand_l', 'nevoa_clara', 5)
    b.rocha(p + V(0, -0.035, 0), (0.07, 0.025, 0.11), 'hand_l', 'luz_ciano', sub=1, rugoso=0.1)
    b.grava('escudeiro')


# ---------- Gelado: carniçal de gelo, cristas e garras ----------
def gelado():
    b = Boneco('carnical')
    muda(b, {'pele': 'gelo_pele', 'campones': 'ferro_negro', 'osso': 'espuma'})
    r = random.Random(27)
    cab = b.osso('Head')
    longo(b, 'alvo', 18, 0.62)
    for o, n, t in (('spine_01', 2, 0.07), ('spine_02', 2, 0.10), ('spine_03', 3, 0.14)):
        for i in range(n):
            p = b.osso(o) + V(0, 0.08, i * 0.07)
            chifre(b, [p, p + V(0, t, 0.08)], 0.035, o, 'gelo_vivo', 4)
    for lado, k in ((1, 'l'), (-1, 'r')):
        u, a, h = b.osso('upperarm_' + k), b.osso('lowerarm_' + k), b.osso('hand_' + k)
        for i in range(3):
            p = u + V(lado * i * 0.05, 0, 0.04)
            chifre(b, [p, p + V(lado * (0.03 + i * 0.02), 0.03, 0.16 - i * 0.03)], 0.04, 'upperarm_' + k, 'gelo_vivo', 4)
            q = a.lerp(h, 0.2 + i * 0.25)
            chifre(b, [q, q + V(lado * 0.08, 0.10, 0)], 0.028, 'lowerarm_' + k, 'espuma', 4)
            d = h + V(lado * 0.08, (i - 1) * 0.04, 0)
            chifre(b, [d, d + V(lado * 0.12, (i - 1) * 0.03, -0.02), d + V(lado * 0.19, (i - 1) * 0.05, -0.10)], 0.02, 'hand_' + k, 'espuma', 5)
        f = b.osso('foot_' + k)
        for x in (-0.06, 0, 0.06):
            chifre(b, [f + V(x * 0.5, -0.06, -0.04), f + V(x * 1.5, -0.24, -0.07)], 0.03, 'foot_' + k, 'gelo_pele', 5)
    base = b.osso('pelvis')
    for i in range(13):
        a = TAU * i / 13
        d = V(math.cos(a), math.sin(a) * 0.7, 0)
        p = base + d * 0.14
        b.fita([p, p + d * 0.05 - V(0, 0, r.uniform(0.25, 0.48))], [0.04, 0.003], lado_de(math.cos(a)), 'ferro_negro' if i % 3 else 'jade', V(-math.sin(a), math.cos(a), 0))
    b.grava('gelado')


# ---------- Centurião: tronco de armadura sobre corpo de serpente ----------
def centuriao():
    b = Boneco('cavaleiro', sem=('osso',))
    muda(b, {'ranger': 'sangue_vivo', 'campones': 'sangue_vivo', 'ferro': 'ouro', 'metal': 'ouro', 'pele': 'ferro_negro'})
    apaga(b, lambda p: p.z < 0.92)
    base, s3, cab = b.osso('pelvis'), b.osso('spine_03'), b.osso('Head')
    pts = [V(0, 0, base.z + 0.05), V(0, -0.02, 0.72), V(0.03, 0.06, 0.45), V(0.0, 0.10, 0.20), V(-0.20, -0.02, 0.12)]
    for k in range(17):
        a = math.radians(200 + k * 30)
        r = 0.42 - k * 0.006
        pts.append(V(math.cos(a) * r + 0.12, math.sin(a) * r * 0.8 + 0.12, 0.11 - k * 0.003))
    pts += [V(0.62, 0.35, 0.07), V(0.85, 0.20, 0.10), V(0.95, 0.05, 0.22)]
    n = len(pts)
    raios = [0.15, 0.135, 0.13, 0.135, 0.13] + [0.12 - 0.11 * i / (n - 6) for i in range(n - 5)]
    b.tubo(pts, raios, 'pelvis', 'ferro_negro', 12)
    for i in range(1, 16):  # placas
        d = (pts[i + 1] - pts[i - 1]).normalized()
        roda = d.to_track_quat('Z', 'Y').to_matrix()
        b.anel(pts[i], raios[i], 0.022, 'pelvis', 'sangue_vivo' if i < 6 else 'breu', roda, seg=20)
        if i < 7:
            b.anel(pts[i].lerp(pts[i + 1], 0.45), raios[i] + 0.008, 0.008, 'pelvis', 'ouro', roda, seg=20)
    c = cab + V(0, -0.01, 0.10)
    b.tubo([c + V(0, 0, z) for z in (-0.08, 0.03, 0.13, 0.18)], [0.12, 0.13, 0.09, 0.01], 'Head', 'sangue_vivo', 10)
    b.rocha(c + V(0, -0.105, -0.01), (0.075, 0.04, 0.095), 'Head', 'marfim', sub=2, rugoso=0.05)
    for x in (-0.028, 0.028):
        b.rocha(c + V(x, -0.142, 0.015), (0.018, 0.01, 0.018), 'Head', 'breu', sub=1, rugoso=0)
    for i in range(7):
        a = math.radians(30 + i * 20)
        chifre(b, [c + V(math.cos(a) * 0.10, 0, 0.10), c + V(math.cos(a) * 0.24, 0.02, 0.10 + math.sin(a) * 0.20)], 0.022, 'Head', 'ouro', 4)
    for lado, k in ((1, 'l'), (-1, 'r')):
        u = b.osso('upperarm_' + k)
        b.rocha(u + V(lado * 0.06, 0, 0.06), (0.17, 0.17, 0.09), 'upperarm_' + k, 'sangue_vivo', sub=2, rugoso=0.04)
        b.anel(u + V(lado * 0.08, 0, 0.04), 0.155, 0.018, 'upperarm_' + k, 'ouro', Matrix.Rotation(math.radians(lado * 15), 3, 'Y'))
        for i in range(11):  # franjas de ouro
            a = math.radians(-90 + i * 18)
            p = u + V(lado * (0.08 + math.cos(a) * 0.15), math.sin(a) * 0.15, 0.03)
            b.tubo([p, p - V(0, 0, 0.11)], [0.011, 0.007], 'upperarm_' + k, 'ouro', 4)
    b.grava('centuriao')


# ---------- Bispo: múmia coroada, faixas e toucado listado ----------
def bispo():
    b = Boneco('cinzeira', sem=('cabelo', 'olhos'))
    muda(b, {'ranger': 'faixa', 'pele': 'faixa'})
    apaga(b, lambda p: p.z > 1.55 and abs(p.x) < 0.2)
    r = random.Random(31)
    cab, s3, s1, base = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    c = cab + V(0, -0.01, 0.10)
    b.rocha(c, (0.095, 0.105, 0.115), 'Head', 'marfim', sub=3, rugoso=0)
    for x in (-0.037, 0.037):
        b.rocha(c + V(x, -0.095, 0.005), (0.028, 0.015, 0.026), 'Head', 'breu', sub=2, rugoso=0)
    b.rocha(c + V(0, -0.107, -0.035), (0.011, 0.008, 0.016), 'Head', 'breu', sub=1, rugoso=0)
    b.tubo([c + V(-0.045, -0.085, -0.07), c + V(0, -0.098, -0.072), c + V(0.045, -0.085, -0.07)], [0.009] * 3, 'Head', 'breu', 4)
    for i in range(13):  # leque do toucado, listado
        a = math.radians(-10 + 200 * i / 12)
        d = V(math.cos(a), 0, math.sin(a))
        b.fita([c + d * 0.10 + V(0, 0.0, 0.04), c + d * 0.25 + V(0, 0.02, 0.07)], [0.018, 0.032], 'Head', 'jade_vivo' if i % 2 else 'ouro', V(-d.z, 0, d.x))
    for lado in (-1, 1):
        for i in range(8):
            p = c + V(lado * (0.11 + i * 0.006), 0.0, 0.05 - i * 0.04)
            b.tubo([p, p - V(0, 0, 0.035)], [0.038, 0.04], 'Head', 'jade_vivo' if i % 2 else 'ouro', 6)
    b.anel(c + V(0, 0, 0.075), 0.10, 0.016, 'Head', 'ouro')
    for k, (z, m) in enumerate(((0.0, 'ouro'), (-0.035, 'jade_vivo'), (-0.07, 'ouro'))):
        b.anel(s3 + V(0, -0.01, 0.16 + z), 0.11 + k * 0.035, 0.02, 'spine_03', m, seg=32)
    for i in range(22):  # faixas soltas
        o = r.choice(['spine_03', 'spine_01', 'thigh_l', 'thigh_r', 'calf_l', 'calf_r', 'lowerarm_l', 'lowerarm_r'])
        raio = {'spine_03': 0.14, 'spine_01': 0.125, 'thigh': 0.095, 'calf_': 0.07, 'lower': 0.055}[o if o in ('spine_03', 'spine_01') else o[:5]]
        p = b.osso(o)
        if 'arm' in o:
            roda, p = Matrix.Rotation(math.pi / 2 + r.uniform(-0.3, 0.3), 3, 'Y'), p + V((1 if o[-1] == 'l' else -1) * r.uniform(0.02, 0.2), 0, 0)
        else:
            roda, p = Matrix.Rotation(r.uniform(-0.35, 0.35), 3, 'Y'), p - V(0, 0, r.uniform(0, 0.2) if o[:2] != 'sp' else 0)
        b.anel(p, raio, 0.011, o, 'pena' if i % 3 else 'corda', roda, seg=18, achata=1.6)
    b.anel(s1 + V(0, 0, -0.08), 0.14, 0.022, 'spine_01', 'ouro')
    b.rocha(s1 + V(0, -0.15, -0.08), (0.035, 0.015, 0.04), 'spine_01', 'jade_vivo', sub=1, rugoso=0)
    for x, l, m in ((0.0, 0.66, 'jade_vivo'), (-0.12, 0.45, 'jade_vivo'), (0.12, 0.45, 'jade_vivo')):
        p = base + V(x, -0.15, 0.0)
        b.fita([p, p + V(x * 0.3, -0.03, -l)], [0.05, 0.04], 'pelvis', m)
        b.fita([p + V(x * 0.3, -0.035, -l), p + V(x * 0.33, -0.035, -l - 0.05)], [0.045, 0.045], 'pelvis', 'ouro')
    b.grava('bispo')


TODOS = [bruxa, carpideira, viuva, penitente, fundidor, alferes, semeador, escudeiro, gelado, centuriao, bispo]

if __name__ == '__main__':
    for f in TODOS:
        f()
