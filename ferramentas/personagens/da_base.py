# Inimigos montados com as peças dos heróis (corpos e roupas da Quaternius, já nos .glb) mais adereços.
# Correr da raiz:  python ferramentas/personagens/da_base.py [nomes...]
import os, sys, math, random
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
MODELOS = os.path.abspath(os.path.join(AQUI, '../../mundo_vfx/figuras/modelos'))
quais = sys.argv[1:]
sys.argv = ['x', '--', MODELOS]
import bpy, bmesh
from mathutils import Vector
from compoe import Boneco, mat

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
V = lambda x, y, z: Vector((x, y, z))


def peca(b, modelo, materiais, onde=lambda g, c: True, troca=None):
    """Traz de um modelo dos heróis só as faces destes materiais, nesta zona do corpo."""
    r = b.traz(f'{MODELOS}/{modelo}.glb')
    fica = []
    for o in r:
        d = [onde(b.dom(o, v), v.co) for v in o.data.vertices]
        nomes = [m.name.split('.')[0] for m in o.data.materials]
        bm = bmesh.new()
        bm.from_mesh(o.data)
        fora = [f for f in bm.faces if nomes[f.material_index] not in materiais or not all(d[v.index] for v in f.verts)]
        bmesh.ops.delete(bm, geom=fora, context='FACES')
        bm.to_mesh(o.data)
        bm.free()
        for i, n in enumerate(nomes):
            if troca and n in troca:
                o.data.materials[i] = mat(troca[n])
        if o.data.polygons:
            fica.append(o)
        else:
            b.pecas.remove(o)
            bpy.data.objects.remove(o)
    return fica


def junta(b, objs):
    """Um só objeto a partir de várias peças, para servir de molde às cascas."""
    copias = []
    for o in objs:
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.collection.objects.link(c)
        copias.append(c)
    bpy.ops.object.select_all(action='DESELECT')
    for c in copias:
        c.select_set(True)
    bpy.context.view_layer.objects.active = copias[0]
    if len(copias) > 1:
        bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


def cascas(b, molde_de, zonas):
    """zonas: (funcao, material, sobe, grosso). Placas tiradas da forma do corpo de um herói."""
    r = []
    for modelo, mats in molde_de:
        r += peca(b, modelo, mats)
    molde = junta(b, r)
    for o in r:
        if o is not molde:
            b.pecas.remove(o)
            bpy.data.objects.remove(o)
    b.pecas = [o for o in b.pecas if o not in r]
    for f, m, sobe, grosso in zonas:
        o = b.casca(molde, f, sobe, grosso, m, 3, 0.14)
        if not o.data.polygons:
            b.pecas.remove(o)
            bpy.data.objects.remove(o)
    bpy.data.objects.remove(molde)


# zonas do corpo
peito = lambda g, c: g.startswith(('spine_02', 'spine_03', 'clavicle')) and 1.22 < c.z < 1.50 and abs(c.x) < 0.2
gola = lambda g, c: g.startswith(('spine_03', 'clavicle', 'neck')) and 1.38 < c.z < 1.54 and abs(c.x) < 0.22
cinto = lambda g, c: g.startswith(('spine_01', 'pelvis')) and 0.96 < c.z < 1.08 and abs(c.x) < 0.22
ombros = lambda g, c: g.startswith(('clavicle', 'upperarm')) and 0.11 < abs(c.x) < 0.31 and c.z > 1.40
antebracos = lambda g, c: g.startswith('lowerarm')
canelas = lambda g, c: g.startswith('calf') and c.z < 0.47
coxas = lambda g, c: g.startswith('thigh') and 0.58 < c.z < 0.88


def pano(b, m, z_topo, z_fim, r0, r1, ang0=-55, ang1=235, dobras=9, rasgo=0.12, y=0.0):
    """Tecido com dobras preso à anca e às pernas. Ângulos em graus; -90 é a frente."""
    ang0, ang1 = math.radians(ang0), math.radians(ang1)
    n, k = max(6, int(40 * (ang1 - ang0) / math.tau)), 12
    fecha = ang1 - ang0 >= math.tau - 0.01
    cols = n if fecha else n + 1
    P, F = [], []
    for j in range(k + 1):
        t = j / k
        for i in range(cols):
            a = ang0 + (ang1 - ang0) * i / n
            r = r0 + (r1 - r0) * t + 0.022 * t * math.sin(a * dobras)
            z = z_topo - (z_topo - z_fim) * t + rasgo * t ** 3 * max(0, math.sin(a * 13)) ** 2
            P.append(V(math.cos(a) * r, math.sin(a) * r * 0.82 + y, z))
    for j in range(k):
        for i in range(n):
            i2 = (i + 1) % cols
            F.append((j * cols + i, (j + 1) * cols + i, (j + 1) * cols + i2, j * cols + i2))
    o = b.malha(P, F)
    o.data.materials.append(mat(m))
    esp(b, o, 0.006)
    G = {x: o.vertex_groups.new(name=x) for x in ('pelvis', 'thigh_l', 'thigh_r', 'calf_l', 'calf_r')}
    for v in o.data.vertices:
        t = min(1, max(0, (z_topo - v.co.z) / 0.95))
        e = 0.5 + 0.5 * max(-1, min(1, v.co.x / 0.1))
        co, ca = max(0, min(1, t * 1.5)) * 0.6, max(0, t - 0.55) * 0.7
        for x, w in (('pelvis', 1 - co - ca), ('thigh_l', co * e), ('thigh_r', co * (1 - e)), ('calf_l', ca * e), ('calf_r', ca * (1 - e))):
            if w > 0.001:
                G[x].add([v.index], w, 'REPLACE')
    b.pecas.append(o)
    return o


def esp(b, o, t):
    mod = o.modifiers.new('s', 'SOLIDIFY')
    mod.thickness = t
    b.aplica(o)


def tira(b, m, osso, pontos, t=0.008):
    """Fita plana ao longo de (centro, meia-largura em x)."""
    P = []
    for c, l in pontos:
        P += [c - X * l, c + X * l]
    o = b.malha(P, [(i, i + 1, i + 3, i + 2) for i in range(0, len(P) - 2, 2)])
    esp(b, o, t)
    return b.rigido(o, osso, m)


