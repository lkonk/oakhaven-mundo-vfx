# Inimigos próprios da Calçada, montados por cima dos modelos que já existem: o esqueleto e as animações são os mesmos.
# Correr da raiz do repositório:  python ferramentas/personagens/inimigos.py   (precisa do pacote bpy)
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, noise

M = 'mundo_vfx/figuras/modelos/'
TAU = math.tau
V = lambda x, y, z: Vector((x, y, z))  # z para cima, frente para -y, esquerda do boneco em +x


def mat(n):
    return bpy.data.materials.get(n) or bpy.data.materials.new(n)


class Boneco:
    def __init__(s, base, sem=()):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=M + base + '.glb', bone_heuristic='BLENDER')
        s.arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
        s.corpo = bpy.data.objects['Corpo']
        for o in list(bpy.data.objects):
            if o.type == 'MESH' and o is not s.corpo:
                bpy.data.objects.remove(o)
        s.pecas = []
        if sem:  # tira do corpo as faces destas matérias
            bm = bmesh.new()
            bm.from_mesh(s.corpo.data)
            nomes = [m.name.split('.')[0] for m in s.corpo.data.materials]
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if nomes[f.material_index] in sem], context='FACES')
            bm.to_mesh(s.corpo.data)
            bm.free()

    def peca(s, verts, faces, osso, m):
        me = bpy.data.meshes.new('p')
        me.from_pydata([tuple(v) for v in verts], [], faces)
        me.update()
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        uv = me.uv_layers.new(name=s.corpo.data.uv_layers[0].name).data
        for p in me.polygons:
            a = max(range(3), key=lambda i: abs(p.normal[i]))
            for l in p.loop_indices:
                c = me.vertices[me.loops[l].vertex_index].co
                q = [c[i] for i in range(3) if i != a]
                uv[l].uv = (q[0] * 2.2, q[1] * 2.2)
        me.materials.append(mat(m))
        o = bpy.data.objects.new('p', me)
        bpy.context.collection.objects.link(o)
        o.vertex_groups.new(name=osso).add(range(len(me.vertices)), 1, 'REPLACE')
        s.pecas.append(o)
        return o

    def rocha(s, centro, raios, osso, m='pedra', semente=0, sub=2, rugoso=0.35, roda=Matrix.Identity(3)):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        for v in bm.verts:
            k = 1 + noise.noise(v.co * 1.7 + V(semente, semente * 2, 0)) * rugoso * 2
            v.co = centro + roda @ V(*(v.co[i] * raios[i] * k for i in range(3)))
        bm.verts.index_update()
        r = s.peca([v.co for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], osso, m)
        bm.free()
        return r

    def tubo(s, pontos, raios, osso, m, lados=6):
        vs, fs = [], []
        for i, p in enumerate(pontos):
            d = (pontos[min(i + 1, len(pontos) - 1)] - pontos[max(i - 1, 0)]).normalized()
            x = d.orthogonal().normalized() if abs(d.z) < 0.9 else d.cross(V(0, 1, 0)).normalized()
            y = d.cross(x)
            for k in range(lados):
                a = TAU * k / lados
                vs.append(p + (x * math.cos(a) + y * math.sin(a)) * raios[i])
        n = len(pontos)
        for i in range(n - 1):
            for k in range(lados):
                fs.append((i * lados + k, i * lados + (k + 1) % lados, (i + 1) * lados + (k + 1) % lados, (i + 1) * lados + k))
        fs += [tuple(range(lados))[::-1], tuple(range((n - 1) * lados, n * lados))]
        return s.peca(vs, fs, osso, m)

    def anel(s, centro, raio, grosso, osso, m, roda=Matrix.Identity(3), seg=28, lados=5, achata=1.0):
        vs, fs = [], []
        for i in range(seg):
            a = TAU * i / seg
            for k in range(lados):
                b = TAU * k / lados
                r = raio + math.cos(b) * grosso
                vs.append(centro + roda @ V(math.cos(a) * r, math.sin(a) * r, math.sin(b) * grosso * achata))
        for i in range(seg):
            for k in range(lados):
                j, l = (i + 1) % seg, (k + 1) % lados
                fs.append((i * lados + k, j * lados + k, j * lados + l, i * lados + l))
        return s.peca(vs, fs, osso, m)

    def corrente(s, de, ate, osso, m='ferro', elo=0.04, barriga=0.0):
        n = max(2, int((ate - de).length / (elo * 1.5)))
        ps = [de.lerp(ate, i / n) - V(0, 0, barriga * math.sin(math.pi * i / n)) for i in range(n + 1)]
        for i in range(n):
            d = (ps[i + 1] - ps[i]).normalized()
            z = d.orthogonal().normalized()
            if i % 2:
                z = d.cross(z)
            y = z.cross(d)
            s.anel((ps[i] + ps[i + 1]) / 2, elo, elo * 0.28, osso, m, Matrix((d, y, z)).transposed(), seg=8, lados=4)

    def fita(s, pontos, larguras, osso, m, lado=V(1, 0, 0)):
        vs, fs = [], []
        for p, w in zip(pontos, larguras):
            frente = lado.cross(V(0, 0, 1)) * 0.008
            vs += [p - lado * w, p + frente, p + lado * w, p - frente]
        for i in range(len(pontos) - 1):
            a, b = i * 4, i * 4 + 4
            fs += [(a + k, a + (k + 1) % 4, b + (k + 1) % 4, b + k) for k in range(4)]
        n = len(vs)
        fs += [(3, 2, 1, 0), (n - 4, n - 3, n - 2, n - 1)]
        return s.peca(vs, fs, osso, m)

    def osso(s, n):
        return s.arm.matrix_world @ s.arm.data.bones[n].head_local

    def grava(s, nome):
        for o in bpy.context.selected_objects:
            o.select_set(False)
        for o in s.pecas + [s.corpo]:
            o.select_set(True)
        bpy.context.view_layer.objects.active = s.corpo
        bpy.ops.object.join()
        bpy.ops.export_scene.gltf(filepath=M + nome + '.glb', export_format='GLB', export_animations=False,
                                  export_image_format='NONE', export_yup=True, export_def_bones=False)
        s.corpo.data.calc_loop_triangles()
        print('>>', nome, len(s.corpo.data.loop_triangles), 'triângulos')


