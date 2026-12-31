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
        uv = me.uv_layers.new(name=s.corpo.data.uv_layers[0].name if s.corpo else 'UVMap').data
        for p in me.polygons:
            a = max(range(3), key=lambda i: abs(p.normal[i]))
            for l in p.loop_indices:
                c = me.vertices[me.loops[l].vertex_index].co
                q = [c[i] for i in range(3) if i != a]
                uv[l].uv = (q[0] * 2.2, q[1] * 2.2)
        me.materials.append(mat(m))
        o = bpy.data.objects.new('p', me)
        bpy.context.collection.objects.link(o)
        if osso:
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


# ---------- Lanceiro: soldado afogado, casco enferrujado, rodela partida às costas ----------
def lanceiro():
    b = Boneco('guarda', sem=('metal',))
    r = random.Random(5)
    cab, s3 = b.osso('Head'), b.osso('spine_03')
    c = cab + V(0, -0.01, 0.13)
    b.tubo([c + V(0, 0, z) for z in (0.0, 0.07, 0.13, 0.17)], [0.13, 0.12, 0.08, 0.006], 'Head', 'ferrugem', 10)
    b.anel(c, 0.155, 0.014, 'Head', 'ferrugem', Matrix.Rotation(math.radians(9), 3, 'Y'))
    b.tubo([c + V(0, 0, 0.15), c + V(0, 0.06, 0.25), c + V(0, 0.17, 0.24), c + V(0, 0.24, 0.12)], [0.02, 0.035, 0.025, 0.002], 'Head', 'sangue')
    # ombreira só de um lado e couraça rachada
    u = b.osso('upperarm_l')
    for i in range(3):
        b.rocha(u + V(0.03 + i * 0.055, 0, 0.055 - i * 0.012), (0.075, 0.10, 0.045), 'upperarm_l', 'ferrugem', semente=i, sub=1, rugoso=0.1)
    b.rocha(s3 + V(0.07, -0.085, 0.02), (0.085, 0.05, 0.15), 'spine_03', 'ferrugem', semente=31, sub=1, rugoso=0.25)
    b.rocha(s3 + V(-0.08, -0.08, 0.06), (0.08, 0.045, 0.10), 'spine_03', 'ferrugem', semente=32, sub=1, rugoso=0.25)
    # rodela às costas
    p = s3 + V(-0.04, 0.17, 0.02)
    deitado = Matrix.Rotation(math.pi / 2, 3, 'X')
    b.rocha(p, (0.27, 0.03, 0.27), 'spine_03', 'madeira', sub=2, rugoso=0.12, semente=33)
    b.anel(p, 0.27, 0.022, 'spine_03', 'ferrugem', deitado)
    b.rocha(p + V(0, 0.035, 0), (0.07, 0.04, 0.07), 'spine_03', 'ferrugem', sub=1, rugoso=0)
    # tabardo em farrapos e corda de enforcado ao pescoço
    base = b.osso('pelvis')
    for x, comp in ((-0.08, 0.50), (0.0, 0.62), (0.08, 0.42)):
        p = base + V(x, -0.14, 0.02)
        b.fita([p, p + V(0, -0.02, -comp * 0.5), p + V(x * 0.2, -0.02, -comp)], [0.045, 0.042, 0.008], 'pelvis', 'sangue')
    b.anel(b.osso('neck_01') + V(0, -0.005, 0.0), 0.085, 0.016, 'neck_01', 'corda')
    p = b.osso('neck_01') + V(0.03, -0.11, -0.01)
    b.tubo([p, p + V(0.02, -0.05, -0.14), p + V(0.01, -0.05, -0.27)], [0.014, 0.013, 0.008], 'spine_03', 'corda')
    for i in range(7):
        p = cab + V((i - 3) * 0.035, 0.11, 0.08)
        b.fita([p, p + V(0, 0.04, -0.14), p + V((i - 3) * 0.01, 0.03, -r.uniform(0.25, 0.4))], [0.015, 0.018, 0.002], 'Head', 'alga')
    b.grava('lanceiro')