def torno(b, m, osso, base, perfil, n=14):
    """Sólido de revolução: perfil = [(raio, altura)]."""
    P, F = [], []
    for r, z in perfil:
        P += [base + V(math.cos(math.tau * k / n) * r, math.sin(math.tau * k / n) * r, z) for k in range(n)]
    for i in range(len(perfil) - 1):
        F += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    o = b.malha(P, F)
    esp(b, o, 0.006)
    b.uvcubo(o, 2.2)
    return b.rigido(o, osso, m)


def chifres(b, m, tipo='touro', t=1.0):
    h = b.osso('Head') + V(0, -0.01, 0)
    for d in (-1, 1):
        if tipo == 'touro':
            b.cone(h + V(d * 0.075, 0, 0.14), h + V(d * 0.22 * t, -0.02, 0.19), 0.032 * t, 'Head', m, 8, V(d * 0.03, -0.01, 0.15 * t))
        elif tipo == 'carneiro':
            p = h + V(d * 0.08, 0.0, 0.15)
            for passo in (V(d * 0.07, 0.05, 0.05), V(d * 0.05, 0.07, -0.06), V(d * 0.01, -0.03, -0.09)):
                b.cone(p, p + passo * 1.35 * t, 0.034 * t, 'Head', m, 8)
                p += passo * t
        elif tipo == 'veado':
            a, p = h + V(d * 0.06, 0, 0.16), h + V(d * 0.20 * t, 0.02, 0.36 * t)
            b.cone(a, p, 0.022, 'Head', m, 6, V(d * 0.02, 0, 0.05))
            for k, lado in ((0.4, -1), (0.7, 1)):
                q = a.lerp(p, k)
                b.cone(q, q + V(d * 0.03 + lado * 0.05, -0.02, 0.11 * t), 0.012, 'Head', m, 5)
        else:  # longos, para cima e para trás
            b.cone(h + V(d * 0.065, 0, 0.14), h + V(d * 0.15 * t, 0.12, 0.40 * t), 0.028, 'Head', m, 8, V(d * 0.04, 0.02, 0))


def coroa(b, m, n=9, alt=0.09, r=0.098, z=0.15, pedra=None, so_frente=False):
    c = b.osso('Head') + V(0, -0.012, z)
    torno(b, m, 'Head', c, [(r, -0.012), (r * 1.04, 0.022)], 20)
    for i in range(n):
        a = math.tau * i / n - math.pi / 2
        if so_frente and math.sin(a) > 0.2:
            continue
        h = alt * (1.6 if i == 0 else 1.0 if i % 2 == 0 else 0.65)
        base = c + V(math.cos(a) * r, math.sin(a) * r, 0.012)
        b.cone(base, base + V(math.cos(a) * 0.02, math.sin(a) * 0.02, h), 0.017, 'Head', m, 4)
    if pedra:
        b.cone(c + V(0, -r - 0.008, 0.0), c + V(0, -r - 0.03, 0.045), 0.02, 'Head', pedra, 4)


def chamas(b, m, n=9, alt=0.2, z=0.15, r=0.07):
    h = b.osso('Head') + V(0, -0.005, z)
    random.seed(n)
    for i in range(n):
        a = math.tau * i / n
        base = h + V(math.cos(a) * r, math.sin(a) * r, random.uniform(-0.02, 0.03))
        topo = base + V(math.cos(a) * 0.03, math.sin(a) * 0.04 + 0.03, alt * random.uniform(0.6, 1.3))
        b.cone(base, topo, 0.033, 'Head', m, 6, V(math.cos(a) * 0.04, 0.02, 0))


def cristais(b, m, onde='ombros', t=1.0, seed=3):
    random.seed(seed)
    if onde == 'ombros':
        for d, lado in ((1, 'l'), (-1, 'r')):
            s = b.osso(f'upperarm_{lado}')
            for i in range(5):
                base = s + V(d * (random.uniform(-0.05, 0.07)), random.uniform(-0.04, 0.05), 0.045)
                topo = base + V(d * random.uniform(0.02, 0.13), random.uniform(-0.03, 0.08), random.uniform(0.07, 0.19)) * t
                b.cone(base, topo, 0.034 * t, f'upperarm_{lado}', m, 5)
    elif onde == 'costas':
        for osso, dz in (('spine_01', 0.02), ('spine_02', 0.03), ('spine_03', 0.0), ('spine_03', 0.11)):
            for d in (-1, 1):
                base = b.osso(osso) + V(d * random.uniform(0.03, 0.11), 0.09, dz)
                topo = base + V(d * random.uniform(0.02, 0.12), random.uniform(0.11, 0.22), random.uniform(0.05, 0.16)) * t
                b.cone(base - Y * 0.03, topo, 0.045 * t, osso, m, 5)
    else:  # braços
        for lado in ('l', 'r'):
            a, z = b.osso(f'lowerarm_{lado}'), b.osso(f'hand_{lado}')
            for i in range(4):
                p = a.lerp(z, 0.15 + i * 0.2)
                b.cone(p, p + V(0, 0.07, 0.07) * t, 0.022 * t, f'lowerarm_{lado}', m, 5)


def asas(b, braco, pena, env=1.0, n=9):
    s = b.osso('spine_03') + V(0, 0.11, 0.02)
    for d in (-1, 1):
        ombro = s + V(d * 0.07, 0, 0)
        cot = s + V(d * 0.34 * env, 0.12, 0.30 * env)
        fim = s + V(d * 0.82 * env, 0.16, 0.20 * env)
        b.cone(ombro, cot + (cot - ombro) * 0.12, 0.032, 'spine_03', braco, 7)
        b.cone(cot, fim + (fim - cot) * 0.2, 0.024, 'spine_03', braco, 7)
        for i in range(n):
            k = i / (n - 1)
            p = ombro.lerp(cot, k * 2) if k < 0.5 else cot.lerp(fim, k * 2 - 1)
            comp = env * (0.34 + 0.40 * math.sin(k * math.pi * 0.85))
            dire = V(d * (0.05 + 0.75 * k * k), 0.06, -1 + 0.45 * k).normalized()
            lado = dire.cross(Y).normalized() * 0.048 * env
            q = p + V(0, 0.004 * (i % 2), 0)
            o = b.malha([q - lado * 0.5, q + lado * 0.5, q + dire * comp * 0.72 + lado, q + dire * comp, q + dire * comp * 0.6 - lado], [(0, 1, 2, 3, 4)])
            esp(b, o, 0.006)
            b.rigido(o, 'spine_03', pena)