# ---------- Afogado: o que o paul devolve, com algas, cracas e um grilhão partido ----------
def afogado():
    b = Boneco('carnical')
    r = random.Random(3)
    cab = b.osso('Head')
    # algas a cair da cabeça e dos ombros, deixando a cara livre
    for i in range(16):
        a = math.radians(-20 + 220 * i / 15)  # de um lado ao outro, por trás
        p = cab + V(math.cos(a) * 0.10, math.sin(a) * 0.10 + 0.01, 0.16)
        fim = r.uniform(0.25, 0.55)
        fora = V(math.cos(a), max(math.sin(a), 0), 0) * 0.07
        b.fita([p, p + fora - V(0, 0, 0.10), p + fora * 1.3 - V(0, 0, fim * 0.6), p + fora * 1.2 - V(r.uniform(-0.03, 0.03), 0, fim)],
               [0.018, 0.026, 0.018, 0.002], 'Head', 'alga', V(-math.sin(a), math.cos(a), 0))
    for lado, o in ((1, 'upperarm_l'), (-1, 'lowerarm_r')):
        for i in range(5):
            p = b.osso(o) + V(lado * (0.04 + i * 0.045), r.uniform(-0.04, 0.02), 0.04)
            b.fita([p, p - V(0, 0.01, r.uniform(0.08, 0.16)), p - V(0.02, 0, r.uniform(0.2, 0.34))], [0.022, 0.02, 0.002], o, 'alga')
    # cracas num ombro e nas costas
    for i in range(22):
        o = 'upperarm_l' if i < 9 else 'spine_03'
        p = b.osso(o) + (V(r.uniform(0, 0.14), r.uniform(-0.05, 0.05), r.uniform(0.04, 0.07)) if i < 9
                         else V(r.uniform(0.0, 0.16), r.uniform(0.08, 0.11), r.uniform(-0.08, 0.16)))
        d = V(0, 0, 1) if i < 9 else V(0, 1, 0)
        t = r.uniform(0.014, 0.032)
        b.tubo([p - d * 0.02, p + d * t, p + d * t * 0.7], [t, t * 0.55, t * 0.3], o, 'osso')
    # grilhão e corrente partida
    for o, x in (('lowerarm_l', 0.66), ('lowerarm_r', -0.66)):
        p = V(x, b.osso(o).y, b.osso(o).z)
        b.anel(p, 0.05, 0.016, o, 'ferro', Matrix.Rotation(math.pi / 2, 3, 'Y'), seg=12)
    mao = V(0.66, b.osso('hand_l').y, b.osso('hand_l').z)
    b.corrente(mao - V(0, 0, 0.06), mao - V(0, 0, 0.42), 'lowerarm_l')
    # gancho de barco cravado no ombro direito
    p = b.osso('spine_03') + V(-0.13, 0.04, 0.17)
    b.tubo([p, p + V(-0.05, 0.05, 0.14), p + V(-0.09, 0.08, 0.27), p + V(-0.17, 0.08, 0.29), p + V(-0.20, 0.06, 0.20)],
           [0.018, 0.018, 0.017, 0.014, 0.002], 'spine_03', 'ferro')
    b.grava('afogado')