# ---------- Rastejo: magro, de garras, espinha de ossos e rede de pesca agarrada ----------
def rastejo():
    b = Boneco('carnical')
    for o, n, t in (('pelvis', 2, 0.08), ('spine_01', 2, 0.11), ('spine_02', 2, 0.16), ('spine_03', 3, 0.22), ('neck_01', 2, 0.10)):
        for i in range(n):
            p = b.osso(o) + V(0, 0.09, i * 0.07)
            b.tubo([p - V(0, 0.03, 0), p + V(0, t * 0.7, 0.03), p + V(0, t, 0.11)], [0.035, 0.022, 0.002], o, 'osso', 5)
    for lado, k in ((1, 'l'), (-1, 'r')):
        h, a = b.osso('hand_' + k), b.osso('lowerarm_' + k)
        for i in range(3):
            p = h + V(lado * 0.08, (i - 1) * 0.045, 0)
            b.tubo([p, p + V(lado * 0.13, (i - 1) * 0.03, 0.0), p + V(lado * 0.22, (i - 1) * 0.05, -0.09)], [0.020, 0.013, 0.001], 'hand_' + k, 'osso', 5)
        for i in range(3):  # esporões no antebraço
            p = a.lerp(h, 0.2 + i * 0.25)
            b.tubo([p, p + V(lado * 0.07, 0.11, 0.04)], [0.022, 0.001], 'lowerarm_' + k, 'osso', 5)
    cab = b.osso('Head')
    for x in (-0.07, 0.07):  # presas
        p = cab + V(x * 0.7, -0.10, 0.035)
        b.tubo([p, p + V(x * 0.5, -0.06, 0.0), p + V(x * 0.6, -0.07, 0.09)], [0.018, 0.012, 0.001], 'Head', 'osso', 5)
        b.tubo([cab + V(x, 0.0, 0.17), cab + V(x * 2.1, 0.09, 0.25), cab + V(x * 2.3, 0.22, 0.22)], [0.030, 0.018, 0.001], 'Head', 'osso', 5)
    s3 = b.osso('spine_03')
    for i in range(5):  # rede a atravessar o tronco
        for d in (-1, 1):
            p = s3 + V(-0.17 * d, -0.12, 0.14 - i * 0.075)
            b.tubo([p, p + V(0.17 * d, -0.03, -0.09), p + V(0.33 * d, 0.01, -0.18)], [0.006] * 3, 'spine_02', 'corda', 4)
    b.grava('rastejo')


# ---------- Abade: gola alta, estola de runas, ombros de ferro e o livro acorrentado ----------
def abade():
    b = Boneco('espectro')
    s3, base, cab = b.osso('spine_03'), b.osso('pelvis'), b.osso('Head')
    for i in range(9):  # gola em leque
        a = math.radians(i * 22.5)
        p = s3 + V(math.cos(a) * 0.15, math.sin(a) * 0.10 + 0.02, 0.15)
        h = 0.20 + math.sin(a) * 0.22
        b.tubo([p, p + V(math.cos(a) * 0.09, math.sin(a) * 0.08, h)], [0.05, 0.002], 'spine_03', 'ferro_negro', 4)
    for lado, k in ((1, 'l'), (-1, 'r')):
        u = b.osso('upperarm_' + k)
        for i in range(3):
            p = u + V(lado * (i * 0.065 - 0.02), 0, 0.05 - i * 0.015)
            b.rocha(p, (0.07, 0.12, 0.045), 'upperarm_' + k, 'latao', sub=1, rugoso=0.05)
            b.tubo([p, p + V(lado * 0.08, 0, 0.17 - i * 0.03)], [0.035, 0.001], 'upperarm_' + k, 'osso', 5)
        # estola: duas faixas compridas com runas acesas
        topo = s3 + V(lado * 0.075, -0.125, 0.11)
        pts = [topo, s3 + V(lado * 0.08, -0.155, -0.08), base + V(lado * 0.09, -0.19, -0.05), base + V(lado * 0.12, -0.25, -0.72)]
        for i, o in ((0, 'spine_03'), (1, 'spine_01'), (2, 'pelvis')):
            b.fita([pts[i], pts[i + 1]], [0.04, 0.042], o, 'sangue')
            for j in range(2 if i < 2 else 6):
                p = pts[i].lerp(pts[i + 1], (j + 0.5) / (2 if i < 2 else 6)) + V(0, -0.016, 0)
                b.tubo([p + V(-0.012, 0, 0.022), p + V(0.012, 0, -0.005), p + V(-0.008, 0, -0.025)], [0.006] * 3, o, 'brasa', 4)
    b.corrente(s3 + V(-0.14, -0.12, 0.10), s3 + V(0.14, -0.12, 0.10), 'spine_03', 'latao', elo=0.022, barriga=0.09)
    b.rocha(s3 + V(0, -0.17, -0.01), (0.055, 0.03, 0.065), 'spine_03', 'osso', sub=2, rugoso=0.1)
    p = base + V(0.26, -0.13, -0.12)
    b.corrente(base + V(0.17, -0.10, 0.06), p + V(0, 0, 0.12), 'pelvis', 'latao', elo=0.022)
    for y, m, sx, sz in ((0.0, 'osso', 0.085, 0.115), (-0.045, 'couro', 0.10, 0.13), (0.045, 'couro', 0.10, 0.13)):
        b.tubo([p + V(0, y - 0.012, 0), p + V(0, y + 0.012, 0)], [(sx + sz) / 1.6] * 2, 'pelvis', m, 4)
    b.anel(p + V(0, -0.065, 0), 0.045, 0.012, 'pelvis', 'latao', Matrix.Rotation(math.pi / 2, 3, 'X'), seg=12)
    b.anel(cab + V(0, 0.02, 0.33), 0.13, 0.012, 'Head', 'brasa', Matrix.Rotation(math.radians(70), 3, 'X'))
    b.grava('abade')