def veu(b, m, comp=0.55, frente=False):
    h = b.osso('Head') + V(0, -0.005, 0.085)
    n, k = 16, 10
    P, F = [], []
    for j in range(k + 1):
        t = j / k
        for i in range(n + 1):
            a = math.radians(-35 + 250 * i / n)
            r = 0.122 + 0.02 * min(1, t * 3) + 0.10 * t * t + 0.012 * t * math.sin(a * 11)
            z = h.z + 0.095 * math.cos(min(1, t * 4) * math.pi / 2) - max(0, t - 0.1) * comp
            rr = r * (0.25 + 0.75 * math.sin(min(1, t * 4 + 0.12) * math.pi / 2))
            P.append(V(math.cos(a) * rr, h.y + math.sin(a) * rr * 1.05 + 0.05 * t, z))
    for j in range(k):
        F += [(j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1) for i in range(n)]
    o = b.malha(P, F)
    o.data.materials.append(mat(m))
    esp(b, o, 0.005)
    G = {x: o.vertex_groups.new(name=x) for x in ('Head', 'spine_03')}
    for v in o.data.vertices:
        w = min(1, max(0, (h.z - 0.05 - v.co.z) / 0.25))
        G['Head'].add([v.index], 1 - w, 'REPLACE')
        G['spine_03'].add([v.index], w, 'REPLACE')
    b.pecas.append(o)


def toucado(b, m, ouro):
    """Lenço real caído sobre o peito."""
    h = b.osso('Head')
    for d in (-1, 1):
        tira(b, m, 'Head', [(V(d * (0.10 - j * 0.006), y, z), l / 2) for j, (y, z, l) in enumerate(((0.0, h.z + 0.11, 0.035), (-0.02, h.z, 0.055), (-0.10, h.z - 0.10, 0.046), (-0.16, h.z - 0.25, 0.032)))])
    veu(b, m, 0.28)
    torno(b, ouro, 'Head', h + V(0, -0.012, 0.14), [(0.108, -0.012), (0.11, 0.018)], 20)
    b.cone(h + V(0, -0.12, 0.15), h + V(0, -0.15, 0.24), 0.018, 'Head', ouro, 6, V(0, -0.02, 0))


def halo(b, m, r=0.24, raios=0):
    c = b.osso('Head') + V(0, 0.11, 0.09)
    n = 28
    P, F = [], []
    for i in range(n):
        a = math.tau * i / n
        for rr in (r, r - 0.028):
            P.append(c + V(math.cos(a) * rr, 0, math.sin(a) * rr))
    F = [(i * 2, i * 2 + 1, (i * 2 + 3) % (n * 2), (i * 2 + 2) % (n * 2)) for i in range(n)]
    o = b.malha(P, F)
    esp(b, o, 0.014)
    b.rigido(o, 'Head', m)
    for i in range(raios):
        a = math.tau * i / raios + math.pi / 2
        q = V(math.cos(a), 0, math.sin(a))
        b.cone(c + q * (r - 0.01), c + q * (r + 0.11), 0.016, 'Head', m, 4)


def mitra(b, m, ouro):
    c = b.osso('Head') + V(0, -0.012, 0.15)
    o = torno(b, m, 'Head', c, [(0.105, -0.02), (0.112, 0.08), (0.085, 0.19), (0.045, 0.26), (0.004, 0.30)], 16)
    for v in o.data.vertices:
        v.co.y = c.y + (v.co.y - c.y) * max(0.25, 1 - max(0, v.co.z - c.z - 0.08) * 3.4)
    torno(b, ouro, 'Head', c, [(0.11, -0.022), (0.113, 0.012)], 20)
    tira(b, ouro, 'Head', [(c + V(0, -0.118, 0.0), 0.014), (c + V(0, -0.11, 0.09), 0.014), (c + V(0, -0.055, 0.20), 0.01)])


def sino(b, m, pos, t=1.0, osso='pelvis'):
    torno(b, m, osso, pos, [(0.012 * t, 0.0), (0.045 * t, -0.012 * t), (0.055 * t, -0.075 * t), (0.082 * t, -0.125 * t)])


def estandarte(b, haste, tecido):
    s = b.osso('spine_03') + V(0.09, 0.13, -0.15)
    b.cone(s, s + V(0.02, 0.06, 0.92), 0.018, 'spine_03', haste, 8)
    P = [s + V(0.02, 0.055, 0.86), s + V(-0.30, 0.06, 0.84), s + V(-0.28, 0.07, 0.42), s + V(-0.20, 0.07, 0.50), s + V(-0.12, 0.07, 0.36), s + V(0.015, 0.05, 0.45)]
    o = b.malha(P, [(0, 1, 2, 3, 4, 5)])
    esp(b, o, 0.008)
    b.rigido(o, 'spine_03', tecido)


def escudo(b, chapa, aro):
    a, z = b.osso('lowerarm_l'), b.osso('hand_l')
    c = a.lerp(z, 0.55) + V(0, -0.075, 0)
    for m, r, y in ((aro, 0.23, 0.0), (chapa, 0.19, -0.018), (aro, 0.06, -0.04)):
        P = [c + V(0, y - 0.02, 0)] + [c + V(math.cos(math.tau * i / 16) * r * 0.82, y, math.sin(math.tau * i / 16) * r) for i in range(16)]
        o = b.malha(P, [(0, 1 + (i + 1) % 16, 1 + i) for i in range(16)])
        esp(b, o, 0.018)
        b.rigido(o, 'lowerarm_l', m)


