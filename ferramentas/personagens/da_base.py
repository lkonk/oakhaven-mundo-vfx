# Inimigos montados com as peças dos heróis. Correr da raiz:  python ferramentas/personagens/da_base.py
import os, sys, math
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
MODELOS = os.path.abspath(os.path.join(AQUI, '../../mundo_vfx/figuras/modelos'))
quais = sys.argv[1:]
sys.argv = ['x', '--', MODELOS]
import bpy
from mathutils import Vector
from compoe import Boneco, mat


def peca(b, modelo, materiais, onde=lambda g, c: True, troca=None):
    """Traz de um modelo só as faces destes materiais, nesta zona do corpo."""
    r = b.traz(f'{MODELOS}/{modelo}.glb')
    for o in r:
        import bmesh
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
    return r


def pano(b, m, z_topo, z_fim, r0, r1, ang0=0.0, ang1=math.tau, dobras=9, rasgo=0.10, y=0.0):
    """Tecido liso com dobras, preso à anca e às pernas."""
    n, k = max(6, int(40 * (ang1 - ang0) / math.tau)), 12
    fecha = ang1 - ang0 >= math.tau - 0.01
    cols = n if fecha else n + 1
    V, F = [], []
    for j in range(k + 1):
        t = j / k
        for i in range(cols):
            a = ang0 + (ang1 - ang0) * i / n
            r = r0 + (r1 - r0) * t + 0.022 * t * math.sin(a * dobras)
            z = z_topo - (z_topo - z_fim) * t + rasgo * t ** 3 * max(0, math.sin(a * 13)) ** 2
            V.append(Vector((math.cos(a) * r, math.sin(a) * r * 0.82 + y, z)))
    for j in range(k):
        for i in range(n):
            i2 = (i + 1) % cols
            F.append((j * cols + i, (j + 1) * cols + i, (j + 1) * cols + i2, j * cols + i2))
    o = b.malha(V, F)
    o.data.materials.append(mat(m))
    mod = o.modifiers.new('s', 'SOLIDIFY')
    mod.thickness = 0.006
    b.aplica(o)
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


def glacia():
    b = Boneco()
    peca(b, 'cinzeira', ('ranger', 'pele', 'olhos', 'cabelo'), lambda g, c: not g.startswith(('foot', 'ball')) or True)
    pano(b, 'pano', 1.04, 0.12, 0.145, 0.36, math.radians(-55), math.radians(235), rasgo=0.16)
    pano(b, 'gelo_carne', 1.02, 0.55, 0.15, 0.24, math.radians(-50), math.radians(230), dobras=7, rasgo=0.14)
    corpo = peca(b, 'cinzeira', ('ranger',))[0]
    for zona in (lambda g, c: g.startswith('lowerarm'), lambda g, c: g.startswith('calf') and c.z < 0.46, lambda g, c: g.startswith(('clavicle', 'upperarm')) and 0.10 < abs(c.x) < 0.30 and c.z > 1.40):
        b.casca(corpo, zona, 0.008, 0.008, 'gelo_vivo', 2, 0.25)
    b.pecas.remove(corpo)
    bpy.data.objects.remove(corpo)
    b.sai('am_glacia')


def guarda_areia():
    b = Boneco()
    peca(b, 'carnical', ('pele', 'olhos', 'campones', 'osso'), lambda g, c: not (c.y > 0.07 and abs(c.x) < 0.07 and c.z > 1.0))
    peca(b, 'cavaleiro', ('metal',), lambda g, c: g.startswith(('lowerarm', 'calf')), {'metal': 'latao'})
    corpo = peca(b, 'carnical', ('pele',))[0]
    b.casca(corpo, lambda g, c: g.startswith(('spine_03', 'clavicle', 'neck')) and 1.34 < c.z < 1.53 and abs(c.x) < 0.22, 0.016, 0.01, 'ouro', 4, 0.5)
    b.casca(corpo, lambda g, c: g.startswith(('spine_03', 'clavicle')) and 1.40 < c.z < 1.49 and abs(c.x) < 0.19, 0.030, 0.006, 'jade_vivo', 4, 0.5)
    b.casca(corpo, lambda g, c: g.startswith(('spine_01', 'pelvis')) and 0.97 < c.z < 1.08 and abs(c.x) < 0.2, 0.028, 0.012, 'ouro', 4, 0.5)
    h = b.osso('Head')
    b.casca(corpo, lambda g, c: g == 'Head' and (c.z > h.z + 0.135 or (c.y > h.y + 0.02 and c.z > h.z - 0.03)), 0.018, 0.012, 'jade_vivo', 6, 0.6)
    b.casca(corpo, lambda g, c: g == 'Head' and h.z + 0.125 < c.z < h.z + 0.155, 0.033, 0.008, 'ouro', 3, 0.6)
    b.pecas.remove(corpo)
    bpy.data.objects.remove(corpo)
    for d in (-1, 1):  # abas do toucado sobre o peito
        V, F = [], []
        for j, (y, z, larg) in enumerate(((0.0, h.z + 0.11, 0.035), (-0.02, h.z + 0.0, 0.05), (-0.10, h.z - 0.10, 0.042), (-0.155, h.z - 0.24, 0.03))):
            x = d * (0.10 - j * 0.006)
            V += [Vector((x - larg / 2, y, z)), Vector((x + larg / 2, y, z))]
        F = [(i, i + 1, i + 3, i + 2) for i in (0, 2, 4)]
        o = b.malha(V, F)
        mod = o.modifiers.new('s', 'SOLIDIFY')
        mod.thickness = 0.008
        b.aplica(o)
        b.rigido(o, 'Head', 'jade_vivo')
    pano(b, 'jade_vivo', 1.02, 0.48, 0.175, 0.20, math.radians(-118), math.radians(-62), rasgo=0.05)
    pano(b, 'faixa', 1.0, 0.56, 0.16, 0.24, math.radians(-45), math.radians(225), rasgo=0.14)
    b.sai('am_guarda_areia')


def senhor_sombrio():
    b = Boneco()
    peca(b, 'cavaleiro', ('ranger', 'metal', 'brasa', 'pele'), troca={'metal': 'ferro_negro'})
    peca(b, 'vigia', ('ranger',), lambda g, c: c.z > 1.42 and abs(c.x) < 0.24)
    pano(b, 'sangue', 1.05, 0.22, 0.20, 0.34, math.radians(-40), math.radians(220), rasgo=0.18, y=0.02)
    b.sai('am_senhor_sombrio')


for f in (glacia, guarda_areia, senhor_sombrio):
    if not quais or f.__name__ in quais:
        f()