# ---------- A Mãe: coroa de espinhos, asas de penas tingidas e raízes pelo chão ----------
def mae():
    b = Boneco('cinzeira')
    r = random.Random(13)
    cab, s3, base = b.osso('Head'), b.osso('spine_03'), b.osso('pelvis')
    c = cab + V(0, 0.09, 0.14)
    deitado = Matrix.Rotation(math.pi / 2, 3, 'X')
    b.anel(c, 0.26, 0.014, 'Head', 'sangue', deitado)
    for i in range(13):
        a = math.radians(-15 + 210 * i / 12)
        d = V(math.cos(a), 0, math.sin(a))
        b.tubo([c + d * 0.26, c + d * (0.48 if i % 2 == 0 else 0.37)], [0.022, 0.001], 'Head', 'sangue', 4)
    for lado, k in ((1, 'l'), (-1, 'r')):
        raiz = s3 + V(lado * 0.10, 0.13, 0.08)
        cume = raiz + V(lado * 0.42, 0.08, 0.34)
        ponta = raiz + V(lado * 0.78, 0.10, -0.05)
        b.tubo([raiz, cume, ponta], [0.05, 0.04, 0.012], 'spine_03', 'osso')
        def pena(p, comp, larg, fora, tom):
            e = V(lado, 0, 0)
            m1 = p + V(lado * fora * 0.4, 0, -comp * 0.3)
            m2 = p + V(lado * fora * 0.8, 0, -comp * 0.68)
            b.fita([p, m1, m2], [larg * 0.4, larg, larg * 0.85], 'spine_03', tom, e)
            b.fita([m2, p + V(lado * fora, 0, -comp)], [larg * 0.85, 0.002], 'spine_03', 'sangue', e)
        for i in range(12):  # duas filas de penas soltas, claras em cima e tingidas na ponta
            t = i / 11
            p = raiz.lerp(cume, t * 2) if t < 0.5 else cume.lerp(ponta, t * 2 - 1)
            comp = 0.50 + math.sin(t * math.pi * 0.85) * 0.50 + t * 0.15 + r.uniform(-0.06, 0.06)
            pena(p + V(0, 0.02 + (i % 2) * 0.03, 0), comp, 0.038, 0.05 + t * 0.22, 'pena' if i % 2 else 'cinza')
            pena(p + V(0, -0.025 - (i % 2) * 0.012, 0.02), comp * 0.38, 0.045, 0.02 + t * 0.10, 'pena')
    for i in range(14):  # saia de farrapos
        a = TAU * i / 14
        d = V(math.cos(a), math.sin(a) * 0.8, 0)
        o = 'thigh_l' if math.cos(a) > 0.3 else 'thigh_r' if math.cos(a) < -0.3 else 'pelvis'
        p = base + d * 0.15
        b.fita([p, p + d * 0.10 - V(0, 0, 0.45), p + d * 0.22 - V(0, 0, base.z - 0.06)], [0.05, 0.08, 0.03], o,
               'sangue' if i % 2 else 'breu', V(-math.sin(a), math.cos(a), 0))
    for i in range(11):  # raízes
        a = TAU * i / 11 + 0.2
        d, l = V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0)
        comp = r.uniform(0.55, 0.95)
        b.tubo([d * 0.08 + V(0, 0, 0.14), d * comp * 0.35 + l * 0.07 + V(0, 0, 0.035), d * comp * 0.65 - l * 0.06 + V(0, 0, 0.025), d * comp + V(0, 0, 0.008)],
               [0.055, 0.035, 0.022, 0.002], 'root', 'sangue', 5)
    b.grava('mae')