def lacos(b, m, z_lista, rx=0.165, ry=0.125, osso='spine_02'):
    """Voltas de corda ou corrente à volta do tronco."""
    for j, (z, inc) in enumerate(z_lista):
        for i in range(30):
            a, a2 = math.tau * i / 30, math.tau * (i + 1.25) / 30
            p = V(math.cos(a) * rx, math.sin(a) * ry, z + inc * math.cos(a))
            q = V(math.cos(a2) * rx, math.sin(a2) * ry, z + inc * math.cos(a2))
            b.cone(p, q, 0.014, osso if z > 1.1 else 'pelvis', m, 5)


# ---------- bases ----------
def homem(b, capuz=True, barba=True, sem=()):
    mats = [m for m in ('ranger', 'pele', 'olhos', 'cabelo') if m not in sem and (barba or capuz or m != 'cabelo')]
    peca(b, 'vigia', mats, troca=None)


def mulher(b, sem=()):
    peca(b, 'cinzeira', [m for m in ('ranger', 'pele', 'olhos', 'cabelo') if m not in sem])


def soldado(b):
    peca(b, 'guarda', ('ranger', 'pele', 'metal', 'olhos', 'cabelo'))


def aldeao(b, quem='ferreiro', sem=()):
    peca(b, quem, [m for m in ('campones', 'pele', 'olhos', 'cabelo') if m not in sem])


def magro(b, calcas=True, costas=True):
    peca(b, 'carnical', ['pele', 'olhos'] + (['campones'] if calcas else []) + (['osso'] if costas else []),
         lambda g, c: costas or not (c.y > 0.07 and abs(c.x) < 0.07 and c.z > 1.0))
    if not calcas:  # tapa-rabo onde o corpo não tem anca
        pano(b, 'tecido2', 1.02, 0.60, 0.15, 0.19, -180, 180, rasgo=0.08)


def bruto(b, mats=('pele', 'campones', 'ranger', 'ferro', 'brasa', 'osso'), troca=None):
    peca(b, 'bruto', mats, troca=troca)


def couracado(b, metal='ferro_negro', elmo=True, troca=None):
    t = {'metal': metal}
    t.update(troca or {})
    peca(b, 'cavaleiro', ('ranger', 'metal', 'brasa', 'pele'), lambda g, c: elmo or not (g == 'Head' and c.z > 1.45), t)
    if not elmo:
        peca(b, 'vigia', ('pele', 'olhos', 'cabelo'), lambda g, c: g in ('Head', 'neck_01'))


def vulto_base(b, sem=()):
    peca(b, 'espectro', [m for m in ('ranger', 'pele', 'vazio', 'olhos', 'osso', 'trapo') if m not in sem])


TRONCO_M = [('vigia', ('ranger',))]
TRONCO_F = [('cinzeira', ('ranger',))]
TRONCO_N = [('carnical', ('pele',))]
TRONCO_B = [('bruto', ('pele',))]

# ---------- figuras ----------
F = {}


def fig(nome, **ficha):
    def liga(f):
        F[nome] = (f, ficha)
        return f
    return liga


C = lambda r, g, bb: ('Color', r, g, bb)


@fig('glacia', ranger='gelo', pele='f_gelo', cabelo=C(0.85, 0.9, 1.0), olhos=C(0.6, 0.95, 1.0), tecido=C(0.02, 0.03, 0.07), tecido2=C(0.10, 0.32, 0.55), escala=1.02)
def _(b):
    mulher(b)
    pano(b, 'tecido', 1.04, 0.12, 0.145, 0.36, rasgo=0.16)
    pano(b, 'tecido2', 1.02, 0.55, 0.15, 0.24, -50, 230, dobras=7, rasgo=0.14)
    cascas(b, TRONCO_F, [(antebracos, 'gelo_vivo', 0.008, 0.008), (canelas, 'gelo_vivo', 0.008, 0.008), (ombros, 'gelo_vivo', 0.008, 0.008)])


@fig('guarda_areia', campones='a', pele='m_areia', olhos=C(0.3, 1.0, 0.85), tecido=C(0.02, 0.30, 0.32), tecido2=C(0.45, 0.34, 0.20), arma='khopesh', escala=1.08)
def _(b):
    magro(b, True, False)
    peca(b, 'cavaleiro', ('metal',), lambda g, c: g.startswith(('lowerarm', 'calf')), {'metal': 'latao'})
    cascas(b, TRONCO_N, [(gola, 'ouro', 0.016, 0.01), (cinto, 'ouro', 0.028, 0.012)])
    toucado(b, 'tecido', 'ouro')
    pano(b, 'tecido', 1.02, 0.48, 0.175, 0.20, -118, -62, rasgo=0.05)
    pano(b, 'tecido2', 1.0, 0.56, 0.16, 0.24, -45, 225, rasgo=0.14)


@fig('rei', ranger='sombra', pele='morta', brasa=C(1.0, 0.12, 0.05), tecido=C(0.20, 0.015, 0.02), arma='olho_ametista', capa=C(0.12, 0.01, 0.02), escala=1.75)
def _(b):
    couracado(b)
    peca(b, 'vigia', ('ranger',), lambda g, c: c.z > 1.42 and abs(c.x) < 0.24)
    pano(b, 'tecido', 1.05, 0.22, 0.20, 0.34, -40, 220, rasgo=0.18, y=0.02)
    coroa(b, 'ouro', 7, 0.13, 0.142, 0.19, 'luz_vermelha')


@fig('centuriao', ranger='rubro', pele='morta', brasa=C(1.0, 0.75, 0.2), tecido=C(0.35, 0.03, 0.02), arma='dragao_mare', capa=C(0.45, 0.05, 0.04), escala=1.45)
def _(b):
    couracado(b, 'ouro')
    h = b.osso('Head')
    for i in range(13):  # crista
        a = math.radians(-55 + i * 13)
        base = h + V(0, math.sin(a) * 0.115, 0.09 + math.cos(a) * 0.125)
        b.cone(base - Z * 0.02, base + V(0, math.sin(a) * 0.09, math.cos(a) * 0.11), 0.03, 'Head', 'sangue', 5)
    pano(b, 'tecido', 1.02, 0.55, 0.19, 0.27, -180, 180, dobras=22, rasgo=0.02)


