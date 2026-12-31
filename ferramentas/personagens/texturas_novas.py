# Variantes de cor das texturas dos heróis (mantêm costuras, rosto e sombras). Correr da raiz.
from PIL import Image, ImageChops, ImageEnhance, ImageOps
T = 'mundo_vfx/figuras/texturas/'


def pele(origem, nome, escuro, claro):
    g = ImageOps.autocontrast(Image.open(T + origem).convert('L'), 0.5)
    ImageOps.colorize(g, escuro, claro).save(T + nome, quality=92)


def roupa(nome, pano, couro, metal):
    im = Image.open(T + 'ranger_vigia.jpg').convert('RGB')
    r, g, b = im.split()
    lum = im.convert('L')
    azul = ImageChops.subtract(b, r).point(lambda v: min(255, v * 12))
    claro = lum.point(lambda v: max(0, min(255, (v - 85) * 6)))
    tinge = lambda cor, k: ImageOps.colorize(lum.point(lambda v: min(255, int(v * k))), (0, 0, 0), cor)
    out = Image.composite(tinge(metal, 1.6), tinge(couro, 2.6), claro)
    Image.composite(tinge(pano, 2.8), out, azul).save(T + nome, quality=92)


pele('pele_f.jpg', 'pele_f_gelo.jpg', (25, 60, 100), (165, 225, 255))
pele('pele_m.jpg', 'pele_m_areia.jpg', (30, 20, 12), (175, 150, 108))
roupa('ranger_gelo.jpg', (40, 90, 135), (38, 40, 55), (215, 232, 245))
roupa('ranger_sombra.jpg', (95, 20, 28), (40, 36, 40), (170, 140, 90))
