#!/usr/bin/env python3
"""Desenha as peças da interface à pena e ao pincel: ícones, faixas de tinta, anéis e velino queimado.

    python3 ferramentas/ui_tinta.py

Tudo é desenhado aqui, sem imagens de fora. Escreve em assets/ui/:
    icones.png   folha de ícones, brancos com transparência (a cor dá-se ao desenhar)
    tinta.png    faixas, barras, discos, anéis e lavagens
    velino.webp  a folha escura por trás dos menus
e ui/IconesTinta.gd, com a casa de cada ícone. Acrescentar um ícone: uma linha em ICONES.
"""
import math, os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, zoom, map_coordinates

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SAI = os.path.join(RAIZ, "assets", "ui")
CASA, COLUNAS = 128, 8


def arco(cx, cy, r, a0, a1, n=14, ry=None):
    return [(cx + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * r, cy + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * (ry or r)) for i in range(n + 1)]


def roda(pts, graus, c=(0, 0)):
    s, k = math.sin(math.radians(graus)), math.cos(math.radians(graus))
    return [(c[0] + (x - c[0]) * k - (y - c[1]) * s, c[1] + (x - c[0]) * s + (y - c[1]) * k) for x, y in pts]


def L(*p, w=1.0):  # traço reto
    return ("reto", list(p), w)


def C(*p, w=1.0):  # traço curvo, a passar pelos pontos
    return ("curvo", list(p), w)


def F(*p):  # mancha cheia
    return ("cheio", list(p), 1.0)


def O(cx, cy, r, w=1.0):
    return ("anel", arco(cx, cy, r, -100, 262, 26), w)


def sombra(x0, x1, y0, y1, n, w=0.5):  # riscos de sombra, na vertical
    return [L((x0 + (x1 - x0) * i / max(n - 1, 1), y0 + (i % 2) * 1.5), (x0 + (x1 - x0) * i / max(n - 1, 1) - 0.6, y1 - (i % 3)), w=w) for i in range(n)]


CHAMA = [C((0, 17), (-10, 9), (-9, -2), (-3, -9), (-2, -19)), C((-2, -19), (7, -9), (11, 3), (7, 13), (0, 17)), C((0, 16), (-4, 9), (1, 1), (5, 8), (0, 16), w=.7)]
PORTAO = [L((-13, 16), (-13, -5)), C((-13, -5), (-8, -14), (0, -18), (8, -14), (13, -5)), L((13, -5), (13, 16))]
LUA = [C((5, -16), (-7, -12), (-13, 0), (-7, 12), (5, 16)), C((5, -16), (-2, -7), (-3, 0), (-2, 7), (5, 16))]