@fig('senhor_geada', ranger='gelo', pele='m_gelo', brasa=C(0.4, 0.85, 1.0), tecido=C(0.03, 0.09, 0.18), arma='foice_gelo', capa=C(0.45, 0.62, 0.78), escala=1.45)
def _(b):
    couracado(b, 'prata')
    coroa(b, 'gelo_vivo', 9, 0.17, 0.140, 0.19)
    cristais(b, 'gelo_vivo', 'ombros', 1.25)
    pano(b, 'tecido', 1.05, 0.14, 0.20, 0.36, -40, 220, rasgo=0.2, y=0.02)


@fig('sentinela_gelo', ranger='gelo', pele='m_gelo', brasa=C(0.3, 0.9, 1.0), arma='lamina_gelo', capa=C(0.08, 0.20, 0.35), escala=1.45)
def _(b):
    couracado(b, 'ferro_negro')
    chifres(b, 'gelo_vivo', 'longo')
    cascas(b, TRONCO_M, [(peito, 'prata', 0.045, 0.01)])
    cristais(b, 'gelo_vivo', 'bracos', 1.2)
    escudo(b, 'gelo_vivo', 'prata')


@fig('alcaide_', ranger='morto', pele='morta')
def _(b):
    couracado(b)


@fig('escudeiro', ranger='vigia', pele='morta', olhos=C(0.6, 1.0, 0.92), arma='delicado', capa=C(0.30, 0.09, 0.07), escala=1.08)
def _(b):
    soldado(b)
    cascas(b, TRONCO_M, [(antebracos, 'ferrugem', 0.014, 0.008), (canelas, 'ferrugem', 0.014, 0.008)])
    escudo(b, 'ferrugem', 'ferro')


@fig('lanceiro', ranger='sombra', pele='morta', olhos=C(0.35, 0.95, 0.85), arma='brasa_negra', escala=1.02)
def _(b):
    homem(b, barba=False)
    cascas(b, TRONCO_M, [(peito, 'ferrugem', 0.024, 0.008), (antebracos, 'ferrugem', 0.012, 0.007), (canelas, 'ferrugem', 0.012, 0.007)])
    lacos(b, 'alga', [(1.18, 0.07)])


@fig('alferes', ranger='rubro', pele='morta', olhos=C(1.0, 0.45, 0.3), tecido=C(0.45, 0.04, 0.03), arma='labareda', escala=1.1)
def _(b):
    soldado(b)
    estandarte(b, 'madeira', 'tecido')
    cascas(b, TRONCO_M, [(antebracos, 'ferro', 0.014, 0.008), (canelas, 'ferro', 0.014, 0.008)])
    pano(b, 'tecido', 1.02, 0.55, 0.18, 0.25, -45, 225)


# ---- nus e afogados ----
@fig('afogado', campones='lodo', pele='morta', olhos=C(0.35, 0.95, 0.85), tecido2=C(0.05, 0.09, 0.07))
def _(b):
    magro(b, True, False)
    peca(b, 'ferreiro', ('campones',), lambda g, c: c.z > 1.02 and c.x > -0.06 and not g.startswith('lowerarm'))
    lacos(b, 'alga', [(1.22, 0.10)])
    pano(b, 'tecido2', 1.0, 0.62, 0.155, 0.22, 20, 150, rasgo=0.2)


@fig('rastejo', campones='lodo', pele='bruto', olhos=C(1.0, 0.75, 0.2), tecido2=C(0.10, 0.07, 0.05), escala=0.82)
def _(b):
    magro(b, False, True)
    chifres(b, 'osso', 'longo', 0.6)
    cristais(b, 'osso', 'costas', 0.8)
    cristais(b, 'osso', 'bracos', 0.9)


@fig('vazio_roxo', campones='a', pele='m_vazio', veias=C(0.55, 0.15, 1.0), olhos=C(0.8, 0.5, 1.0), tecido2=C(0.03, 0.01, 0.07), escala=1.2)
def _(b):
    magro(b, False, False)
    chifres(b, 'breu', 'longo', 1.1)
    cristais(b, 'luz_roxa', 'ombros', 0.9)
    pano(b, 'tecido2', 1.0, 0.18, 0.16, 0.30, 25, 155, rasgo=0.3)
    halo(b, 'luz_roxa', 0.26)


@fig('mare_viva', campones='a', pele='m_agua', veias=C(0.25, 0.9, 1.0), olhos=C(0.75, 1.0, 1.0), tecido=C(0.02, 0.22, 0.30), tecido2=C(0.04, 0.34, 0.42), escala=1.55)
def _(b):
    magro(b, False, False)
    pano(b, 'tecido', 1.04, 0.03, 0.15, 0.44, -180, 180, dobras=13, rasgo=0.28)
    cristais(b, 'agua', 'ombros', 1.0)
    chamas(b, 'agua', 11, 0.19)


@fig('guizo', campones='a', pele='f_palida', olhos=C(0.6, 0.9, 1.0), tecido2=C(0.10, 0.14, 0.20), escala=1.3)
def _(b):
    magro(b, True, True)
    chifres(b, 'osso', 'veado', 0.9)
    lacos(b, 'corda', [(1.0, 0.02)], 0.17, 0.13)
    for i in range(5):
        a = math.radians(-150 + i * 30)
        sino(b, 'latao', V(math.cos(a) * 0.19, math.sin(a) * 0.15, 0.95), 0.7)


@fig('palido', campones='a', pele='f_palida', olhos=C(0.5, 0.8, 1.0), tecido=C(0.45, 0.48, 0.55), tecido2=C(0.30, 0.32, 0.40), arma='machado_gelo', escala=1.2)
def _(b):
    magro(b, False, False)
    pano(b, 'tecido', 1.03, 0.42, 0.16, 0.25, -180, 180, rasgo=0.18)
    veu(b, 'tecido2', 0.5)
    cristais(b, 'gelo_vivo', 'bracos', 0.9)