# ---------- A que canta: véu de água, máscara e olhos de maré no corpo ----------
def cantora():
    b = Boneco('cinzeira')
    r = random.Random(17)
    cab, s3, s1, base = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    # capuz de concha, liso e aberto à frente
    c = cab + V(0, 0.04, 0.12)
    nu, nv = 17, 5
    vs, fs = [], []
    for j in range(nv):
        y, k = ((-0.11, 1.0), (-0.01, 1.06), (0.09, 0.92), (0.16, 0.58), (0.19, 0.08))[j]
        for i in range(nu):
            a = math.radians(-50 + 280 * i / (nu - 1))
            vs.append(c + V(math.cos(a) * 0.17 * k, y, math.sin(a) * 0.19 * k))
    for j in range(nv - 1):
        for i in range(nu - 1):
            q = j * nu + i
            fs.append((q, q + 1, q + nu + 1, q + nu))
    b.peca(vs, fs, 'Head', 'veu')
    b.tubo(vs[:nu], [0.016] * nu, 'Head', 'mare')
    for a in (50, 90, 130):
        d = V(math.cos(math.radians(a)), 0, math.sin(math.radians(a)))
        b.rocha(c + d * 0.20 + V(0, -0.07, 0), (0.028, 0.02, 0.034), 'Head', 'brasa', sub=1, rugoso=0)
    b.rocha(cab + V(0, -0.115, 0.045), (0.065, 0.03, 0.045), 'Head', 'veu', sub=1, rugoso=0.15)
    def olho(p, o, t):
        b.rocha(p, (t, t * 0.6, t * 1.2), o, 'brasa', sub=2, rugoso=0)
        b.anel(p + V(0, -t * 0.35, 0), t * 1.35, t * 0.3, o, 'veu', Matrix.Rotation(math.pi / 2, 3, 'X'), seg=14)
        b.rocha(p + V(0, -t * 0.62, 0), (t * 0.18, t * 0.15, t * 0.7), o, 'breu', sub=1, rugoso=0)
    olho(s1 + V(0.04, -0.14, 0.06), 'spine_01', 0.045)
    olho(base + V(-0.09, -0.15, -0.05), 'pelvis', 0.032)
    olho(s3 + V(-0.07, -0.14, 0.02), 'spine_03', 0.024)
    for i in range(16):  # vestido: faixas que alargam até ao chão
        a = TAU * i / 16
        d = V(math.cos(a), math.sin(a) * 0.8, 0)
        o = 'thigh_l' if math.cos(a) > 0.3 else 'thigh_r' if math.cos(a) < -0.3 else 'pelvis'
        p = base + d * 0.14 + V(0, 0, 0.02)
        lado = V(-math.sin(a), math.cos(a), 0)
        b.fita([p, p - d * 0.01 - V(0, 0, 0.45)], [0.075, 0.072], o, 'veu', lado)
        b.fita([p - d * 0.01 - V(0, 0, 0.45), p + d * r.uniform(0.18, 0.34) - V(0, 0, base.z)], [0.072, 0.10], o, 'mare', lado)
    for lado, k in ((1, 'l'), (-1, 'r')):  # mangas de água
        u, a = b.osso('upperarm_' + k), b.osso('lowerarm_' + k)
        for i in range(5):
            p = u.lerp(a, i / 4) if i < 4 else a + V(lado * 0.12, 0, 0)
            b.fita([p, p + V(0, 0.02, -0.18 - i * 0.04), p + V(lado * 0.03, 0.03, -0.34 - i * 0.09)], [0.045, 0.04, 0.002],
                   'upperarm_' + k if i < 4 else 'lowerarm_' + k, 'mare' if i % 2 else 'veu')
    for i in range(12):  # cabelo comprido
        x = (i - 5.5) * 0.024
        p = cab + V(x, 0.11, 0.14)
        b.fita([p, p + V(x * 0.6, 0.09, -0.25), p + V(x * 1.6, 0.11, -r.uniform(0.55, 0.85))], [0.016, 0.022, 0.002], 'Head', 'alga')
    b.grava('cantora')