# ---------- Casco: um colosso de rocha do fundo, com cracas e um lume verde no peito ----------
def casco():
    b = Boneco('bruto', sem=('ferro', 'osso', 'brasa', 'ranger'))
    r = random.Random(7)
    O = b.osso
    s3 = O('spine_03')
    # couraça de placas e o coração a brilhar na fenda
    b.rocha(s3 + V(0.15, -0.09, 0.07), (0.17, 0.11, 0.19), 'spine_03', semente=1)
    b.rocha(s3 + V(-0.15, -0.09, 0.08), (0.18, 0.12, 0.18), 'spine_03', semente=2)
    b.rocha(s3 + V(0, -0.135, 0.05), (0.045, 0.04, 0.09), 'spine_03', 'brasa', sub=1)
    b.rocha(O('spine_01') + V(0, -0.10, 0.04), (0.17, 0.09, 0.10), 'spine_01', semente=3)
    b.rocha(s3 + V(0, 0.15, 0.08), (0.33, 0.19, 0.30), 'spine_03', semente=4)
    b.rocha(O('pelvis') + V(0, 0, 0.0), (0.22, 0.15, 0.12), 'pelvis', semente=5)
    # cabeça baixa de pedra, com duas fendas acesas
    c = O('Head') + V(0, -0.02, 0.08)
    b.rocha(c, (0.14, 0.14, 0.16), 'Head', semente=6, rugoso=0.2)
    for x in (-0.05, 0.05):
        b.rocha(c + V(x, -0.15, 0.0), (0.032, 0.012, 0.012), 'Head', 'brasa', sub=1, rugoso=0)
    for i in range(7):  # cabeleira de lajes, a cair para trás
        x = (i - 3) * 0.05
        p = c + V(x, 0.04, 0.13)
        b.tubo([p, p + V(x * 0.8, 0.14, -0.05), p + V(x * 1.4, 0.22, -0.28 - r.random() * 0.14)], [0.045, 0.038, 0.004], 'Head', 'laje_clara', 4)
    for lado, k in ((1, 'l'), (-1, 'r')):
        u, a, h = O('upperarm_' + k), O('lowerarm_' + k), O('hand_' + k)
        b.rocha(u + V(lado * 0.06, 0.01, 0.10), (0.21, 0.19, 0.17), 'upperarm_' + k, semente=8 + lado)
        for i in range(3):  # puas de rocha no ombro
            p = u + V(lado * (0.0 + i * 0.09), 0.02, 0.18)
            b.tubo([p, p + V(lado * (0.05 + i * 0.03), 0.02, 0.24 - i * 0.05)], [0.07 - i * 0.012, 0.003], 'upperarm_' + k, 'laje_clara', 5)
        b.rocha(a.lerp(h, 0.55), (0.17, 0.13, 0.13), 'lowerarm_' + k, semente=12 + lado)
        b.rocha(h + V(lado * 0.09, 0, -0.01), (0.12, 0.11, 0.09), 'hand_' + k, semente=15 + lado, sub=1)
        t, j, f = O('thigh_' + k), O('calf_' + k), O('foot_' + k)
        b.rocha(t.lerp(j, 0.5) + V(lado * 0.03, -0.03, 0), (0.12, 0.12, 0.19), 'thigh_' + k, semente=18 + lado)
        b.rocha(j.lerp(f, 0.55) + V(0, -0.02, 0), (0.13, 0.13, 0.22), 'calf_' + k, semente=21 + lado)
    for lado, k in ((1, 'l'), (-1, 'r')):  # pés de pedra
        b.rocha(b.osso('foot_' + k) + V(0, -0.06, -0.01), (0.11, 0.17, 0.09), 'foot_' + k, semente=24 + lado, sub=1)
    for i in range(26):  # cracas num ombro e nas costas
        p = s3 + V(r.uniform(-0.25, 0.25), 0.31 + r.uniform(-0.03, 0.02), r.uniform(-0.08, 0.28))
        t = r.uniform(0.02, 0.045)
        b.tubo([p - V(0, 0.04, 0), p + V(0, t, 0), p + V(0, t * 0.6, 0)], [t, t * 0.55, t * 0.3], 'spine_03', 'osso')
    b.grava('casco')