@fig('gelado', campones='gelo', pele='m_gelo', veias=C(0.45, 0.85, 1.0), olhos=C(0.65, 0.95, 1.0), arma='espinha_gelada', escala=1.16)
def _(b):
    magro(b, True, True)
    cristais(b, 'gelo_vivo', 'costas', 1.0)
    cristais(b, 'gelo_vivo', 'ombros', 0.8)


@fig('rimado', campones='gelo', pele='m_gelo', cabelo=C(0.8, 0.9, 1.0), olhos=C(0.7, 1.0, 1.0), capa=C(0.30, 0.48, 0.66))
def _(b):
    aldeao(b)
    cristais(b, 'gelo_vivo', 'ombros', 0.85, 9)
    cristais(b, 'gelo_vivo', 'bracos', 1.0)
    cascas(b, [('ferreiro', ('campones',))], [(peito, 'gelo_carne', 0.014, 0.008), (canelas, 'gelo_vivo', 0.012, 0.008)])


@fig('vela', campones='a', pele='m_cera', olhos=C(1.0, 0.7, 0.2), tecido=C(0.55, 0.40, 0.20), tecido2=C(0.25, 0.14, 0.07), arma='foice_cera', escala=1.25)
def _(b):
    magro(b, False, True)
    pano(b, 'tecido', 1.04, 0.10, 0.15, 0.33, -180, 180, dobras=15, rasgo=0.25)
    chamas(b, 'brasa_viva', 5, 0.14, 0.19, 0.04)
    for d, lado in ((1, 'l'), (-1, 'r')):
        s = b.osso(f'upperarm_{lado}') + V(0, 0.01, 0.06)
        for i, (dx, alt) in enumerate(((0.0, 0.13), (0.06, 0.08))):
            p = s + V(d * dx, 0.02 * i, -0.02)
            b.cone(p, p + Z * alt * 2.2, 0.028, f'upperarm_{lado}', 'cera', 8)
            b.cone(p + Z * alt, p + Z * (alt + 0.09), 0.02, f'upperarm_{lado}', 'brasa_viva', 6)


@fig('farao_fogo', campones='fogo', pele='m_lava', veias=C(1.0, 0.35, 0.03), olhos=C(1.0, 0.7, 0.1), tecido=C(0.30, 0.04, 0.02), tecido2=C(0.45, 0.25, 0.05), escala=1.3)
def _(b):
    magro(b, False, False)
    cascas(b, TRONCO_N, [(gola, 'ouro', 0.018, 0.01), (cinto, 'ouro', 0.03, 0.012)])
    peca(b, 'cavaleiro', ('metal',), lambda g, c: g.startswith(('lowerarm', 'calf')), {'metal': 'ouro'})
    toucado(b, 'tecido', 'ouro')
    pano(b, 'tecido2', 1.02, 0.30, 0.18, 0.24, -120, -60, rasgo=0.04)
    pano(b, 'tecido', 1.02, 0.45, 0.17, 0.28, -45, 225, rasgo=0.2)


# ---- aldeões ----
@fig('sineiro', campones='lodo', pele='morta', cabelo=C(0.16, 0.17, 0.15), olhos=C(0.95, 0.85, 0.4), tecido=C(0.05, 0.06, 0.05), arma='ametista', escala=1.12)
def _(b):
    aldeao(b)
    peca(b, 'vigia', ('ranger',), lambda g, c: c.z > 1.52)
    pano(b, 'tecido', 1.06, 0.32, 0.19, 0.29, -60, 240)
    sino(b, 'latao', V(0, -0.20, 0.99), 1.35)
    lacos(b, 'corda', [(1.04, 0.0)], 0.18, 0.14)


@fig('semeador', campones='musgo', pele='bruto', cabelo=C(0.20, 0.26, 0.08), olhos=C(0.75, 1.0, 0.3), tecido=C(0.09, 0.13, 0.03), capa=C(0.14, 0.18, 0.05), arma='portal', escala=1.08)
def _(b):
    aldeao(b, 'anciao')
    peca(b, 'vigia', ('ranger',), lambda g, c: c.z > 1.52)
    chifres(b, 'madeira', 'veado', 1.15)
    cristais(b, 'madeira', 'ombros', 0.9, 11)
    pano(b, 'tecido', 1.04, 0.35, 0.18, 0.28)


@fig('fundidor', campones='fogo', pele='m_lava', veias=C(1.0, 0.45, 0.06), olhos=C(1.0, 0.8, 0.2), brasa=C(1.0, 0.45, 0.08), arma='forja_runas', escala=1.6)
def _(b):
    bruto(b, ('pele', 'campones', 'ferro', 'brasa', 'osso'))
    cascas(b, TRONCO_B, [(antebracos, 'ferro_negro', 0.03, 0.01), (cinto, 'couro', 0.045, 0.014)])
    pano(b, 'couro', 1.0, 0.42, 0.235, 0.27, -135, -45, rasgo=0.03)


@fig('casco', campones='lodo', pele='bruto', brasa=C(0.3, 0.9, 0.8), arma='pedreira', escala=1.36)
def _(b):
    bruto(b)
    cristais(b, 'pedra', 'costas', 1.35)
    cristais(b, 'pedra', 'ombros', 1.3)
    cascas(b, TRONCO_B, [(antebracos, 'pedra', 0.04, 0.02)])


@fig('colosso_gelo', campones='gelo', pele='m_gelo', veias=C(0.45, 0.85, 1.0), brasa=C(0.3, 0.85, 1.0), escala=1.65)
def _(b):
    bruto(b, ('pele', 'campones', 'ferro', 'brasa', 'osso'), {'ferro': 'prata'})
    cristais(b, 'gelo_vivo', 'ombros', 1.9)
    cristais(b, 'gelo_vivo', 'costas', 1.6)
    cristais(b, 'gelo_vivo', 'bracos', 1.8)
    chifres(b, 'gelo_vivo', 'touro', 1.2)


