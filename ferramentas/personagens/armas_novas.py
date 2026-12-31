# Armas próprias, inspiradas nas referências. Cada uma vai para proxies/<nome>.glb: Elenco.arma("<nome>") já a usa.
# Punho na origem, lâmina para cima (+z), chata em x. Correr da raiz:  python ferramentas/personagens/armas_novas.py
import bpy, math, random, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector, Matrix, geometry
from inimigos import Boneco, V, TAU

DE_PE = Matrix.Rotation(math.pi / 2, 3, 'X')  # anel no plano da lâmina


class Arma(Boneco):
    def __init__(s):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        s.corpo, s.pecas = None, []
        s.r = random.Random(1)

    def cano(s, pts, raio, m, lados=8):
        ps = [V(x, 0, z) for x, z in pts]
        raios = raio if isinstance(raio, list) else [raio] * len(ps)
        return s.tubo(ps, raios, None, m, lados)

    def haste(s, z0, z1, raio, m, aros=(), aro='ouro'):
        s.cano([(0, z0), (0, z1)], raio, m)
        for z in aros:
            s.cano([(0, z - 0.02), (0, z + 0.02)], raio * 1.45, aro)

    def chapa(s, pts, m, esp=0.028, fio=None, x=0.0, y=0.0):
        # silhueta (x, z) extrudida, com gume de outra cor
        n = len(pts)
        vs = [V(a + x, y - esp / 2, b) for a, b in pts] + [V(a + x, y + esp / 2, b) for a, b in pts]
        tri = geometry.tessellate_polygon([[V(a, b, 0) for a, b in pts]])
        fs = [tuple(t) for t in tri] + [tuple(i + n for i in t)[::-1] for t in tri]
        fs += [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
        s.peca(vs, fs, None, m)
        if fio:
            s.tubo([V(a + x, y, b) for a, b in pts + pts[:1]], [esp * 0.32] * (n + 1), None, fio, 4)

    def gema(s, x, z, rx, rz, m, ry=None, sub=2, rugoso=0.0, semente=0):
        s.rocha(V(x, 0, z), (rx, ry or rx * 0.7, rz), None, m, sub=sub, rugoso=rugoso, semente=semente)

    def aro(s, x, z, raio, grosso, m, seg=32):
        s.anel(V(x, 0, z), raio, grosso, None, m, DE_PE, seg=seg)

    def pua(s, x0, z0, x1, z1, raio, m):
        s.cano([(x0, z0), (x1, z1)], [raio, 0.001], m, 5)

    def fitas(s, x, z, m, dx=1):
        for k in (0, 1):
            s.fita([V(x, 0, z), V(x + dx * 0.14, 0, z - 0.03 - k * 0.07), V(x + dx * 0.34, 0, z - 0.02 - k * 0.20)],
                   [0.022, 0.028, 0.002], None, m, V(0, 0, 1))

    def grava(s, nome):
        for o in bpy.context.selected_objects:
            o.select_set(False)
        for o in s.pecas:
            o.select_set(True)
        bpy.context.view_layer.objects.active = s.pecas[0]
        bpy.ops.object.join()
        os.makedirs('proxies', exist_ok=True)
        bpy.ops.export_scene.gltf(filepath='proxies/' + nome + '.glb', export_format='GLB', use_selection=True,
                                  export_animations=False, export_image_format='NONE', export_yup=True)


def espelho(pts):
    return pts + [(-x, z) for x, z in pts[::-1] if x]


# ----- espadas -----
def maresia(a):
    a.haste(-0.22, 0.10, 0.024, 'marfim')
    a.pua(0, -0.22, 0, -0.34, 0.035, 'marfim')
    a.gema(-0.05, 0.14, 0.07, 0.12, 'marfim', sub=2, rugoso=0.25)
    for i in range(5):
        a.pua(-0.07, 0.07 + i * 0.045, -0.17, 0.08 + i * 0.055, 0.022, 'marfim')
    a.chapa([(-0.03, 0.14), (0.07, 0.18), (0.04, 0.40), (0.11, 0.62), (0.05, 0.85), (0.10, 1.08), (0.02, 1.30), (-0.04, 1.12), (-0.10, 1.02), (-0.05, 0.80), (-0.02, 0.55), (-0.09, 0.35)], 'mare', fio='espuma')
    for x, z, t in ((0.13, 0.50, 0.020), (-0.12, 0.72, 0.026), (0.14, 0.98, 0.018), (-0.09, 1.25, 0.024), (0.07, 1.34, 0.016)):
        a.gema(x, z, t, t * 1.4, 'espuma', sub=1)


def vigilante(a):
    a.haste(-0.18, 0.08, 0.022, 'marfim')
    a.pua(0, -0.18, 0, -0.28, 0.04, 'marfim')
    a.chapa([(-0.09, 0.10), (-0.18, 0.20), (-0.08, 0.26), (-0.16, 0.55), (-0.06, 0.50), (-0.09, 0.95), (0.01, 1.10), (0.10, 1.30), (0.09, 0.90), (0.14, 0.62), (0.08, 0.40), (0.17, 0.30), (0.07, 0.12)], 'prata', fio='marfim')
    a.cano([(-0.02, 0.08), (0.07, 0.24), (-0.05, 0.42), (0.06, 0.62), (-0.02, 0.80), (0.05, 0.98)], [0.035, 0.032, 0.03, 0.026, 0.02, 0.006], 'marfim')
    for x, z, t in ((0.01, 0.20, 0.048), (0.02, 0.40, 0.04), (0.01, 0.62, 0.042), (0.02, 0.83, 0.025)):
        a.gema(x, z, t, t, 'luz_ciano', ry=0.045)
        a.gema(x, z, t * 0.2, t * 0.75, 'breu', ry=0.06)


def espinha_gelada(a):
    for i in range(6):
        a.gema(0, -0.22 + i * 0.065, 0.034, 0.028, 'marfim', sub=1)
    a.gema(-0.02, -0.28, 0.055, 0.045, 'marfim', rugoso=0.2)
    a.corrente(V(-0.06, 0, -0.28), V(-0.14, 0, -0.02), None, elo=0.022)
    a.gema(-0.14, 0.06, 0.035, 0.08, 'gelo_vivo', sub=1, rugoso=0.3)
    a.chapa([(-0.06, 0.16), (0.07, 0.18), (0.11, 0.55), (0.10, 0.90), (0.18, 1.20), (0.34, 1.38), (0.08, 1.30), (-0.03, 1.02), (-0.09, 0.70), (-0.05, 0.45)], 'gelo_vivo', esp=0.04, fio='luz_ciano')
    for i in range(6):
        z = 0.24 + i * 0.13
        a.cano([(-0.01, z), (-0.09, z - 0.01), (-0.15, z - 0.08)], [0.016, 0.012, 0.001], 'marfim', 5)


def glaciar(a):
    a.haste(-0.30, 0.20, 0.022, 'ferro_negro', (-0.12, 0.02), 'gelo_vivo')
    a.pua(0, -0.30, 0, -0.42, 0.04, 'gelo_vivo')
    a.chapa([(-0.11, 0.24), (0.12, 0.24), (0.13, 1.45), (-0.13, 1.30)], 'gelo_vivo', esp=0.06, fio='espuma')
    a.chapa([(0.12, 0.24), (0.20, 0.28), (0.21, 1.50), (0.13, 1.45)], 'espuma', esp=0.035)
    for i in range(6):
        z = 0.95 + i * 0.08
        a.pua(-0.11, z, -0.27 - a.r.random() * 0.14, z + 0.05, 0.03, 'gelo_vivo')
    for x, z in ((-0.1, 0.26), (0.1, 0.24)):
        a.pua(x, z, x * 2.4, z - 0.02, 0.035, 'gelo_vivo')


def espinhos(a):  # montante da Mãe
    a.haste(-0.30, 0.14, 0.022, 'ferro_negro', (-0.14, -0.02), 'prata')
    a.pua(0, -0.30, 0, -0.48, 0.05, 'prata')
    a.chapa(espelho([(0, 0.12), (0.30, 0.14), (0.34, 0.24), (0.27, 0.19), (0.06, 0.22)]), 'prata')
    a.chapa(espelho([(0.07, 0.20), (0.06, 0.45), (0.13, 0.52), (0.05, 0.58), (0.05, 0.90), (0.11, 0.96), (0.04, 1.02), (0.035, 1.34), (0, 1.55)]), 'prata', fio='marfim')
    a.cano([(0, 0.22), (0, 1.42)], 0.012, 'sangue', 4)
    for z in (0.34, 0.66, 0.90, 1.12):
        a.gema(0, z, 0.022, 0.032, 'luz_vermelha', ry=0.03, sub=1)


def delicado(a):
    a.haste(-0.14, 0.08, 0.02, 'espuma', (-0.14, 0.08))
    a.gema(0, -0.20, 0.03, 0.045, 'gelo_vivo', sub=1)
    a.cano([(0.14, 0.02), (0.15, -0.10), (0.08, -0.17), (-0.03, -0.18), (-0.12, -0.10), (-0.12, 0.03), (-0.04, 0.14), (0.05, 0.24), (-0.03, 0.34), (0, 0.40)], 0.012, 'marfim')
    a.cano([(0, 0.08), (-0.05, 0.20), (0.05, 0.30), (0, 0.40)], 0.012, 'ouro')
    a.chapa(espelho([(0.028, 0.39), (0.014, 0.50), (0.013, 1.30), (0, 1.45)]), 'marfim', esp=0.014, fio='ouro')


def aurora(a):  # lâmina de luz num cabo de relojoaria
    a.haste(-0.20, 0.08, 0.022, 'ouro', (-0.16, -0.08, 0.0, 0.08), 'latao')
    a.aro(0, -0.27, 0.06, 0.012, 'ouro', 18)
    a.gema(0, -0.27, 0.025, 0.025, 'luz_branca')
    a.aro(0, 0.24, 0.11, 0.018, 'latao')
    a.gema(0, 0.24, 0.055, 0.055, 'luz_amarela')
    a.cano([(-0.14, 0.14), (0.04, 0.08), (0.17, 0.18), (0.17, 0.36), (0.07, 0.44)], 0.022, 'ouro')
    for z in (0.38, 0.44):
        a.anel(V(0, 0, z), 0.07, 0.012, None, 'latao')
    a.cano([(0, 0.45), (0, 0.75), (0, 1.45)], [0.035, 0.022, 0.001], 'luz_branca')


def labareda(a):
    a.haste(-0.28, 0.12, 0.022, 'ferro_negro', (-0.14, 0.0), 'sangue')
    a.pua(0, -0.28, 0, -0.45, 0.045, 'ferro_negro')
    a.chapa([(-0.11, 0.42), (0.12, 0.42), (0.14, 1.20), (0.02, 1.62), (-0.09, 1.25)], 'brasa_viva', esp=0.03, fio='ferro_negro')
    a.chapa([(-0.035, 0.44), (0.04, 0.44), (0.055, 1.05), (0.0, 1.38), (-0.04, 1.0)], 'luz_amarela', esp=0.036)
    a.aro(0, 0.29, 0.13, 0.022, 'ferro_negro', 24)
    for i in range(7):
        t = math.radians(-20 + i * 37)
        a.pua(math.cos(t) * 0.14, 0.29 + math.sin(t) * 0.14, math.cos(t) * 0.27, 0.29 + math.sin(t) * 0.27, 0.02, 'ferro_negro')


def espada_lago(a):
    a.haste(-0.20, 0.06, 0.02, 'folha', (-0.2,), 'latao')
    a.aro(0, -0.26, 0.05, 0.014, 'latao', 14)
    a.chapa(espelho([(0, 0.05), (0.22, 0.02), (0.20, 0.09), (0.05, 0.12)]), 'latao')
    a.chapa(espelho([(0.04, 0.11), (0.032, 1.20), (0, 1.40)]), 'ferro_negro', esp=0.02, fio='luz_verde')


def lamina_gelo(a):
    a.haste(-0.20, 0.14, 0.035, 'breu', (-0.18, 0.1), 'gelo_vivo')
    a.chapa([(-0.08, 0.14), (0.10, 0.20), (0.07, 0.70), (0.16, 0.95), (0.12, 1.25), (0.30, 1.15), (0.16, 1.55), (-0.06, 1.75), (-0.04, 1.20), (-0.13, 0.95), (-0.07, 0.60)], 'gelo_vivo', esp=0.07, fio='espuma')
    a.cano([(0, 0.2), (0.02, 1.0), (-0.02, 1.55)], [0.03, 0.04, 0.004], 'luz_ciano', 4)


def machado_gelo(a):
    a.haste(-0.30, 0.62, 0.022, 'ferro_negro', (-0.2, 0.3), 'jade')
    a.aro(0, -0.35, 0.05, 0.016, 'ferro_negro', 12)
    a.chapa([(0.02, 0.42), (0.14, 0.46), (0.27, 0.30), (0.30, 0.55), (0.24, 0.78), (0.10, 0.70), (0.02, 0.66)], 'gelo_pele', esp=0.035, fio='espuma')
    a.pua(0, 0.60, -0.14, 0.72, 0.035, 'gelo_pele')
    a.pua(0, 0.62, 0.02, 0.84, 0.03, 'gelo_pele')


def martelo_rubi(a):
    a.haste(-0.60, 0.80, 0.026, 'ferro_negro', (-0.58, -0.2, 0.4))
    a.chapa([(-0.20, 0.80), (0.16, 0.80), (0.18, 1.14), (-0.18, 1.14)], 'ferro_negro', esp=0.22, fio='couro')
    a.aro(0, 0.97, 0.07, 0.02, 'brasa_viva', 16)
    for x, h, t in ((-0.14, 0.22, -0.06), (-0.04, 0.30, -0.02), (0.07, 0.26, 0.03), (0.15, 0.18, 0.07)):
        a.cano([(x, 1.12), (x + t * 0.5, 1.12 + h * 0.6), (x + t, 1.12 + h)], [0.06, 0.045, 0.001], 'sangue_vivo', 5)
        a.cano([(x, 1.14), (x + t * 0.8, 1.14 + h * 0.6)], [0.02, 0.001], 'brasa_viva', 4)


def foice_gelo(a):
    a.cano([(0, -0.6), (0.05, -0.1), (-0.04, 0.4), (0, 0.85)], 0.028, 'gelo_vivo', 6)
    a.chapa([(-0.05, 0.75), (0.08, 0.78), (0.14, 0.98), (0.04, 1.14), (-0.10, 0.98)], 'ouro', esp=0.07)
    a.chapa([(0.02, 1.10), (0.22, 1.14), (0.46, 1.02), (0.68, 0.72), (0.80, 0.34), (0.58, 0.68), (0.36, 0.86), (0.10, 0.90)], 'gelo_vivo', esp=0.035, fio='espuma')
    a.gema(0.01, 0.95, 0.03, 0.04, 'luz_vermelha', ry=0.05)


def foice_cera(a):
    a.haste(-0.90, 0.90, 0.02, 'faixa', (-0.6, -0.1, 0.5), 'sangue')
    a.pua(0, 0.90, 0, 1.20, 0.035, 'faixa')
    a.cano([(0, -0.80), (0.25, -0.98), (0.52, -0.90), (0.68, -0.66), (0.70, -0.40)], [0.09, 0.10, 0.07, 0.04, 0.001], 'cera', 6)
    for i in range(6):
        x = 0.08 + i * 0.09
        a.pua(x, -0.99 + (i - 2) ** 2 * 0.012, x, -1.14 + (i % 2) * 0.05, 0.025, 'cera')
    a.gema(0, -0.82, 0.08, 0.11, 'luz_amarela', sub=1, rugoso=0.2)


def cetro_sol(a):
    a.haste(-0.95, 0.90, 0.018, 'ouro', (-0.6, 0.0, 0.6), 'latao')
    a.pua(0, -0.95, 0, -1.10, 0.03, 'ouro')
    a.aro(0, 1.05, 0.11, 0.024, 'ouro', 24)
    a.gema(0, 1.05, 0.075, 0.075, 'purpura_viva', ry=0.04)
    for d in (-1, 1):
        a.cano([(d * 0.02, 0.90), (d * 0.19, 1.02), (d * 0.18, 1.20), (d * 0.09, 1.38)], [0.022, 0.03, 0.022, 0.001], 'ouro', 6)
    a.pua(0, 1.16, 0, 1.42, 0.03, 'ouro')


def khopesh(a):
    a.haste(-0.18, 0.08, 0.022, 'couro', (-0.18, 0.08), 'ouro')
    a.chapa([(-0.035, 0.08), (0.035, 0.08), (0.035, 0.42), (0.13, 0.54), (0.19, 0.72), (0.14, 0.90), (0.02, 1.02), (0.08, 0.84), (0.09, 0.70), (0.03, 0.58), (-0.035, 0.48)], 'latao', esp=0.022, fio='ouro')


def alfanje_areia(a):
    a.haste(-0.75, 0.70, 0.022, 'vinho', (-0.72, -0.35, 0.25, 0.66), 'ouro')
    a.chapa([(-0.03, 0.70), (0.05, 0.70), (0.13, 0.95), (0.16, 1.22), (0.06, 1.42), (-0.10, 1.52), (-0.02, 1.25), (-0.04, 0.98)], 'latao', esp=0.025, fio='ouro')
    a.pua(0, -0.75, 0, -0.95, 0.035, 'ouro')


# ----- hastes -----
def dragao_mare(a):
    a.haste(-1.0, 0.95, 0.022, 'sangue', (-0.9, -0.55, -0.15, 0.55, 0.92))
    a.cano([(0, -0.55), (0, -0.15)], 0.027, 'latao')
    a.aro(0, -1.10, 0.075, 0.018, 'ouro', 20)
    a.fitas(0.06, -1.08, 'sangue')
    a.chapa([(-0.11, 1.08), (0.03, 1.02), (0.03, 1.62), (0.12, 1.74), (-0.02, 1.80), (-0.16, 1.73), (-0.09, 1.60)], 'ferro_negro', esp=0.035)
    a.chapa([(-0.16, 1.73), (-0.02, 1.86), (0.14, 1.75), (-0.02, 1.80)], 'prata')
    a.cano([(0.0, 0.98), (0.12, 1.06), (0.02, 1.16), (0.16, 1.26), (0.06, 1.38), (0.14, 1.46)], [0.03, 0.028, 0.026, 0.026, 0.022, 0.035], 'ouro')
    a.aro(0.02, 1.26, 0.07, 0.016, 'ouro', 20)
    a.gema(0.02, 1.26, 0.055, 0.055, 'luz_ciano')
    for i in range(4):
        a.fita([V(-0.10, 0, 1.42 + i * 0.08), V(-0.20, 0, 1.47 + i * 0.09), V(-0.31 + i * 0.03, 0, 1.58 + i * 0.1)], [0.02, 0.028, 0.001], None, 'luz_ciano', V(0, 0, 1))
    a.fitas(0.08, 1.05, 'sangue')


def trama(a):  # duas lâminas entrançadas
    a.haste(-0.42, 0.42, 0.02, 'prata', (-0.14, -0.07, 0.07, 0.14), 'marfim')
    a.gema(0, 0, 0.038, 0.045, 'marfim')
    for z0, z1 in ((0.20, 0.45), (-0.45, -0.20)):
        a.haste(z0, z1, 0.033, 'sangue', (z0, z1))
    a.cano([(0, 0.45), (0.03, 0.62), (-0.02, 0.78), (0.03, 0.94), (-0.01, 1.10), (0.01, 1.35)], [0.035, 0.028, 0.024, 0.018, 0.012, 0.001], 'ferro_negro')
    curva = [(0, -0.45), (-0.02, -0.65), (0.02, -0.85), (-0.02, -1.02), (-0.10, -1.17), (-0.24, -1.27), (-0.42, -1.30)]
    for lado in (-1, 1):
        a.cano([(x + lado * (0.05 if i % 2 else -0.05) * (1 - i / 7), z) for i, (x, z) in enumerate(curva)], [0.016] * 6 + [0.001], 'ferro_negro', 5)
    a.cano(curva, [0.008] * 6 + [0.001], 'ouro', 4)


def espinho_roxo(a):
    a.haste(-0.95, 0.80, 0.019, 'ferro_negro', (-0.7, -0.3, 0.3, 0.78))
    a.pua(0, -0.95, 0, -1.22, 0.045, 'ferro_negro')
    for z in (-0.82, 0.62):
        a.anel(V(0, 0, z), 0.085, 0.014, None, 'luz_roxa', Matrix.Rotation(0.5, 3, 'Y'))
    for i in range(14):
        z = -0.35 + i * 0.07
        a.pua(0, z, (-1) ** i * 0.06, z + 0.04, 0.012, 'luz_roxa')
    a.chapa([(-0.05, 0.80), (0.06, 0.86), (0.04, 1.10), (0.13, 1.18), (0.05, 1.26), (0.05, 1.52), (-0.08, 1.82), (-0.02, 1.52), (-0.08, 1.44), (-0.03, 1.36), (-0.08, 1.26), (-0.04, 1.05)], 'ferro_negro', fio='prata')
    a.cano([(0, 0.86), (0.015, 1.20), (0, 1.55)], [0.018, 0.022, 0.006], 'luz_roxa', 6)
    for i in range(3):
        a.chapa([(-0.05, 0.84 + i * 0.09), (-0.22, 0.80 + i * 0.13), (-0.13, 0.92 + i * 0.09)], 'luz_roxa', esp=0.02)


def brasa_negra(a):
    a.cano([(0, -0.95), (0.012, -0.4), (-0.012, 0.2), (0.008, 0.75), (0, 1.15)], [0.008, 0.024, 0.026, 0.03, 0.03], 'breu', 6)
    for i in range(34):
        z = -0.85 + i * 0.06
        x = math.sin(i * 1.4) * 0.03
        a.gema(x, z, 0.03, 0.055, 'ferro_negro', sub=1, rugoso=0.5, semente=i)
        if i % 5 == 0:
            a.gema(-x * 1.6, z, 0.02, 0.028, 'luz_vermelha', sub=1, rugoso=0.4, semente=i)
    for i in range(6):
        d = (-1) ** i
        a.cano([(0, 0.85 + i * 0.09), (d * 0.10, 0.90 + i * 0.09), (d * 0.12, 0.78 + i * 0.09)], [0.028, 0.018, 0.001], 'ferro_negro', 5)
    a.pua(0, 1.15, 0, 1.72, 0.035, 'ferro_negro')


def relampago(a):
    a.haste(-0.80, 0.75, 0.022, 'couro', (-0.78, -0.45, 0.0, 0.40, 0.74), 'prata')
    topo = [(-0.04, 0.76), (0.09, 0.95), (0.19, 0.98), (0.09, 1.08), (0.08, 1.28), (0.15, 1.33), (0.06, 1.40), (-0.02, 1.85), (-0.09, 1.55), (-0.05, 1.45), (-0.17, 1.22), (-0.07, 1.20), (-0.21, 1.00), (-0.08, 1.00)]
    a.chapa(topo, 'ferro_negro', esp=0.035, fio='prata')
    a.chapa([(-0.05, -0.80), (0.05, -0.80), (0.07, -1.02), (0.17, -0.95), (0.06, -1.18), (0, -1.38), (-0.11, -1.10), (-0.04, -1.08)], 'ferro_negro', fio='prata')
    for pts in ([(0, 0.82), (-0.03, 1.02), (0.03, 1.18), (-0.02, 1.36), (0.01, 1.55), (-0.02, 1.74)], [(0, -0.84), (0.025, -0.98), (-0.015, -1.10), (0, -1.28)]):
        a.tubo([V(x, -0.022, z) for x, z in pts], [0.008] * len(pts), None, 'luz_roxa', 4)
        a.tubo([V(x, 0.022, z) for x, z in pts], [0.008] * len(pts), None, 'luz_roxa', 4)


def ossada(a):
    a.haste(-0.85, 0.80, 0.022, 'madeira', (-0.80, 0.30, 0.74), 'pena')
    for i in range(22):
        t = i / 21
        a.tubo([V(math.cos(t * 14) * 0.035, math.sin(t * 14) * 0.035, -0.80 + t * 1.1), V(math.cos(t * 14 + 0.7) * 0.035, math.sin(t * 14 + 0.7) * 0.035, -0.75 + t * 1.1)], [0.012, 0.012], None, 'pena', 4)
    a.fitas(0.02, -0.78, 'pena')
    a.pua(0, -0.85, 0, -1.12, 0.045, 'marfim')
    a.chapa([(-0.03, 0.82), (0.05, 0.86), (0.08, 1.00), (0.19, 0.92), (0.22, 1.20), (0.19, 1.42), (0.08, 1.62), (0.06, 1.30), (-0.03, 1.12), (-0.12, 1.14), (-0.04, 1.00)], 'marfim', esp=0.045, fio='pena')
    for i in range(5):
        a.pua(0.0, 1.10 + i * 0.075, -0.08, 1.14 + i * 0.075, 0.025, 'marfim')
    a.tubo([V(x, -0.03, z) for x, z in ((0.09, 1.04), (0.14, 1.14), (0.09, 1.20), (0.15, 1.28), (0.11, 1.36))], [0.009] * 5, None, 'sangue', 4)


def realeza(a):
    a.haste(-0.85, 0.80, 0.022, 'couro', (-0.6, -0.3, 0.0, 0.3, 0.6, 0.78))
    a.haste(-0.3, 0.0, 0.026, 'ouro')
    for d in (-1, 1):
        a.cano([(0, -0.90), (d * 0.10, -0.86), (d * 0.13, -0.74)], [0.03, 0.02, 0.001], 'ouro')
    a.pua(0, -0.85, 0, -1.10, 0.05, 'ouro')
    a.chapa([(0.02, 0.84), (0.20, 0.80), (0.16, 0.96), (0.10, 1.04), (0.19, 1.14), (0.17, 1.38), (0.03, 1.80), (0.06, 1.40), (0.02, 1.20)], 'purpura_viva', esp=0.03, fio='prata')
    a.haste(0.80, 1.34, 0.03, 'ouro', (0.86,))
    for i in range(3):
        a.gema(0, 0.93 + i * 0.12, 0.022, 0.035, 'luz_roxa', ry=0.04, sub=1)
        a.cano([(-0.02, 0.90 + i * 0.12), (-0.13, 0.92 + i * 0.12), (-0.18, 1.00 + i * 0.12)], [0.024, 0.016, 0.001], 'ouro', 5)
    a.gema(-0.02, 1.34, 0.055, 0.07, 'ouro', rugoso=0.2)
    for x in (-0.09, -0.02, 0.05):
        a.pua(x, 1.38, x * 1.4, 1.52, 0.02, 'ouro')
    a.tubo([V(x, -0.022, z) for x, z in ((0.07, 1.60), (0.11, 1.46), (0.08, 1.38), (0.13, 1.30), (0.10, 1.18))], [0.007] * 5, None, 'luz_branca', 4)


def solar(a):
    a.haste(-0.95, 0.80, 0.022, 'couro', (-0.55, -0.05, 0.55, 0.78), 'ouro')
    a.gema(0, -1.02, 0.05, 0.10, 'ouro', sub=1, rugoso=0.2)
    a.aro(-0.11, 1.02, 0.13, 0.038, 'ouro', 24)
    for i in range(9):
        t = math.radians(60 + i * 34)
        c, s_ = math.cos(t), math.sin(t)
        a.pua(-0.11 + c * 0.15, 1.02 + s_ * 0.15, -0.11 + c * 0.23, 1.02 + s_ * 0.23, 0.026, 'ouro')
        if i % 2:
            a.gema(-0.11 + c * 0.13, 1.02 + s_ * 0.13, 0.022, 0.022, 'prata', ry=0.05, sub=1)
    a.aro(0.07, 1.14, 0.045, 0.018, 'ouro', 14)
    a.chapa([(-0.035, 0.85), (0.035, 0.85), (0.055, 1.25), (0.03, 1.38), (0.045, 1.50), (0, 1.90), (-0.04, 1.45), (-0.055, 1.20)], 'prata', esp=0.03, fio='marfim')


def meteoro(a):
    a.haste(-0.90, 0.80, 0.02, 'prata', (-0.45, -0.38, 0.30, 0.72), 'ouro')
    a.haste(-0.35, 0.28, 0.026, 'purpura_viva', (-0.35, 0.28))
    a.aro(0, -0.98, 0.07, 0.018, 'ouro', 20)
    a.gema(0, -0.98, 0.035, 0.035, 'breu')
    a.cano([(math.cos(t) * 0.22, 1.04 + math.sin(t) * 0.22) for t in (math.radians(d) for d in range(-90, 181, 30))], [0.035] * 9 + [0.001], 'ouro')
    a.gema(0, 1.04, 0.10, 0.10, 'brasa_viva', sub=2, rugoso=0.3)
    a.gema(0, 1.04, 0.04, 0.04, 'breu', ry=0.11)
    for i in range(10):
        t = math.radians(-60 + i * 24)
        p = V(math.cos(t) * 0.23, 0, 1.04 + math.sin(t) * 0.23)
        d = V(math.cos(t), 0, math.sin(t))
        a.fita([p, p + d * 0.08 + V(0.04, 0, 0.04), p + d * 0.13 + V(0.12, 0, 0.11)], [0.035, 0.028, 0.001], None, 'brasa_viva' if i % 2 else 'luz_amarela', V(-d.z, 0, d.x))


# ----- maças, martelos e foices -----
def lua_carmim(a):
    a.haste(-0.50, 0.62, 0.028, 'breu', (-0.48, 0.55, 0.62))
    for i in range(8):
        a.pua(-0.0, -0.36 + i * 0.11, 0.035, -0.32 + i * 0.11, 0.01, 'ouro')
    z = 0.92
    a.cano([(math.cos(t) * 0.19, z + math.sin(t) * 0.19) for t in (math.radians(d) for d in range(80, 381, 30))], [0.012, 0.035, 0.048, 0.055, 0.058, 0.058, 0.055, 0.048, 0.035, 0.03, 0.001], 'ouro')
    a.aro(0, z, 0.085, 0.016, 'ouro', 20)
    a.gema(0, z, 0.07, 0.07, 'luz_vermelha')
    for i in range(7):
        t = math.radians(-30 + i * 27)
        c, s_ = math.cos(t), math.sin(t)
        a.pua(c * 0.22, z + s_ * 0.22, c * 0.38, z + s_ * 0.38, 0.045, 'sangue')
        a.pua(c * 0.22, z + s_ * 0.22, c * 0.30, z + s_ * 0.30, 0.022, 'ouro')


def cabeca_martelo(a, z, lx, lz, m, rugoso=0.12, semente=0, sub=1):
    a.gema(0, z, lx, lz, m, ry=lz * 0.85, sub=sub, rugoso=rugoso, semente=semente)


def ametista(a):
    a.haste(-0.40, 0.75, 0.028, 'couro', (-0.38, -0.1, 0.2, 0.5, 0.72), 'ferro_negro')
    a.pua(0, -0.40, 0, -0.55, 0.05, 'luz_roxa')
    for x in (-0.17, 0.17):
        a.gema(x, 0.95, 0.15, 0.16, 'luz_roxa', ry=0.13, sub=1, rugoso=0.2, semente=int(x * 9) + 3)
        for z in (0.82, 1.08):
            a.cano([(x * 0.3, z), (x, z + (0.05 if z > 0.9 else -0.05)), (x * 1.75, z)], [0.03, 0.022, 0.001], 'ferro_negro', 5)
    a.chapa([(-0.07, 0.80), (0.07, 0.80), (0.07, 1.12), (0, 1.18), (-0.07, 1.12)], 'ferro_negro', esp=0.30, fio='prata')
    a.rocha(V(0, -0.17, 0.83), (0.085, 0.05, 0.09), None, 'prata', sub=2, rugoso=0.12)
    for x in (-0.035, 0.035):
        a.rocha(V(x, -0.215, 0.85), (0.022, 0.02, 0.022), None, 'luz_roxa', sub=1, rugoso=0)


def raiz_viva(a):
    a.haste(-0.40, 0.75, 0.022, 'prata')
    for f in (0.0, math.pi):
        a.tubo([V(math.cos(i * 0.9 + f) * 0.04, math.sin(i * 0.9 + f) * 0.04, -0.42 + i * 0.07) for i in range(19)], [0.018] * 18 + [0.004], None, 'madeira', 5)
    for i in range(5):
        a.pua((i - 2) * 0.02, -0.40, (i - 2) * 0.07, -0.55, 0.025, 'madeira')
    for i in range(7):
        a.tubo([V(-0.20, math.cos(i) * 0.06, 0.90 + math.sin(i) * 0.08), V(0.10, math.cos(i) * 0.07, 0.90 + math.sin(i) * 0.09)], [0.035, 0.03], None, 'madeira', 5)
    a.gema(-0.24, 0.90, 0.07, 0.10, 'luz_amarela', ry=0.09, sub=1, rugoso=0.35)
    for x in (-0.17, 0.02):
        a.anel(V(x, 0, 0.90), 0.12, 0.014, None, 'prata', Matrix.Rotation(math.pi / 2, 3, 'Y'), seg=16)
    a.aro(0.04, 0.90, 0.09, 0.016, 'ouro', 20)
    a.gema(0.04, 0.90, 0.04, 0.05, 'luz_amarela')
    a.chapa([(0.10, 0.96), (0.26, 1.04), (0.36, 1.00), (0.22, 0.92)], 'prata', fio='marfim')
    a.pua(-0.02, 0.98, 0.02, 1.18, 0.03, 'prata')
    for x, z in ((0.32, 0.88), (0.14, 1.14), (-0.10, 0.20), (0.11, -0.12)):
        a.gema(x, z, 0.022, 0.018, 'luz_amarela', sub=1)


def pedreira(a):
    a.haste(-0.55, 0.62, 0.024, 'couro', (-0.5, -0.2, 0.1, 0.4), 'latao')
    a.gema(0, -0.60, 0.05, 0.06, 'ferro_negro', sub=1)
    a.aro(0, 0.66, 0.065, 0.02, 'latao', 16)
    for d in (-1, 1):
        a.pua(d * 0.07, 0.66, d * 0.14, 0.66, 0.025, 'ouro')
    a.haste(0.72, 0.80, 0.06, 'ferro_negro')
    a.chapa([(-0.17, 0.80), (0.17, 0.80), (0.20, 0.86), (0.19, 1.17), (0.15, 1.21), (-0.16, 1.20), (-0.19, 1.14), (-0.20, 0.85)], 'laje_clara', esp=0.28, fio='pedra')
    for y in (-0.15, 0.15):
        a.tubo([V(x, y, z) for x, z in ((-0.14, 1.18), (-0.08, 1.06), (-0.11, 0.98), (-0.02, 0.92))], [0.007] * 4, None, 'breu', 4)
        a.rocha(V(0.05, y, 1.04), (0.035, 0.015, 0.035), None, 'ouro', sub=1, rugoso=0)


def forja_runas(a):
    a.haste(-0.55, 0.70, 0.03, 'madeira', (-0.25, 0.25, 0.68))
    a.haste(-0.55, -0.28, 0.038, 'ferro_negro', (-0.52,), 'latao')
    a.haste(0.68, 0.80, 0.05, 'prata')
    a.chapa([(-0.20, 0.79), (0.22, 0.79), (0.22, 1.13), (-0.20, 1.13)], 'ferro_negro', esp=0.22)
    for x in (-0.13, 0.15):
        a.chapa([(x - 0.03, 0.775), (x + 0.03, 0.775), (x + 0.03, 1.145), (x - 0.03, 1.145)], 'latao', esp=0.245)
    for d in (-0.115, 0.115):
        for pts in ([(-0.07, 0.90), (-0.07, 0.99), (0.08, 0.99), (0.08, 0.90), (0.0, 0.90), (0.0, 0.95)], [(-0.06, 1.07), (0.0, 1.03), (0.07, 1.07)]):
            a.tubo([V(x, d, z) for x, z in pts], [0.010] * len(pts), None, 'brasa_viva', 4)
    for i in range(4):
        a.pua(-0.19, 0.84 + i * 0.08, -0.34, 0.86 + i * 0.09, 0.045, 'ferro_negro')
    a.chapa([(0.22, 0.84), (0.26, 0.87), (0.26, 1.05), (0.22, 1.08)], 'brasa_viva', esp=0.14)


def graviton(a):
    a.haste(-0.60, 0.82, 0.022, 'ferro_negro', (-0.2, 0.2), 'ferro_negro')
    a.haste(0.45, 0.82, 0.026, 'ouro', (0.45,))
    a.gema(0, -0.63, 0.045, 0.045, 'ouro')
    a.gema(0, 0.95, 0.09, 0.09, 'luz_ciano')
    a.aro(0, 0.95, 0.11, 0.012, 'ouro', 20)
    for d in (-1, 1):
        a.gema(d * 0.32, 0.95, 0.13, 0.16, 'pedra', ry=0.14, sub=1, rugoso=0.35, semente=d + 2)
        for i in range(7):
            x, z, t = d * a.r.uniform(0.10, 0.24), 0.95 + a.r.uniform(-0.15, 0.15), a.r.uniform(0.02, 0.055)
            a.gema(x, z, t, t, 'laje_clara', ry=t, sub=1, rugoso=0.4, semente=i)


def foice_lua(a):
    for i in range(20):
        z = -0.75 + i * 0.05
        x = math.sin(i * 0.32) * 0.05
        a.gema(x, z, 0.035, 0.024, 'prata', sub=1)
        a.pua(x, z, x - 0.065, z - 0.02, 0.012, 'prata')
        a.pua(x, z, x + 0.065, z - 0.02, 0.012, 'prata')
    a.pua(-0.02, -0.75, 0.0, -0.95, 0.04, 'prata')
    for k in (-1, 0, 1):
        a.cano([(0, 0.22), (k * 0.07, 0.45), (-k * 0.05, 0.70), (k * 0.10, 0.92), (k * 0.14, 1.05)], [0.022, 0.02, 0.018, 0.016, 0.008], 'couro', 5)
    arco = [math.radians(d) for d in range(100, 431, 33)]
    a.cano([(math.cos(t) * 0.24, 1.22 + math.sin(t) * 0.24) for t in arco], [0.001, 0.028, 0.04, 0.052, 0.058, 0.058, 0.052, 0.04, 0.028, 0.018, 0.001], 'prata', 8)


def ceifeira(a):  # foice do Abade: cabo de vértebras, lâmina verde
    a.haste(-0.85, 0.70, 0.022, 'ferro_negro', (-0.83, -0.4, 0.3))
    for i in range(10):
        z = 0.30 + i * 0.075
        a.gema(0, z, 0.045, 0.032, 'marfim', sub=1)
        a.pua(0, z, -0.085, z + 0.03, 0.016, 'marfim')
    a.chapa([(-0.02, 1.00), (0.10, 1.10), (0.30, 1.06), (0.52, 0.90), (0.66, 0.60), (0.50, 0.78), (0.30, 0.89), (0.08, 0.90)], 'prata', esp=0.025, fio='luz_ciano')
    a.pua(-0.02, 1.02, -0.16, 1.14, 0.04, 'ferro_negro')
    a.pua(0, -0.85, 0, -1.02, 0.035, 'marfim')


# ----- cajados -----
def olho_ametista(a):
    a.cano([(0.01, -0.9), (-0.012, -0.4), (0.012, 0.1), (-0.008, 0.6), (0, 0.82), (-0.07, 0.92), (-0.04, 1.02)], [0.008, 0.022, 0.024, 0.022, 0.028, 0.032, 0.03], 'marfim')
    for z in (-0.72, -0.62, 0.48, 0.62):
        a.haste(z - 0.001, z + 0.001, 0.022, 'ouro', (z,))
    a.gema(0.05, 1.10, 0.14, 0.13, 'marfim', ry=0.07, sub=1, rugoso=0.3)
    for y in (-0.065, 0.065):
        a.anel(V(0.07, y, 1.08), 0.07, 0.016, None, 'ouro', DE_PE, seg=20)
        a.rocha(V(0.07, y, 1.08), (0.062, 0.03, 0.062), None, 'luz_roxa', sub=2, rugoso=0)
    a.corrente(V(0.12, 0, 0.99), V(0.12, 0, 0.87), None, 'ouro', elo=0.015)
    a.gema(0.12, 0.82, 0.028, 0.05, 'luz_roxa', sub=1)


def cristal_frio(a):
    a.cano([(0, -0.8), (0.015, -0.3), (-0.015, 0.2), (0.01, 0.6), (0, 0.82)], [0.022, 0.024, 0.022, 0.026, 0.034], 'madeira')
    for z in (-0.72, -0.68, -0.64, 0.30, 0.34, 0.38, 0.42):
        a.anel(V(0, 0, z), 0.028, 0.01, None, 'couro', Matrix.Rotation(0.25 if int(z * 100) % 8 else -0.25, 3, 'Y'), seg=12, lados=4)
    a.tubo([V(0, 0, 0.82), V(0, 0, 0.93), V(0, 0, 1.22), V(0, 0, 1.36)], [0.04, 0.085, 0.07, 0.001], None, 'luz_ciano', 5)
    for i in range(3):
        d = V(math.cos(TAU * i / 3), math.sin(TAU * i / 3), 0)
        a.tubo([V(0, 0, 0.80), d * 0.08 + V(0, 0, 0.95), d * 0.078 + V(0, 0, 1.14)], [0.028, 0.02, 0.001], None, 'madeira', 5)


def portal(a):
    a.cano([(0, -0.8), (0.012, -0.2), (-0.01, 0.35), (0.03, 0.62), (-0.06, 0.74), (0.02, 0.86), (0.08, 0.92)], [0.022, 0.024, 0.026, 0.038, 0.042, 0.04, 0.03], 'latao')
    for z in (-0.55, -0.25, 0.1, 0.4):
        a.haste(z - 0.001, z + 0.001, 0.024, 'couro', (z,), 'couro')
    a.gema(0, -0.88, 0.05, 0.11, 'pedra', sub=1, rugoso=0.3)
    for i in range(11):
        t = TAU * i / 11
        x, z = 0.10 + math.cos(t) * 0.19, 1.14 + math.sin(t) * 0.19
        a.gema(x, z, 0.05, 0.062, 'pedra' if i % 3 else 'laje_clara', ry=0.04, sub=1, rugoso=0.35, semente=i)
        if i % 2:
            a.gema(x, z, 0.012, 0.022, 'luz_verde', ry=0.05, sub=1)


def correntes_lua(a):  # lâmina em meia-lua presa a uma corrente
    a.haste(-0.12, 0.10, 0.022, 'couro', (-0.12, 0.10), 'prata')
    a.corrente(V(0, 0, -0.12), V(-0.30, 0, -0.42), None, 'prata', elo=0.03, barriga=0.14)
    a.corrente(V(0, 0, 0.10), V(0, 0, 0.66), None, 'prata', elo=0.03)
    a.chapa([(-0.34, 0.92), (-0.20, 0.72), (0, 0.66), (0.20, 0.72), (0.34, 0.92), (0.18, 0.86), (0.08, 0.96), (0, 0.84), (-0.08, 0.96), (-0.18, 0.86)], 'prata', esp=0.03, fio='marfim')
    a.gema(0, 0.75, 0.035, 0.035, 'luz_branca', ry=0.035)


TODAS = [maresia, vigilante, espinha_gelada, glaciar, espinhos, delicado, aurora, dragao_mare, trama, espinho_roxo, brasa_negra,
         relampago, ossada, realeza, solar, meteoro, lua_carmim, ametista, raiz_viva, pedreira, forja_runas, graviton, foice_lua,
         ceifeira, olho_ametista, cristal_frio, portal, correntes_lua, labareda,
         espada_lago, lamina_gelo, machado_gelo, martelo_rubi, foice_gelo, foice_cera, cetro_sol, khopesh, alfanje_areia]

if __name__ == '__main__':
    for f in TODAS:
        a = Arma()
        f(a)
        a.grava(f.__name__)
    print('>>', len(TODAS), 'armas')
