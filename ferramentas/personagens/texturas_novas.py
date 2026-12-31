# Variantes de cor das texturas dos heróis (mantêm costuras, rosto e sombras). Correr da raiz.
import numpy as np
from PIL import Image, ImageChops, ImageFilter, ImageOps
T = 'mundo_vfx/figuras/texturas/'
rng = np.random.default_rng(7)


def nuvem(t, f):
    s, w = np.zeros((t, t)), 1.0
    for k in range(5):
        n = f * 2 ** k
        im = Image.fromarray(np.tile((rng.random((n, n)) * 255).astype(np.uint8), (3, 3))).resize((3 * t, 3 * t), Image.BICUBIC)
        s += w * np.asarray(im.crop((t, t, 2 * t, 2 * t))) / 255.0
        w *= 0.55
    return (s - s.min()) / np.ptp(s)


def grava(a, nome):
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(T + nome + '.jpg', quality=90)


def cinza(origem):
    return ImageOps.autocontrast(Image.open(T + origem).convert('L'), 0.5)


def pele(origem, nome, escuro, meio, claro, manchas=0.0, faixas=False):
    g = cinza(origem)
    a = np.asarray(ImageOps.colorize(g, escuro, claro, mid=meio)).astype(np.float32)
    t = a.shape[0]
    a *= (1 - manchas * np.clip((nuvem(t, 7) - 0.45) * 3, 0, 1))[..., None]
    if faixas:  # ligaduras
        y, x = np.mgrid[0:t, 0:t] / t
        onda = np.sin((y + 0.25 * x + 0.04 * nuvem(t, 5)) * 190)
        a *= (0.55 + 0.45 * np.clip(onda * 2.5 + 1, 0, 1))[..., None]
    grava(a, nome)


def roupa(nome, pano, couro, metal):
    im = Image.open(T + 'ranger_vigia.jpg').convert('RGB')
    r, g, b = im.split()
    lum = im.convert('L')
    azul = ImageChops.subtract(b, r).point(lambda v: min(255, v * 12))
    claro = lum.point(lambda v: max(0, min(255, (v - 85) * 6)))
    tinge = lambda cor, k: ImageOps.colorize(lum.point(lambda v: min(255, int(v * k))), (0, 0, 0), cor)
    out = Image.composite(tinge(metal, 1.6), tinge(couro, 2.6), claro)
    Image.composite(tinge(pano, 2.8), out, azul).save(T + nome + '.jpg', quality=90)


def campo(nome, escuro, meio, claro):
    ImageOps.colorize(cinza('campones_a.jpg'), escuro, claro, mid=meio).save(T + nome + '.jpg', quality=90)


pele('pele_f.jpg', 'pele_f_gelo', (25, 60, 100), (80, 140, 190), (165, 225, 255))
pele('pele_m.jpg', 'pele_m_gelo', (15, 40, 70), (55, 110, 160), (150, 210, 240), 0.25)
pele('pele_m.jpg', 'pele_m_areia', (30, 20, 12), (100, 80, 52), (185, 158, 112))
pele('pele_f.jpg', 'pele_f_areia', (40, 24, 12), (150, 105, 62), (225, 180, 120))
pele('pele_m.jpg', 'pele_m_lava', (10, 6, 6), (48, 24, 20), (100, 55, 40), 0.6)
pele('pele_f.jpg', 'pele_f_lava', (30, 8, 4), (130, 45, 20), (235, 120, 50), 0.4)
pele('pele_m.jpg', 'pele_m_agua', (4, 30, 45), (16, 100, 125), (110, 215, 225), 0.3)
pele('pele_m.jpg', 'pele_m_vazio', (6, 2, 14), (32, 14, 58), (85, 55, 130), 0.5)
pele('pele_f.jpg', 'pele_f_ouro', (60, 30, 4), (185, 125, 30), (255, 225, 120))
pele('pele_f.jpg', 'pele_f_palida', (60, 55, 66), (165, 158, 165), (232, 228, 225))
pele('pele_m.jpg', 'pele_m_cera', (60, 38, 14), (165, 122, 62), (240, 212, 150), 0.2)
pele('pele_m.jpg', 'pele_m_mumia', (35, 26, 16), (125, 105, 72), (205, 185, 140), 0.3, True)

roupa('ranger_gelo', (40, 90, 135), (38, 40, 55), (215, 232, 245))
roupa('ranger_sombra', (95, 20, 28), (40, 36, 40), (170, 140, 90))
roupa('ranger_abismo', (20, 40, 75), (22, 26, 36), (90, 160, 190))
roupa('ranger_areia', (165, 120, 55), (90, 58, 30), (240, 200, 100))
roupa('ranger_lago', (30, 110, 120), (35, 52, 62), (220, 235, 240))
roupa('ranger_roxo', (78, 35, 110), (40, 30, 46), (185, 160, 215))
roupa('ranger_branco', (185, 195, 210), (100, 105, 120), (235, 242, 250))
roupa('ranger_rubro', (135, 25, 20), (60, 35, 25), (230, 180, 80))
roupa('ranger_ouro', (175, 125, 35), (75, 48, 22), (250, 215, 110))

campo('campones_lodo', (8, 14, 10), (42, 58, 46), (120, 135, 105))
campo('campones_fogo', (14, 5, 3), (90, 30, 14), (210, 110, 40))
campo('campones_musgo', (10, 14, 6), (56, 66, 30), (150, 150, 80))
campo('campones_ouro', (40, 22, 5), (150, 100, 30), (240, 205, 110))
campo('campones_gelo', (10, 24, 40), (50, 95, 130), (180, 220, 240))

# tecido: trama, sombras de dobra e sujidade, sobre branco (a cor vem do material)
t = 512
y, x = np.mgrid[0:t, 0:t]
a = 150 + 70 * nuvem(t, 6) + 30 * nuvem(t, 24) + 8 * np.sin(x * 1.6) * np.sin(y * 1.6) - 40 * np.clip((nuvem(t, 4) - 0.55) * 3, 0, 1)
a *= 0.94 + 0.06 * np.sin(x / t * np.pi * 10 + 5 * nuvem(t, 3))
grava(np.repeat(a[..., None], 3, -1), 'pano')

# rachas: veias finas onde a pele se acende
n1, n2 = nuvem(1024, 8), nuvem(1024, 13)
v = np.maximum(np.clip(1 - np.abs(n1 - 0.5) * 38, 0, 1), np.clip(1 - np.abs(n2 - 0.5) * 55, 0, 1) * 0.7)
grava(np.repeat((v * 255)[..., None], 3, -1), 'rachas')