@fig('abissal', campones='gelo', ranger='abismo', pele='m_agua', veias=C(0.1, 0.6, 1.0), brasa=C(0.2, 0.7, 1.0), escala=1.35)
def _(b):
    bruto(b, ('pele', 'campones', 'ranger', 'ferro', 'brasa'), {'ferro': 'ferro_negro'})
    chifres(b, 'ardosia', 'carneiro', 1.35)
    cristais(b, 'ardosia', 'costas', 1.2)
    asas(b, 'ardosia', 'asa', 0.8, 7)


@fig('muralha_areia', campones='ouro', pele='m_areia', brasa=C(1.0, 0.75, 0.2), tecido=C(0.45, 0.30, 0.12), tecido2=C(0.02, 0.30, 0.32), arma='alfanje_areia', escala=1.55)
def _(b):
    bruto(b, ('pele', 'campones', 'ferro', 'brasa'), {'ferro': 'latao'})
    cascas(b, TRONCO_B, [(antebracos, 'latao', 0.035, 0.012), (cinto, 'ouro', 0.045, 0.016), (gola, 'ouro', 0.03, 0.014)])
    pano(b, 'tecido', 1.02, 0.45, 0.25, 0.31, -40, 220, rasgo=0.14)
    pano(b, 'tecido2', 1.0, 0.38, 0.245, 0.27, -120, -60, rasgo=0.04)


# ---- mulheres ----
@fig('bruxa', ranger='sombra', pele='f_palida', cabelo=C(0.55, 0.20, 0.06), olhos=C(0.7, 1.0, 0.3), tecido=C(0.14, 0.015, 0.03), arma='lua_carmim')
def _(b):
    mulher(b)
    pano(b, 'tecido', 1.04, 0.10, 0.145, 0.38, rasgo=0.2)
    h = b.osso('Head') + V(0, -0.012, 0.16)
    torno(b, 'tecido', 'Head', h, [(0.25, -0.02), (0.11, 0.012), (0.085, 0.10), (0.045, 0.21), (0.004, 0.27)], 20)
    b.cone(h + V(0, 0, 0.23), h + V(0.05, 0.16, 0.27), 0.028, 'Head', 'tecido', 8, V(0, 0, 0.04))
    torno(b, 'latao', 'Head', h, [(0.114, 0.012), (0.108, 0.04)], 20)


@fig('cornuda', ranger='sombra', pele='f_lava', veias=C(1.0, 0.25, 0.04), cabelo=C(0.05, 0.02, 0.02), olhos=C(1.0, 0.75, 0.2), tecido=C(0.16, 0.01, 0.01))
def _(b):
    mulher(b)
    chifres(b, 'breu', 'carneiro', 1.05)
    pano(b, 'tecido', 1.04, 0.14, 0.145, 0.34, -30, 210, rasgo=0.26)
    cristais(b, 'breu', 'ombros', 0.7)


@fig('forjadeira', ranger='rubro', pele='f_lava', veias=C(1.0, 0.45, 0.05), cabelo=C(1.0, 0.28, 0.03), olhos=C(1.0, 0.85, 0.3), tecido=C(0.50, 0.12, 0.02), arma='martelo_rubi')
def _(b):
    mulher(b)
    chamas(b, 'brasa_viva', 9, 0.2)
    pano(b, 'tecido', 1.04, 0.38, 0.145, 0.29, -50, 230, rasgo=0.3)
    cascas(b, TRONCO_F, [(antebracos, 'latao', 0.012, 0.008), (ombros, 'latao', 0.014, 0.008), (canelas, 'ferro_negro', 0.012, 0.008)])


@fig('dama_lago', ranger='lago', pele='f_palida', cabelo=C(0.70, 0.52, 0.22), olhos=C(0.4, 1.0, 0.95), tecido=C(0.03, 0.24, 0.30), tecido2=C(0.55, 0.66, 0.72), arma='espada_lago')
def _(b):
    mulher(b)
    pano(b, 'tecido', 1.05, 0.04, 0.145, 0.40, -180, 180, dobras=13, rasgo=0.06)
    pano(b, 'tecido2', 1.06, 0.50, 0.156, 0.29, -55, 235, rasgo=0.1)
    veu(b, 'tecido2', 0.55)
    coroa(b, 'prata', 9, 0.07, 0.108, 0.16, 'gelo_vivo', True)


@fig('aurea', ranger='ouro', pele='f_ouro', cabelo=C(1.0, 0.72, 0.22), olhos=C(1.0, 0.95, 0.6), tecido=C(0.75, 0.55, 0.16), tecido2=C(0.80, 0.75, 0.55))
def _(b):
    mulher(b)
    pano(b, 'tecido', 1.05, 0.06, 0.145, 0.38, -55, 235, rasgo=0.04)
    pano(b, 'tecido2', 1.04, 0.45, 0.155, 0.23, -118, -62, rasgo=0.02)
    halo(b, 'ouro_vivo', 0.25, 12)
    cascas(b, TRONCO_F, [(ombros, 'ouro', 0.016, 0.008), (antebracos, 'ouro', 0.012, 0.008)])


@fig('rainha_areia', ranger='areia', pele='f_areia', cabelo=C(0.03, 0.02, 0.02), olhos=C(0.25, 1.0, 0.85), tecido=C(0.02, 0.30, 0.32), tecido2=C(0.70, 0.55, 0.28), arma='cetro_sol')
def _(b):
    mulher(b)
    toucado(b, 'tecido', 'ouro')
    pano(b, 'tecido2', 1.05, 0.08, 0.145, 0.34, -55, 235, rasgo=0.04)
    pano(b, 'tecido', 1.04, 0.30, 0.165, 0.24, -112, -68, rasgo=0.02)
    cascas(b, TRONCO_F, [(gola, 'ouro', 0.016, 0.008), (cinto, 'ouro', 0.016, 0.01), (antebracos, 'ouro', 0.012, 0.008)])