# ---------- Rei sem nome: caveira coroada, veludo carmim e ouro ----------
def rei():
    b = Boneco('espectro', sem=('olhos', 'vazio', 'osso'))
    me = b.corpo.data
    troca = {'ranger': 'veludo', 'trapo': 'veludo', 'pele': 'marfim'}
    for i, m in enumerate(me.materials):
        me.materials[i] = mat(troca.get(m.name.split('.')[0], m.name))
    bm = bmesh.new()  # sem capuz nem cabeça: a caveira é nova
    bm.from_mesh(me)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z > 1.55 and abs(f.calc_center_median().x) < 0.2], context='FACES')
    bm.to_mesh(me)
    bm.free()
    r = random.Random(23)
    cab, s3, s1, base = b.osso('Head'), b.osso('spine_03'), b.osso('spine_01'), b.osso('pelvis')
    c = cab + V(0, -0.01, 0.11)
    b.rocha(c, (0.11, 0.12, 0.12), 'Head', 'marfim', sub=3, rugoso=0)
    b.rocha(c + V(0, -0.055, -0.095), (0.068, 0.062, 0.05), 'Head', 'marfim', sub=2, rugoso=0.05)
    for x in (-0.043, 0.043):
        b.rocha(c + V(x, -0.107, -0.005), (0.033, 0.018, 0.03), 'Head', 'breu', sub=2, rugoso=0)
        b.rocha(c + V(x, -0.125, -0.008), (0.012, 0.008, 0.011), 'Head', 'brasa', sub=1, rugoso=0)
        b.rocha(c + V(x * 1.8, -0.07, -0.05), (0.028, 0.035, 0.018), 'Head', 'marfim', sub=1, rugoso=0)
    b.rocha(c + V(0, -0.12, -0.045), (0.012, 0.008, 0.018), 'Head', 'breu', sub=1, rugoso=0)
    b.rocha(c + V(0, -0.108, -0.093), (0.047, 0.012, 0.008), 'Head', 'breu', sub=1, rugoso=0)
    for i in range(7):  # dentes
        for z in (-0.082, -0.105):
            b.tubo([c + V((i - 3) * 0.013, -0.115, z), c + V((i - 3) * 0.013, -0.118, z + 0.013)], [0.005, 0.0045], 'Head', 'pena', 4)
    # coroa alta
    z0 = c + V(0, 0, 0.085)
    b.tubo([z0, z0 + V(0, 0, 0.055)], [0.108, 0.116], 'Head', 'ouro', 14)
    b.anel(z0 + V(0, 0, 0.005), 0.11, 0.009, 'Head', 'ouro')
    for i in range(10):
        a = TAU * i / 10 - math.pi / 2
        d = V(math.cos(a), math.sin(a), 0)
        h = 0.20 if i == 0 else 0.16 if i % 2 == 0 else 0.11
        b.tubo([z0 + d * 0.11 + V(0, 0, 0.04), z0 + d * 0.125 + V(0, 0, h)], [0.026, 0.001], 'Head', 'ouro', 4)
    b.rocha(z0 + V(0, -0.118, 0.035), (0.02, 0.012, 0.028), 'Head', 'brasa', sub=1, rugoso=0)
    # cabelo e barbas brancas
    for i in range(34):
        a = math.radians(-25 + 230 * i / 33)
        d, l = V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0)
        p = c + d * 0.105 + V(0, 0, 0.07)
        fim = r.uniform(0.36, 0.62)
        b.fita([p, p + d * 0.06 - V(0, -0.02, 0.14), p + d * r.uniform(0.10, 0.18) + V(0, 0.04, -fim)], [0.016, 0.022, 0.002], 'Head', 'pena', l)
    for x in (-0.05, -0.02, 0.02, 0.05):
        p = c + V(x, -0.11, -0.11)
        b.fita([p, p + V(x * 0.5, -0.08, -0.12), p + V(x * 1.6, -0.07, -0.28 - r.random() * 0.1)], [0.014, 0.018, 0.001], 'Head', 'pena')
    # peitoral, gola e ombreiras pontiagudas
    b.rocha(s3 + V(0, -0.075, 0.05), (0.17, 0.085, 0.14), 'spine_03', 'prata', sub=2, rugoso=0.04)
    b.tubo([s3 + V(0, -0.16, 0.17), s3 + V(0, -0.175, -0.05)], [0.016, 0.004], 'spine_03', 'ouro', 4)
    for lado, k in ((1, 'l'), (-1, 'r')):
        u, a, h = b.osso('upperarm_' + k), b.osso('lowerarm_' + k), b.osso('hand_' + k)
        b.rocha(u + V(lado * 0.05, 0, 0.045), (0.13, 0.13, 0.07), 'upperarm_' + k, 'prata', sub=2, rugoso=0.03)
        b.anel(u + V(lado * 0.06, 0, 0.035), 0.12, 0.014, 'upperarm_' + k, 'ouro', Matrix.Rotation(math.radians(lado * 18), 3, 'Y'))
        b.tubo([u + V(lado * 0.07, 0, 0.08), u + V(lado * 0.20, 0, 0.17), u + V(lado * 0.24, 0, 0.30)], [0.06, 0.03, 0.001], 'upperarm_' + k, 'prata', 5)
        b.tubo([s3 + V(lado * 0.08, -0.02, 0.15), s3 + V(lado * 0.20, 0.03, 0.30), s3 + V(lado * 0.22, 0.05, 0.40)], [0.07, 0.035, 0.001], 'spine_03', 'prata', 4)
        # manga larga com debrum
        boca = a.lerp(h, 0.85)
        b.tubo([a - V(lado * 0.04, 0, 0), a.lerp(h, 0.5) - V(0, 0, 0.03), boca - V(0, 0, 0.07)], [0.06, 0.09, 0.13], 'lowerarm_' + k, 'veludo', 10)
        b.anel(boca - V(0, 0, 0.07), 0.13, 0.012, 'lowerarm_' + k, 'ouro', Matrix.Rotation(math.pi / 2, 3, 'Y'))
    # faixa de ouro e tabardo roxo com runas
    cinta = s1 + V(0, 0, -0.02)
    for z in (-0.045, 0.045):
        b.anel(cinta + V(0, -0.005, z), 0.14, 0.014, 'spine_01', 'ouro', seg=32)
    b.tubo([cinta + V(0, 0, -0.045), cinta + V(0, 0, 0.045)], [0.138, 0.138], 'spine_01', 'latao', 20)
    pts = [base + V(0, -0.17, 0.10), base + V(0, -0.24, -0.32), base + V(0, -0.31, -0.82)]
    larg = [0.085, 0.105, 0.125]
    b.fita(pts, larg, 'pelvis', 'purpura')
    for lado in (-1, 1):
        b.tubo([p + V(lado * w, -0.008, 0) for p, w in zip(pts, larg)], [0.011] * 3, 'pelvis', 'ouro', 4)
    b.tubo([pts[2] + V(-0.125, -0.008, 0), pts[2] + V(0, -0.008, -0.10), pts[2] + V(0.125, -0.008, 0)], [0.011] * 3, 'pelvis', 'ouro', 4)
    for j in range(5):
        p = pts[0].lerp(pts[2], 0.14 + j * 0.18) + V(0, -0.035, 0)
        for _ in range(3):
            q = p + V(r.uniform(-0.04, 0.04), 0, r.uniform(-0.04, 0.04))
            b.tubo([q, q + V(r.uniform(-0.04, 0.04), 0, r.uniform(-0.045, 0.045))], [0.007, 0.007], 'pelvis', 'ouro', 4)
    # fogo arcano na mão esquerda
    m = b.osso('hand_l') + V(0.14, -0.02, 0)
    for i in range(7):
        p = m + V(r.uniform(-0.06, 0.08), r.uniform(-0.05, 0.05), 0.02)
        b.tubo([p, p + V(r.uniform(-0.05, 0.05), 0, 0.09), p + V(r.uniform(-0.08, 0.08), 0, r.uniform(0.18, 0.30))], [0.025, 0.022, 0.001], 'hand_l', 'arcano', 5)
    b.grava('rei')


if __name__ == '__main__':
    for f in (afogado, casco, vulto, sineiro, lanceiro, rastejo, abade, mae, cantora, rei):
        f()