ICONES = {
    # comandos
    "golpe": [L((-13, 7), (8, -15), (15, -19), (11, -13), (-10, 11)), L((-15, 1), (-3, 13), w=1.2), L((-11, 10), (-18, 17), w=1.8)],
    "pesado": [L((0, 19), (0, -5), w=1.6), L((-13, -17), (13, -17), (13, -5), (-13, -5), (-13, -17)), *sombra(5, 11, -14, -8, 3)],
    "esquiva": [C((12, -9), (3, -15), (-9, -11), (-14, 1), (-8, 12), (4, 14), (13, 7)), L((4, 2), (14, 6), (17, -5))],
    "salto": [L((-12, 1), (0, -13), (12, 1), w=1.2), L((-12, 14), (0, 0), (12, 14), w=1.2)],
    "defesa": [C((0, -18), (7, -15), (14, -14)), C((14, -14), (13, 3), (8, 12), (0, 19), (-8, 12), (-13, 3), (-14, -14)), C((-14, -14), (-7, -15), (0, -18)), L((0, -16), (0, 16), w=.7), *sombra(4, 10, -10, 5, 3)],
    "poder": CHAMA,
    "frasco": [C((-4, -17), (-4, -7), (-11, 5), (-9, 16), (0, 17), (9, 16), (11, 5), (4, -7), (4, -17)), L((-7, -18), (7, -18), w=1.3), C((-10, 5), (-3, 3), (4, 7), (10, 5), w=.8)],
    "troca": [L((-6, -13), (9, 0), (-6, 13), w=1.4)],
    "mira": [F((0, -5), (5, 0), (0, 5), (-5, 0)), L((0, -16), (16, 0), (0, 16), (-16, 0), (0, -16))],
    "menu": [L((-13, -9), (13, -9)), L((-13, 0), (13, 0)), L((-13, 9), (13, 9))],
    "usar": [L((-19, -7), (-12, -8), (-12, 9), (-19, 10)), C((-12, -5), (-1, -6), (12, -6), (18, -4), (12, -1), (4, -1)), C((4, -1), (8, 1), (4, 4)), C((4, 4), (7, 6), (2, 9)), C((2, 9), (-5, 10), (-12, 7)), C((-8, -6), (-4, -12), (2, -13), (3, -9), (-1, -6))], # a mão dos manuscritos
    "mapa": [L((-16, -12), (-5, -8), (5, -12), (16, -8), (16, 12), (5, 8), (-5, 12), (-16, 8), (-16, -12)), L((-5, -8), (-5, 12), w=.6), L((5, -12), (5, 8), w=.6)],
    "correr": [C((-6, -17), (-3, -4), (-4, 5), (8, 8), (15, 13)), L((15, 13), (-11, 13), (-13, -15)), L((-20, -6), (-15, -6), w=.7), L((-22, 2), (-15, 2), w=.7), L((-19, 10), (-14, 10), w=.7)],
    # o que se junta
    "gente": [O(0, -9, 6.5), C((-13, 17), (-10, 5), (0, 1), (10, 5), (13, 17))],
    "moedas": [O(0, 0, 14), L((0, -6), (6, 0), (0, 6), (-6, 0), (0, -6), w=.8)],
    "ferro": [L((-16, 10), (-9, -8), (9, -8), (16, 10), (-16, 10)), L((-9, -8), (-4, 0), (4, 0), (9, -8), w=.7), L((-4, 0), (-8, 10), w=.6)],
    "turfa": [L((-15, 13), (-15, 2), (15, 2), (15, 13), (-15, 13)), L((-8, 2), (-8, -9), (10, -9), (10, 2)), *sombra(-2, 7, -6, -1, 4), *sombra(-9, 10, 5, 10, 6)],
    "portao": PORTAO + [L((-7, 16), (-7, -12), w=.7), L((0, 16), (0, -16), w=.7), L((7, 16), (7, -12), w=.7), L((-13, 0), (13, 0), w=.7)],
    "xp": [L((0, -14), (14, 0), (0, 14), (-14, 0), (0, -14)), F((0, -6), (6, 0), (0, 6), (-6, 0))],
    "fogo": [L((-15, 17), (14, 9), w=1.3), L((15, 17), (-14, 9), w=1.3), C((0, 7), (-8, 1), (-6, -7), (-1, -12), (0, -19), (6, -10), (8, -2), (5, 5), (0, 7))],
    "folha": [L((-12, -17), (6, -17), (13, -10), (13, 17), (-12, 17), (-12, -17)), L((6, -17), (6, -10), (13, -10), w=.6), L((-7, -5), (8, -5), w=.7), L((-7, 2), (8, 2), w=.7), L((-7, 9), (3, 9), w=.7)],
    "sino": [C((-13, 10), (-9, 5), (-8, -6), (-4, -13), (0, -14), (4, -13), (8, -6), (9, 5), (13, 10)), L((-13, 10), (13, 10)), F((0, 11), (3, 15), (0, 18), (-3, 15)), L((0, -14), (0, -19))],
    "amuleto": [C((-12, -18), (-7, -5), (0, 0), (7, -5), (12, -18), w=.8), L((0, 0), (7, 9), (0, 18), (-7, 9), (0, 0)), L((-7, 9), (7, 9), w=.6)],
    "arca": [L((-15, -2), (15, -2), (15, 13), (-15, 13), (-15, -2)), C((-15, -2), (-13, -10), (0, -13), (13, -10), (15, -2)), L((0, -5), (0, 4), w=1.6)],
    "obra": [L((-13, 15), (5, -4), w=1.6), L((-2, -12), (13, 3), (8, 8), (-7, -7), (-2, -12))],
    "senhor": [L((-12, 9), (-14, -9), (-6, -1), (0, -14), (6, -1), (14, -9), (12, 9), (-12, 9)), L((-12, 14), (12, 14))],
    # de que são feitos os poderes
    "brasa": CHAMA,
    "gelo": sum([[("reto", roda([(0, 0), (0, -18)], k * 60), 1.0), ("reto", roda([(-5, -15), (0, -10), (5, -15)], k * 60), .75)] for k in range(6)], []),
    "raio": [L((6, -20), (-8, 2), (0, 2), (-6, 20), (10, -5), (2, -5), (6, -20))],
    "agua": [C((-18, y), (-12, y - 5), (-6, y), (0, y + 4), (6, y), (12, y - 5), (18, y)) for y in (-10, 0, 10)],
    "vento": [C((-18, -5), (4, -5), (11, -9), (8, -15), (2, -13)), C((-18, 2), (12, 2), (17, 7), (12, 13), (7, 10)), C((-12, 9), (-2, 9), (2, 13), (-1, 17), (-5, 15))],
    "sombra": LUA + [F((12, -8), (14, -3), (19, -1), (14, 1), (12, 6), (10, 1), (5, -1), (10, -3))],
    "terra": [L((-18, 15), (-12, -4), (-7, 6), (0, -18), (6, 3), (11, -7), (18, 15), (-18, 15)), L((0, -18), (1, 3), (-3, 15), w=.6), L((11, -7), (10, 6), w=.6)],
    "luz": [O(0, 0, 6.5)] + [("reto", roda([(0, -11), (0, -19)], k * 45), 1.0) for k in range(8)],
    "sangue": [C((0, -18), (8, -3), (10, 6), (5, 14), (0, 16), (-5, 14), (-10, 6), (-8, -3), (0, -18)), C((-5, 5), (-4, 9), (-1, 11), w=.7)],
    "vazio": [("curvo", [(math.cos(t) * (2 + t * 1.15), math.sin(t) * (2 + t * 1.15)) for t in np.linspace(0.3, 13.2, 34)], 1.0)],
    "som": [F((-12, -4), (-8, 0), (-12, 4), (-16, 0)), ("curvo", arco(-13, 0, 11, -52, 52), 1.0), ("curvo", arco(-13, 0, 20, -48, 48), 1.0), ("curvo", arco(-13, 0, 29, -42, 42), 1.0)],
    "raiz": [C((0, 18), (-2, 8), (-10, 3), (-8, -7), (-14, -15)), C((0, 18), (2, 6), (-1, -4), (4, -12), (0, -19)), C((1, 14), (7, 8), (12, 3), (10, -7), (16, -13)), L((-9, -2), (-15, -2), w=.7), L((1, -4), (7, -7), w=.7), L((11, -1), (17, 1), w=.7)],
    "nevoa": [C((-17, -9), (-8, -12), (0, -8), (9, -11), (17, -8)), C((-13, -1), (-4, -4), (5, 0), (13, -3)), C((-18, 7), (-9, 4), (0, 8), (9, 5), (18, 8)), C((-10, 14), (-2, 12), (6, 15), (12, 13))],
    "lamina": [L((-11, -18), (-8, 2), (-11, 9), (-14, 2), (-11, -18)), L((1, -11), (4, 11), (1, 19), (-2, 11), (1, -11)), L((13, -19), (16, -3), (13, 4), (10, -3), (13, -19))],
    "morte": [C((-7, 7), (-12, 2), (-13, -7), (-7, -16), (0, -18), (7, -16), (13, -7), (12, 2), (7, 7)), L((-7, 7), (-7, 15), (7, 15), (7, 7)), O(-5, -4, 3.2), O(5, -4, 3.2), L((0, 1), (-2, 6), (2, 6), (0, 1), w=.6), L((-2.5, 11), (-2.5, 15), w=.6), L((2.5, 11), (2.5, 15), w=.6)],
    "tempo": [L((-11, -17), (11, -17), w=1.3), L((-11, 17), (11, 17), w=1.3), C((-8, -17), (-8, -9), (0, 0), (-8, 9), (-8, 17)), C((8, -17), (8, -9), (0, 0), (8, 9), (8, 17)), F((-5, 15), (0, 8), (5, 15))],
    # lugares do mapa
    "portagem": [L((-18, 15), (-18, -6), (-9, -6), (-9, 15)), L((-20, -6), (-13.5, -17), (-7, -6)), L((18, 15), (18, -6), (9, -6), (9, 15)), L((20, -6), (13.5, -17), (7, -6)), L((-9, 1), (-5, 1), (-5, -2), (-1, -2), (-1, 1), (3, 1), (3, -2), (6, -2), (6, 1), (9, 1)), C((-4, 15), (-4, 8), (0, 5), (4, 8), (4, 15)), L((-21, 16), (21, 16)), *sombra(13, 16, -3, 12, 3), *sombra(-13, -11, -3, 12, 2)],
    "calcada": [L((-14, 18), (-4, -14)), L((14, 18), (4, -14)), L((-9, 5), (9, 5), w=.6), L((-11, 12), (11, 12), w=.6), L((-7, -3), (7, -3), w=.6), L((-5, -9), (5, -9), w=.6), C((-15, -4), (-18, -9), (-15, -16), (-12, -9), (-15, -4), w=.8), C((15, -4), (12, -9), (15, -16), (18, -9), (15, -4), w=.8)],
    "cruz": [L((-10, 18), (-10, -17), (11, -17), w=1.3), L((-10, -6), (0, -17)), L((8, -17), (8, -6), w=.7), O(8, -1, 4.5, .8), L((-18, 18), (0, 18))],
    "moinho": [L((-8, 18), (-5, -3), (5, -3), (8, 18), (-8, 18)), C((-5, -3), (0, -10), (5, -3)), L((-15, -19), (15, 7)), L((15, -19), (-15, 7)), L((-15, -14), (-6, -7), w=.6), L((10, -19), (4, -10), w=.6), L((15, 2), (6, -3), w=.6), L((-10, 7), (-4, -1), w=.6), *sombra(2, 5, 1, 15, 3)],
    "lancas": [L((-14, 17), (-10, -14)), L((-4, 18), (-4, -18)), L((5, 17), (9, -12)), L((14, 18), (5, -17)), F((-10, -20), (-8, -13), (-12, -13)), F((-4, -23), (-2, -16), (-6, -16)), F((10, -19), (11.5, -11), (7, -12)), F((3.5, -23), (7, -16), (3, -15)), L((-19, 18), (19, 18), w=.8)],
    "abadia": [L((-17, 16), (-17, 2), (-6, -5), (-6, 16)), L((-6, 16), (-6, -9), (1, -18), (8, -9), (8, 16)), L((8, 2), (17, 6), (17, 16)), L((1, -18), (1, -24)), L((-2, -21), (4, -21)), C((-2, 16), (-2, 9), (1, 6), (4, 9), (4, 16)), O(1, -3, 2.6, .7), L((-19, 17), (19, 17)), *sombra(10, 15, 7, 14, 4)],
    "torre": [L((-7, 17), (-7, -7), (-10, -10), (-10, -17), (-6, -17), (-6, -13), (-2, -13), (-2, -17), (2, -17), (2, -13), (6, -13), (6, -17), (10, -17), (10, -10), (7, -7), (7, 17)), L((-10, 18), (10, 18)), L((-1, -3), (-1, 2), w=1.4), *sombra(2, 6, -5, 15, 4)],
    "breu": [C((1, 18), (-1, 6), (1, -4), (-1, -12), w=1.5), C((0, 4), (-8, -3), (-13, -12)), C((0, -2), (7, -8), (12, -17)), C((-7, -2), (-13, -2), (-17, -5), w=.7), C((6, -7), (13, -8), (17, -6), w=.7), C((-1, -11), (-5, -16), (-5, -20), w=.7), C((-1, -11), (3, -16), (4, -21), w=.7), L((-9, 18), (10, 18), w=.8)],
    "dentes": [L((-17, 14), (-15, -5), (-11, -7), (-9, 14)), L((-4, 12), (-3, -14), (2, -17), (5, 12)), L((10, 14), (12, -3), (15, -5), (18, 14)), ("curvo", arco(0, 15, 20, 175, 5, 14, 4), .7), *sombra(0, 3.5, -10, 9, 3), *sombra(-13, -10, -2, 11, 2)],
    "nau": [C((-19, 3), (-14, 13), (0, 15), (10, 13), (18, 0)), C((18, 0), (8, 5), (-6, 6), (-19, 3)), L((-3, 5), (-6, -19)), C((-6, -16), (7, -13), (6, -2), (-4, 0)), L((-12, 4), (-15, -8), w=.8), C((-20, 18), (-10, 16), (0, 19), (10, 16), (20, 18), w=.7)],
    "ermida": [L((-9, 11), (-9, -3), (0, -12), (9, -3), (9, 11)), L((0, -12), (0, -20)), L((-3, -17), (3, -17)), C((-3, 11), (-3, 4), (0, 2), (3, 4), (3, 11)), C((-19, 12), (-10, 10), (0, 13), (10, 10), (19, 12), w=.8), C((-14, 18), (-5, 16), (4, 19), (13, 16), w=.8), *sombra(4.5, 7.5, 0, 9, 3)],
    "ponte": [L((-21, -2), (0, -8), (21, -2)), L((-21, 4), (0, -2), (21, 4), w=.7), L((-21, -2), (-21, 14)), L((21, -2), (21, 14)), ("curvo", arco(-12, 14, 6, 180, 360, 14, 9), .9), ("curvo", arco(0, 14, 6, 180, 360, 14, 11), .9), ("curvo", arco(12, 14, 6, 180, 360, 14, 9), .9), C((-21, 19), (-8, 17), (4, 20), (21, 18), w=.7)],
    "aldeia": [L((-14, 16), (-14, 1), (-4, -10), (-1, -3), (3, -7), (6, 1), (14, 3), (14, 16)), L((-17, 16), (17, 16)), L((-14, 1), (-3, 2), w=.7), C((3, -12), (8, -15), (3, -18), (7, -23), w=.8), L((-7, 16), (-7, 8), (-1, 8), (-1, 16), w=.8), *sombra(6, 12, 6, 14, 4)],
    # escolhas e sinais
    "olho": [C((-18, 0), (-9, -9), (0, -11), (9, -9), (18, 0)), C((-18, 0), (-9, 8), (0, 10), (9, 8), (18, 0)), O(0, -.5, 5), F((0, -3), (2.5, -.5), (0, 2), (-2.5, -.5))],
    "abrir": PORTAO + [L((-13, -4), (-6, 1), (-6, 19), (-13, 16)), L((13, -4), (6, 1), (6, 19), (13, 16))],
    "recusar": PORTAO + [L((0, -17), (0, 16), w=.7), L((-17, 5), (17, 5), w=2.0), L((-17, -2), (17, -2), w=.7)],
    "fala": [C((-15, 6), (-17, -4), (-10, -13), (2, -14), (14, -10), (17, -1), (11, 7), (0, 9)), L((0, 9), (-9, 17), (-8, 8)), C((-15, 6), (-11, 8), (-8, 8)), L((-8, -5), (8, -5), w=.7), L((-8, 1), (4, 1), w=.7)],
    "fechar": [L((-10, -10), (10, 10), w=1.2), L((10, -10), (-10, 10), w=1.2)],
    "visto": [L((-13, 1), (-4, 11), (14, -12), w=1.4)],
    "cadeado": [L((-11, -2), (11, -2), (11, 15), (-11, 15), (-11, -2)), C((-7, -2), (-7, -11), (0, -17), (7, -11), (7, -2)), L((0, 4), (0, 10), w=1.6)],
    "seta": [F((0, -18), (13, 14), (0, 6), (-13, 14))],
    "dia": [O(0, 0, 7), *[("reto", roda([(0, -12), (0, -18)], k * 45), 1.0) for k in range(8)]],
    "tarde": [("curvo", arco(0, 7, 9, 180, 360), 1.0), L((-18, 8), (18, 8)), L((-12, 14), (12, 14), w=.7), *[("reto", roda([(0, -7), (0, -13)], k * 38, (0, 7)), 1.0) for k in (-2, -1, 0, 1, 2)]],
    "noite": LUA,
    "som_alto": [L((-15, -5), (-8, -5), (0, -13), (0, 13), (-8, 5), (-15, 5), (-15, -5)), ("curvo", arco(0, 0, 9, -45, 45), 1.0), ("curvo", arco(0, 0, 16, -45, 45), 1.0)],
    "imagem": [L((-17, -12), (17, -12), (17, 12), (-17, 12), (-17, -12)), L((-13, 9), (-4, -3), (3, 5), (8, 0), (14, 9), w=.8), O(8, -6, 2.6, .8)],
    "controle": [C((-10, -8), (0, -7), (10, -8), (17, -3), (18, 11), (12, 12), (7, 5), (-7, 5), (-12, 12), (-18, 11), (-17, -3), (-10, -8)), L((-10, -4), (-10, 2), w=.8), L((-13, -1), (-7, -1), w=.8), O(10, -1, 2.4, .8)],
    "sair": [L((3, -16), (-14, -16), (-14, 16), (3, 16)), L((-5, 0), (16, 0)), L((9, -7), (16, 0), (9, 7))],
    # as armas dos quatro
    "alabarda": [L((-13, 19), (9, -13), w=1.3), F((9, -13), (15, -21), (14, -11)), C((3, -16), (-6, -17), (-9, -8), (-4, -3), (4, -5)), L((12, -9), (17, -6), (13, -3)), L((3, -16), (10, -12)), L((4, -5), (9, -11))],
    "lanca": [L((-16, 18), (7, -7), w=1.3), L((7, -7), (5, -14), (17, -19), (13, -6), (7, -7)), L((7, -8), (14, -16), w=.6), C((3, -3), (6, 2), (3, 6), w=.7), C((0, 0), (1, 6), (-3, 8), w=.7)],
    "cajado": [C((-8, 19), (-5, 4), (0, -6), w=1.4), C((0, -6), (-7, -12), (-2, -20), (8, -18), (9, -10), (4, -8), w=1.2), F((3, -12), (6, -15), (3, -18), (0, -15)), L((13, -20), (17, -23), w=.7), L((14, -13), (19, -13), w=.7)],
    # poderes com desenho próprio
    "estrela": [L((8, -3), (11, 4), (18, 5), (13, 10), (14, 17), (8, 13), (2, 17), (3, 10), (-2, 5), (5, 4), (8, -3)), C((-18, -17), (-8, -9), (1, 0), w=1.2), C((-6, -18), (1, -10), (6, -6), w=.7), C((-18, -5), (-10, 0), (-4, 5), w=.7)],
    "corvo": [F((-1, -4), (7, -9), (13, -9), (19, -6), (13, -4), (8, 4), (0, 8), (-6, 7)), C((-1, -4), (-8, -13), (-19, -15), (-14, -9), (-17, -6), (-11, -3), (-13, 1), (-6, 7)), L((-6, 7), (-14, 17), (-9, 15), (-6, 18), (0, 8)), F((13, -7.6), (14.5, -7.6), (14, -6.4))],
    "corrente": [("curvo", roda(arco(-9, -9, 5, 0, 360, 16, 8), -45, (-9, -9)), 1.1), ("curvo", roda(arco(0, 0, 4, 0, 360, 16, 7.5), -45, (0, 0)), 1.0), ("curvo", roda(arco(9, 9, 5, 0, 360, 16, 8), -45, (9, 9)), 1.1), L((-19, -12), (-14, -17), w=.7), L((13, 18), (18, 13), w=.7)],
    "tufao": [("curvo", arco(0, -14, 15, 160, 510, 20, 4.4), 1.0), ("curvo", arco(1, -6, 11, 20, 372, 18, 3.6), .95), ("curvo", arco(-1, 1, 8, 190, 530, 16, 3.0), .9), ("curvo", arco(1, 8, 5, 10, 360, 14, 2.4), .85), C((2, 10), (-1, 14), (2, 19), w=.8)],
}