# ---------- Vulto: o faroleiro dos mortos, mitra lisa, três lanternas e correntes ----------
def vulto():
    b = Boneco('espectro')
    r = random.Random(11)
    cab, s3 = b.osso('Head'), b.osso('spine_03')
    c = cab + V(0, -0.015, 0.0)
    # mitra alta e fechada: tapa a cara
    b.tubo([c + V(0, 0, -0.02), c + V(0, 0, 0.14), c + V(0, 0, 0.34), c + V(0, 0.02, 0.50)], [0.125, 0.155, 0.11, 0.012], 'Head', 'ferro_negro', 8)
    f = c + V(0, -0.165, 0.14)
    b.anel(f, 0.045, 0.008, 'Head', 'brasa', Matrix.Rotation(math.pi / 2, 3, 'X'), seg=16, lados=4)
    b.tubo([f + V(0, 0, -0.045), f + V(0, 0, -0.13)], [0.008, 0.003], 'Head', 'brasa', 4)

    def lanterna(p, t):
        b.tubo([p + V(0, 0, -t), p + V(0, 0, t)], [t * 0.45, t * 0.55], 'spine_03', 'brasa', 6)
        for k in range(4):
            d = V(math.cos(TAU * k / 4), math.sin(TAU * k / 4), 0) * t * 0.7
            b.tubo([p + d - V(0, 0, t * 1.2), p + d * 1.1 + V(0, 0, t * 1.1)], [t * 0.09, t * 0.09], 'spine_03', 'ferro_negro', 4)
        b.tubo([p + V(0, 0, -t * 1.5), p + V(0, 0, -t * 1.15)], [t * 0.4, t * 0.9], 'spine_03', 'ferro_negro', 4)
        b.tubo([p + V(0, 0, t * 1.05), p + V(0, 0, t * 1.6), p + V(0, 0, t * 2.0)], [t * 1.05, t * 0.35, 0.004], 'spine_03', 'ferro_negro', 4)

    raiz = s3 + V(0, 0.14, 0.02)
    for x, z, t in ((-0.46, 0.34, 0.075), (0.10, 0.66, 0.095), (0.47, 0.22, 0.065)):
        p = s3 + V(x, 0.17, z)
        b.tubo([raiz, raiz.lerp(p, 0.5) + V(0, 0.08, 0.14), p + V(0, 0, t * 2.1)], [0.022, 0.018, 0.012], 'spine_03', 'ferro_negro')
        lanterna(p, t)
        b.corrente(p - V(0, 0, t * 1.5), p - V(0, -0.02, 0.45 + r.random() * 0.25), 'spine_03', elo=0.028)
    # correntes à cintura, a arrastar
    base = b.osso('pelvis')
    for i in range(9):
        a = TAU * i / 9 + 0.3
        p = base + V(math.cos(a) * 0.17, math.sin(a) * 0.14, 0.05)
        b.corrente(p, p + V(math.cos(a) * 0.20, math.sin(a) * 0.18, -r.uniform(0.55, 0.92)), 'pelvis', elo=0.032)
    b.grava('vulto')