@fig('carpideira', ranger='roxo', pele='f_palida', cabelo=C(0.10, 0.08, 0.14), olhos=C(0.78, 0.6, 1.0), tecido=C(0.035, 0.015, 0.06), tecido2=C(0.09, 0.05, 0.14), arma='cristal_frio', escala=1.06)
def _(b):
    mulher(b)
    pano(b, 'tecido', 1.04, 0.05, 0.145, 0.36, -180, 180, rasgo=0.24)
    veu(b, 'tecido2', 0.7)


@fig('viuva', ranger='branco', pele='f_gelo', cabelo=C(0.85, 0.92, 0.96), olhos=C(0.55, 0.9, 1.0), tecido=C(0.55, 0.62, 0.72), tecido2=C(0.75, 0.82, 0.9), capa=C(0.55, 0.68, 0.76), escala=1.6)
def _(b):
    mulher(b)
    pano(b, 'tecido', 1.05, 0.04, 0.145, 0.46, -180, 180, dobras=15, rasgo=0.14)
    veu(b, 'tecido2', 0.85)
    coroa(b, 'gelo_vivo', 11, 0.14, 0.125, 0.20)


@fig('mae', ranger='morto', pele='morta', cabelo=C(0.75, 0.74, 0.70), olhos=C(1.0, 0.2, 0.12), tecido=C(0.05, 0.08, 0.04), arma='espinhos', escala=1.6)
def _(b):
    mulher(b)
    chifres(b, 'madeira', 'veado', 1.35)
    pano(b, 'tecido', 1.06, 0.03, 0.16, 0.50, -180, 180, rasgo=0.3)
    cristais(b, 'madeira', 'costas', 1.2)
    lacos(b, 'alga', [(1.30, 0.08), (1.12, -0.06)], 0.17, 0.14)


@fig('cantora', ranger='lago', pele='f_palida', cabelo=C(0.05, 0.30, 0.30), olhos=C(0.55, 1.0, 0.95), tecido=C(0.015, 0.09, 0.11), tecido2=C(0.05, 0.28, 0.30), arma='foice_lua', escala=1.45)
def _(b):
    mulher(b)
    pano(b, 'tecido', 1.05, 0.05, 0.145, 0.42, -180, 180, dobras=13, rasgo=0.22)
    pano(b, 'tecido2', 1.04, 0.55, 0.156, 0.25, 10, 170, rasgo=0.26)
    coroa(b, 'marfim', 9, 0.13, 0.11, 0.16, 'luz_ciano')
    halo(b, 'luz_ciano', 0.30)


# ---- vultos ----
@fig('vulto', ranger='morto', pele='morta', olhos=C(0.55, 0.85, 1.0), fantasma=True, escala=1.06)
def _(b):
    vulto_base(b)
    chifres(b, 'osso', 'longo', 0.7)


@fig('abade', ranger='morto', pele='morta', olhos=C(1.0, 0.72, 0.35), fantasma=True, arma='ceifeira', capa=C(0.05, 0.13, 0.14), escala=1.4)
def _(b):
    vulto_base(b)
    halo(b, 'ouro_vivo', 0.27, 8)
    lacos(b, 'corda', [(1.05, 0.0)], 0.16, 0.13)


@fig('bispo', ranger='morto', pele='morta', olhos=C(0.85, 0.6, 1.0), tecido=C(0.20, 0.07, 0.30), fantasma=True, arma='solar', capa=C(0.24, 0.10, 0.32), escala=1.6)
def _(b):
    vulto_base(b)
    mitra(b, 'tecido', 'ouro')
    for d in (-1, 1):  # estola
        tira(b, 'ouro', 'spine_02', [(V(d * 0.07, -0.14, 1.42), 0.028), (V(d * 0.075, -0.19, 1.15), 0.03), (V(d * 0.08, -0.22, 0.75), 0.034)])


@fig('ceifador_alado', ranger='morto', pele='morta', olhos=C(0.5, 1.0, 0.7), tecido=C(0.02, 0.02, 0.03), arma='foice_lua', escala=1.3)
def _(b):
    vulto_base(b)
    asas(b, 'osso', 'asa', 1.15, 11)
    chifres(b, 'osso', 'carneiro', 0.9)


@fig('enforcado', campones='lodo', pele='morta', olhos=C(1.0, 0.8, 0.35), tecido2=C(0.12, 0.09, 0.06), arma='correntes_lua', escala=1.06)
def _(b):
    magro(b, True, True)
    veu(b, 'tecido2', 0.22)
    lacos(b, 'corda', [(1.50, 0.0)], 0.085, 0.085)
    b.cone(V(0.02, -0.09, 1.50), V(0.07, -0.19, 1.02), 0.02, 'spine_02', 'corda', 6)
    lacos(b, 'ferrugem', [(1.24, 0.09), (1.18, -0.09)], 0.165, 0.13)


del F['alcaide_']

if __name__ == '__main__':
    for nome in quais or F:
        f, _ficha = F[nome]
        b = Boneco()
        f(b)
        b.sai(nome)
    # fichas para mundo_vfx/figuras/elenco.gd
    caminho = os.path.join(AQUI, '../../mundo_vfx/figuras/elenco.gd')
    linhas = open(caminho).read().split('\n')

    def gd(v):
        if isinstance(v, tuple):
            return 'Color(%s)' % ', '.join('%g' % x if x != int(x) else '%.1f' % x for x in v[1:])
        if isinstance(v, bool):
            return 'true' if v else 'false'
        return '"%s"' % v if isinstance(v, str) else '%g' % v

    linhas = [l for l in linhas if not l.startswith('\t"am_')]
    for nome, (_f, ficha) in F.items():
        nova = '\t"%s": {%s},' % (nome, ', '.join('"%s": %s' % (k, gd(v)) for k, v in [('modelo', nome)] + list(ficha.items())))
        i = next(i for i, l in enumerate(linhas) if l.startswith('\t"%s":' % nome))
        linhas[i] = nova
    open(caminho, 'w').write('\n'.join(linhas))