def passa(pts, curvo):
    """Pontos juntinhos ao longo do traço."""
    p = np.array(pts, float)
    if curvo and len(p) > 2:
        e = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
        q = []
        for i in range(1, len(e) - 2):
            t = np.linspace(0, 1, 24, endpoint=False)[:, None]
            a, b, c, d = e[i - 1], e[i], e[i + 1], e[i + 2]
            q.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3))
        p = np.vstack(q + [p[-1:]])
    d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    n = max(int(d[-1] * 6), 8)
    s = np.linspace(0, d[-1], n)
    return np.stack([np.interp(s, d, p[:, 0]), np.interp(s, d, p[:, 1])], 1)


def desenha(tracos, rng, casa=CASA):
    k = 4
    lado = casa * k
    m = Image.new("L", (lado, lado), 0)
    dr = ImageDraw.Draw(m)
    e = lado / 52.0
    for tipo, pts, w in tracos:
        if tipo == "cheio":
            dr.polygon([(lado / 2 + x * e, lado / 2 + y * e) for x, y in pts], fill=255)
            continue
        p = passa(pts, tipo != "reto")
        t = np.linspace(0, 1, len(p))
        # a pena carrega ao começar, afina ao sair e treme um pouco
        carga = 0.62 + 0.52 * np.sin(np.pi * np.clip(t * 0.86 + 0.13, 0, 1)) ** 0.7 if tipo != "anel" else 0.8 + 0.35 * np.sin(t * 5.4 + 0.6)
        carga = carga * (1 + 0.10 * gaussian_filter(rng.standard_normal(len(p)), 9, mode="nearest") * 4)
        r = 1.16 * w * carga * e
        for (x, y), q in zip(p, r):
            dr.ellipse([lado / 2 + x * e - q, lado / 2 + y * e - q, lado / 2 + x * e + q, lado / 2 + y * e + q], fill=255)
    a = np.asarray(m, np.float32) / 255
    a = gaussian_filter(a, 2.2) + gaussian_filter(rng.standard_normal(a.shape), 3.0) * 0.42
    a = np.clip((a - 0.36) / 0.26, 0, 1)
    return np.asarray(Image.fromarray((a * 255).astype("uint8")).resize((casa, casa), Image.LANCZOS))


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def cerdas(h, w, rng, fino=0.7, longo=46):
    """Riscos das cerdas de um pincel, ao comprido."""
    n = gaussian_filter(rng.standard_normal((h, w // longo + 6)), (fino, 1.4))
    n = zoom(n, (1, w / n.shape[1]), order=1)[:h, :w]
    return (n - n.mean()) / n.std()


def pincelada(h, w, rng, seco_e=0.06, seco_d=0.22, cheio=0.9):
    y = np.linspace(-1, 1, h)[:, None]
    x = np.linspace(0, 1, w)[None, :]
    b = cerdas(h, w, rng)
    onda = gaussian_filter(rng.standard_normal((2, w)), (0, 60)) * 9
    beira = 1 - np.abs(y + onda[:1] * 0.10) - 0.10 + onda[1:] * 0.05
    seco = suave(seco_e, 0.0, x) * 2.2 + suave(1 - seco_d, 1.0, x) * 2.6
    a = suave(-0.02, 0.16, beira - 0.03 * np.abs(b)) * suave(-0.9, 0.6, b * 0.55 + 1.5 - seco * 1.15)
    fim = suave(0.0, 0.012, x) * suave(1.0, 0.985, x)
    return np.clip(a * fim * (cheio + 0.10 * b.clip(-1, 1)), 0, 1)


def tinta():
    rng = np.random.default_rng(11)
    f = np.zeros((1024, 1024), np.float32)
    f[0:128] = pincelada(128, 1024, rng)  # FAIXA
    b = cerdas(64, 1024, rng, 0.9, 80)
    y = np.linspace(-1, 1, 64)[:, None]
    f[128:192] = suave(1.0, 0.80, np.abs(y) + 0.06 * b) * (0.86 + 0.12 * b.clip(-1.5, 1.2))  # BARRA
    x = np.linspace(-1, 1, 1024)[None, :]
    esp = (1 - np.abs(x) ** 1.6) * (0.55 + 0.10 * gaussian_filter(rng.standard_normal((1, 1024)), (0, 30)) * 12)
    f[192:224] = suave(0.0, 0.20, esp - np.abs(np.linspace(-1, 1, 32)[:, None]))  # LINHA
    # disco, anel, mancha e anel largo, em casas de 256
    g = (np.indices((256, 256)) - 127.5)[::-1]
    r = np.hypot(*g) / 128
    ang = np.arctan2(g[1], g[0])
    volta = lambda e, n: np.interp((ang + np.pi) / (2 * np.pi) * n, np.arange(n + 1), np.append(e, e[0]))
    ruido = lambda s, n=360: (lambda q: (q - q.mean()) / q.std())(gaussian_filter(rng.standard_normal(n), s, mode="wrap"))
    f[256:512, 0:256] = suave(0.93, 0.88, r + 0.007 * volta(ruido(9), 360)) * (0.72 + 0.28 * suave(0.2, 0.9, r))
    for casa, meio, grosso in ((1, 0.885, 0.030), (3, 0.86, 0.070)):
        e = grosso * (0.72 + 0.20 * volta(ruido(26), 360) + 0.34 * np.cos(ang * 0.5 + 0.6) ** 2)
        d = np.abs(r - meio - 0.006 * volta(ruido(14), 360))
        riscos = map_coordinates(cerdas(64, 720, rng, 0.8, 60), [np.clip((r - meio) / grosso * 14 + 32, 0, 63), (ang + np.pi) / (2 * np.pi) * 719], order=1, mode="nearest")
        f[256:512, casa * 256:casa * 256 + 256] = suave(e, e * 0.55, d) * np.clip(0.90 + 0.22 * riscos * (casa == 3), 0, 1)
    f[256:512, 512:768] = np.exp(-(r * 2.05) ** 2) * suave(1.0, 0.75, r)
    # lavagem: escura em baixo, com a borda de cima a esfiapar-se
    n = sum(gaussian_filter(rng.standard_normal((256, 1024)), s, mode="wrap") * s for s in (6, 16, 38))
    n = (n - n.mean()) / n.std()
    yy = np.linspace(0, 1, 256)[:, None]
    f[512:768] = suave(0.02, 0.62, yy + 0.055 * n * (1 - yy)) * (0.97 + 0.03 * n.clip(-1, 1))
    # cantos: um ramo de pena para as folhas dos menus
    c = Image.new("L", (1024, 1024), 0)
    dr = ImageDraw.Draw(c)
    for pts, w in (([(40, 250), (40, 120), (44, 78), (78, 44), (120, 40), (250, 40)], 7), ([(66, 214), (64, 130), (84, 84), (130, 64), (214, 66)], 4), ([(84, 84), (120, 120), (112, 150), (88, 140), (96, 118)], 5), ([(84, 84), (120, 120), (150, 112), (140, 88), (118, 96)], 5)):
        p = passa([(x * 4, y * 4) for x, y in pts], True)
        for i, (px, py) in enumerate(p):
            q = w * 2 * (0.35 + 0.65 * math.sin(math.pi * i / len(p)))
            dr.ellipse([px - q, py - q, px + q, py + q], fill=255)
    dr.polygon([(44 * 4, 24 * 4), (64 * 4, 44 * 4), (44 * 4, 64 * 4), (24 * 4, 44 * 4)], fill=255)
    f[768:1024, 0:256] = np.asarray(c.resize((256, 256), Image.LANCZOS), np.float32) / 255
    return f


def velino():
    rng = np.random.default_rng(5)
    H, W = 640, 1024
    r = lambda s: (lambda q: (q - q.mean()) / q.std())(gaussian_filter(rng.standard_normal((H, W)), s))
    y, x = np.indices((H, W)).astype(float)
    b = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y))
    rasgo = 15 + 5.5 * r(20) + 3.0 * r(6) + 1.4 * r(1.6)
    a = suave(-0.8, 1.2, b - rasgo)
    dentro = b - rasgo
    fibra = gaussian_filter(rng.standard_normal((H, W)), (0.7, 9)) * 5 + gaussian_filter(rng.standard_normal((H, W)), (9, 0.7)) * 3
    c = np.ones((H, W, 3)) * np.array([27, 23.5, 21.5])
    c += (r(70) * 2.6 + r(18) * 1.5 + r(3) * 0.8 + fibra * 1.7)[..., None] * np.array([1, .92, .82])
    c *= (0.42 + 0.58 * suave(0, 90, dentro + 14 * r(24)))[..., None]
    brasa = np.exp(-((dentro - 2.2 - 0.8 * r(3)) / 1.7) ** 2) * suave(0.2, 1.6, r(26) + 0.35)
    c += brasa[..., None] * np.array([150, 58, 16])
    return Image.fromarray(np.dstack([np.clip(c, 0, 255), a * 250]).astype("uint8"), "RGBA")


def main():
    os.makedirs(SAI, exist_ok=True)
    rng = np.random.default_rng(3)
    nomes = list(ICONES)
    linhas = math.ceil(len(nomes) / COLUNAS)
    folha = np.zeros((linhas * CASA, COLUNAS * CASA), "uint8")
    for i, n in enumerate(nomes):
        y, x = i // COLUNAS * CASA, i % COLUNAS * CASA
        folha[y:y + CASA, x:x + CASA] = desenha(ICONES[n], rng)
    branco = lambda a: Image.merge("LA", (Image.new("L", a.shape[::-1], 255), Image.fromarray(a)))
    branco(folha).save(os.path.join(SAI, "icones.png"), optimize=True)
    branco((np.clip(tinta(), 0, 1) * 255).astype("uint8")).save(os.path.join(SAI, "tinta.png"), optimize=True)
    velino().save(os.path.join(SAI, "velino.webp"), quality=88, method=6)
    with open(os.path.join(RAIZ, "ui", "IconesTinta.gd"), "w") as f:
        f.write("class_name IconesTinta\nextends RefCounted\n## Escrito por ferramentas/ui_tinta.py: não mexer à mão. A casa de cada ícone em assets/ui/icones.png.\n\n")
        f.write('const FOLHA := preload("res://assets/ui/icones.png")\nconst CASA := %d\nconst COLUNAS := %d\nconst ONDE := {\n' % (CASA, COLUNAS))
        for i in range(0, len(nomes), 8):
            f.write("\t" + ", ".join('"%s": %d' % (n, i + k) for k, n in enumerate(nomes[i:i + 8])) + ",\n")
        f.write("}\n\n\nstatic func casa(nome: String) -> Rect2:\n\tvar i: int = ONDE.get(nome, 0)\n\treturn Rect2(i % COLUNAS * CASA, i / COLUNAS * CASA, CASA, CASA)\n")
    print(len(nomes), "icones", folha.shape)


if __name__ == "__main__":
    main()