# ---------- Sineiro: o homem que virou sino, com aros de bronze a girar-lhe à volta ----------
def sineiro():
    b = Boneco('anciao')
    cab, s2, s3 = b.osso('Head'), b.osso('spine_02'), b.osso('spine_03')
    # elmo em forma de sino, com uma só fenda
    c = cab + V(0, -0.01, 0)
    b.tubo([c + V(0, 0, z) for z in (-0.07, -0.02, 0.10, 0.22, 0.27, 0.29)], [0.21, 0.165, 0.135, 0.115, 0.07, 0.01], 'Head', 'latao', 12)
    b.anel(c + V(0, 0, -0.06), 0.205, 0.018, 'Head', 'latao')
    b.anel(c + V(0, 0, 0.32), 0.035, 0.012, 'Head', 'ferro', Matrix.Rotation(math.pi / 2, 3, 'X'), seg=10)
    b.tubo([c + V(0, -0.155, 0.0), c + V(0, -0.138, 0.17)], [0.014, 0.008], 'Head', 'brasa', 4)
    # três aros inclinados
    for centro, raio, ex, ey in ((s3 + V(0, 0, 0.0), 0.62, 16, -20), (s2 + V(0, 0, -0.08), 0.50, -24, 14), (cab + V(0, 0.08, 0.15), 0.34, 78, 12)):
        roda = Matrix.Rotation(math.radians(ey), 3, 'Y') @ Matrix.Rotation(math.radians(ex), 3, 'X')
        o = 'Head' if raio < 0.4 else 'spine_02'
        b.anel(centro, raio, 0.022, o, 'latao', roda, seg=40, lados=6, achata=2.0)
        for k in range(5):
            p = centro + roda @ V(math.cos(TAU * k / 5) * raio, math.sin(TAU * k / 5) * raio, 0)
            b.rocha(p, (0.032, 0.032, 0.032), o, 'brasa', sub=1, rugoso=0)
    # o badalo pendurado à cintura e tiras de sotaina
    p = b.osso('pelvis') + V(0, -0.16, 0.02)
    b.corrente(p, p - V(0, 0.03, 0.26), 'pelvis')
    b.rocha(p - V(0, 0.03, 0.34), (0.065, 0.065, 0.085), 'pelvis', 'latao', rugoso=0)
    for k, lado in (('l', 1), ('r', -1)):
        t = b.osso('thigh_' + k)
        for y in (-0.13, 0.14):
            b.fita([t + V(0, y, 0.0), t + V(lado * 0.02, y * 1.15, -0.3), t + V(lado * 0.04, y * 1.2, -0.66)], [0.085, 0.09, 0.05], 'thigh_' + k, 'couro')
    b.grava('sineiro')


for f in (afogado, casco, vulto, sineiro):
    f()
