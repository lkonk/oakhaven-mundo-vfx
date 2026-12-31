# Base de formas usada por armas_novas.py (as armas em proxies/). Os inimigos saem de da_base.py.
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
