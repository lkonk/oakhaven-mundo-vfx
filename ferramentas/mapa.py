#!/usr/bin/env python3
"""Desenha o mapa do mundo em pergaminho, a partir do que ferramentas/mapa.gd mediu.

    python3 ferramentas/mapa.py PASTA      (a pasta que o mapa.gd escreveu no fim)

Escreve assets/ui/mapa_canto.webp (limpo, para o minimapa) e assets/ui/pergaminho.webp (a folha inteira, com
nomes de terras, rosa dos ventos e bordas queimadas). Os lugares desenham-se no jogo, conforme se descobrem.
"""
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ui_tinta as tinta

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
PASTA = sys.argv[1]
N, S, G, SAIDA = 512, 1024, 2560, 1280
TINTA = np.array([50, 31, 19.])
rng = np.random.default_rng(4)

a = np.fromfile(os.path.join(PASTA, "chao.bin"), np.float32).reshape(N, N, 6)
h, est, mata, campo, cinza, paul = [nd.zoom(a[..., i], S / N, order=1) for i in range(6)]


def ruido(e, s=S):
    r = nd.gaussian_filter(rng.random((s, s)), e, mode="wrap")
    return (r - r.mean()) / r.std()


def mistura(c, m, cor, k):
    m = np.clip(m, 0, 1)[..., None] * k
    return c * (1 - m) + np.array(cor, float) * m


# ---- papel, relevo e água
c = np.ones((S, S, 3)) * np.array([206, 184, 142.])
c += (ruido(60) * 8 + ruido(12) * 3.5 + ruido(1.2) * 2.5)[..., None]
c = mistura(c, np.clip(ruido(34) - 1.0, 0, 1), [150, 112, 70], .30)  # manchas de humidade
agua = h < -3.4
terra = ~agua
hs = nd.gaussian_filter(h, 1.5)
gy, gx = np.gradient(hs)
inclina = np.hypot(gx, gy)
c += np.where(agua, 0, np.clip((-gx - gy) * 1.1, -1, 1) * 22)[..., None]
c = mistura(c, nd.gaussian_filter(mata, 2) * terra, [104, 106, 66], .46)
c = mistura(c, nd.gaussian_filter(cinza, 2) * terra, [88, 76, 68], .46)
c = mistura(c, nd.gaussian_filter(paul, 2) * terra, [118, 120, 90], .4)
c = mistura(c, agua * 1., [126, 135, 122], .62)
d = nd.distance_transform_edt(agua)
for i, r in enumerate((5, 11, 18)):
    c = mistura(c, np.exp(-((d - r) / .9) ** 2) * agua, TINTA, .34 - .09 * i)
c = mistura(c, np.clip(1 - np.abs(d - .8) / 1.4, 0, 1) * (d > 0), TINTA, .85)
for q in range(4, int(h.max()), 8):  # curvas de nível
    c = mistura(c, np.clip(1 - np.abs(hs - q) / (inclina + .05) / .8, 0, 1) * terra, TINTA, .15)
riscos = (np.add(*np.indices((S, S))) % 5) < 2
c = mistura(c, np.clip(inclina - .7, 0, .8) * terra * riscos, TINTA, .55)
e = np.clip((nd.gaussian_filter(est, 1) - .35) * 3, 0, 1)
c = mistura(c, np.clip(e - nd.binary_erosion(e > .5, iterations=2), 0, 1) * (e > .1), TINTA, .55)
c = mistura(c, nd.binary_erosion(e > .5, iterations=1) * 1., [178, 148, 100], .8)

im = Image.fromarray(np.clip(c, 0, 255).astype("uint8")).resize((G, G), Image.LANCZOS)
dr = ImageDraw.Draw(im, "RGBA")
K = G / S
T = (50, 31, 19, 225)
px = lambda x, z: ((x + 512) * K, (z + 512) * K)
for _ in range(2900):  # arvorezinhas
    i, j = rng.integers(8, S - 8, 2)
    if mata[i, j] > .55 and terra[i, j] and est[i, j] < .1 and inclina[i, j] < .8:
        x, y, t = j * K, i * K, rng.uniform(.85, 1.25)
        dr.polygon([(x - 8 * t, y + 9 * t), (x, y - 13 * t), (x + 8 * t, y + 9 * t)], fill=(92, 92, 56, 190), outline=T)
        dr.line([(x + 2, y - 4 * t), (x + 4 * t, y + 7 * t)], fill=T, width=2)
        dr.line([(x, y + 9 * t), (x, y + 15 * t)], fill=T, width=3)
for _ in range(700):  # troncos mortos na cinza, juncos no paul
    i, j = rng.integers(8, S - 8, 2)
    x, y = j * K, i * K
    if cinza[i, j] > .6 and est[i, j] < .1 and inclina[i, j] < .7:
        dr.line([(x, y + 9), (x, y - 9)], fill=T, width=2)
        dr.line([(x, y - 2), (x + 6, y - 9)], fill=T, width=2)
    elif paul[i, j] > .6 and terra[i, j] and est[i, j] < .05:
        for q in (-5, 0, 5):
            dr.line([(x + q, y + 6), (x + q * 1.5, y - 7)], fill=T, width=2)
for m, x, z, _g in json.load(open(os.path.join(PASTA, "obras.json"))):
    X, Y = px(x, z)
    m = str(m).lower()
    if any(q in m for q in ("casa", "taberna", "forja", "estabulo", "house", "inn", "stable", "capela")):
        dr.polygon([(X - 14, Y + 11), (X - 14, Y - 4), (X, Y - 17), (X + 14, Y - 4), (X + 14, Y + 11)], fill=(142, 88, 60, 235), outline=T)
        dr.line([(X - 14, Y - 4), (X + 14, Y - 4)], fill=T, width=2)
    elif "torre" in m:
        dr.rectangle([X - 8, Y - 13, X + 8, Y + 10], fill=(120, 100, 82, 240), outline=T, width=2)
    elif "mur" in m or "parede" in m:
        dr.rectangle([X - 9, Y - 5, X + 9, Y + 5], fill=(112, 92, 74, 235), outline=T)
im = im.filter(ImageFilter.GaussianBlur(.7))


def folha(img, lado, dentro, fora):
    v = np.asarray(img.resize((lado, lado), Image.LANCZOS)).astype(float)
    yy, xx = np.indices((lado, lado))
    r = np.maximum(abs(xx - lado / 2), abs(yy - lado / 2)) / (lado / 2)
    return v * (1 - .44 * np.clip((r - dentro) / (fora - dentro), 0, 1) ** 2)[..., None]


Image.fromarray(folha(im, S, .86, 1.0).clip(0, 255).astype("uint8")).save(os.path.join(RAIZ, "assets", "ui", "mapa_canto.webp"), quality=86, method=6)


# ---- letras e desenhos da folha grande
def fonte(t, peso=400):
    f = ImageFont.truetype(os.path.join(RAIZ, "mundo_vfx", "fontes", "GrenzeGotisch.ttf"), t)
    f.set_variation_by_axes([peso])
    return f


def letreiro(texto, x, z, tam, espaco=.35, curva=0., giro=0., forca=.72, cor=(50, 31, 19)):
    """Letras soltas ao longo de um arco. curva: graus que a frase dobra. Por baixo, o papel raspado."""
    f = fonte(tam)
    larg = [f.getlength(q) + tam * espaco for q in texto]
    total = sum(larg)
    X, Y = px(x, z)
    s = -total / 2
    for q, w in zip(texto, larg):
        m = s + w / 2
        g = math.radians(giro) + (math.radians(curva) * m / total if curva else 0)
        if curva:
            raio = total / math.radians(curva)
            dx, dy = raio * math.sin(math.radians(curva) * m / total), raio * (1 - math.cos(math.radians(curva) * m / total))
        else:
            dx, dy = m, 0
        kx, ky = math.cos(math.radians(giro)), math.sin(math.radians(giro))
        pos = (X + dx * kx - dy * ky, Y + dx * ky + dy * kx)
        t = Image.new("L", (tam * 3, tam * 3), 0)
        ImageDraw.Draw(t).text((tam * 1.5, tam * 1.9), q, font=f, fill=int(255 * forca), anchor="ms")
        t = t.rotate(-math.degrees(g), Image.BICUBIC)
        halo = t.filter(ImageFilter.GaussianBlur(tam * .16)).point(lambda v: min(int(v * 1.5), 190))
        im.paste(Image.new("RGB", t.size, papel_em(X, Y)), (int(pos[0] - tam * 1.5), int(pos[1] - tam * 1.5)), halo)
        im.paste(Image.new("RGB", t.size, cor), (int(pos[0] - tam * 1.5), int(pos[1] - tam * 1.5)), t)
        s += w


def papel_em(X, Y):
    q = 60
    v = np.asarray(im.crop((int(X) - q, int(Y) - q, int(X) + q, int(Y) + q)), float).reshape(-1, 3)
    return tuple(int(i) for i in np.percentile(v, 72, axis=0))


def carimbo(tracos, x, z, tam, forca=.8, cor=(50, 31, 19)):
    t = Image.fromarray(tinta.desenha(tracos, rng, tam)).point(lambda v: int(v * forca))
    X, Y = px(x, z)
    im.paste(Image.new("RGB", t.size, cor), (int(X - tam / 2), int(Y - tam / 2)), t)


letreiro("Mata do Breu", -378, -6, 80, .26, -24, -76)
letreiro("Serra do Alcaide", -335, -420, 72, .22, 16, -4)
letreiro("Terra de Cinza", 330, -412, 72, .24, 12, 3)
letreiro("Campos do Moinho", 345, -92, 70, .24, 24, 62)
letreiro("O Paul", 112, 352, 74, .5, 0, 0)
letreiro("Mar dos Afogados", -190, 452, 70, .36, -12, 2)
letreiro("Ribeira Velha", -205, -205, 44, .16, 8, 84)
C, LR, F = tinta.C, tinta.L, tinta.F
lombo = lambda x, r, y: [("curvo", tinta.arco(x, y, r, 180, 360, 16, r * 1.35), 1.0), ("curvo", tinta.arco(x, y, r * .52, 180, 360, 12, r * .80), .7)]
serpente = [*lombo(-17, 5, 9), *lombo(-5.5, 6, 9), C((3, 9), (5, 0), (8, -9), (14, -14), (20, -12), (23, -8)), C((9, 9), (10, 2), (12, -6), (16, -8), (23, -8)), C((16, -8), (19, -5), (22, -5), w=.7),
            F((17.5, -11.6), (19, -10.8), (17.6, -10)), C((12, -14), (10, -18), (12, -21), w=.7), C((14, -14.5), (14, -19), (17, -21), w=.7), C((-24, 10), (-21, 3), (-25, -2), (-20, -1), w=.8),
            C((-25, 11), (-12, 13), (0, 11), (12, 13), (24, 11), w=.6), C((-18, 16), (-6, 18), (6, 16), (18, 18), w=.5)]
carimbo(serpente, -392, 392, 300, .66)
carimbo(tinta.ICONES["nau"], 158, 440, 190, .6)
# rosa dos ventos
RX, RY = px(384, 396)
rosa = Image.new("L", (700, 700), 0)
q = ImageDraw.Draw(rosa)
for r, w in ((236, 4), (222, 2), (120, 2), (40, 3)):
    q.ellipse([350 - r, 350 - r, 350 + r, 350 + r], outline=215, width=w)
for i in range(72):
    t = math.radians(i * 5)
    q.line([(350 + math.sin(t) * 222, 350 - math.cos(t) * 222), (350 + math.sin(t) * (208 if i % 2 else 198), 350 - math.cos(t) * (208 if i % 2 else 198))], fill=200, width=2)
for passo, comp, larg in ((45, 150, 30), (0, 208, 44)):
    for k in range(4):
        t = math.radians(k * 90 + passo)
        p = lambda r, o: (350 + math.sin(t + o) * r, 350 - math.cos(t + o) * r)
        q.polygon([p(comp, 0), p(larg * 1.25, math.pi / 4), (350, 350)], fill=228)
        q.polygon([p(comp, 0), p(larg * 1.25, -math.pi / 4), (350, 350)], fill=40, outline=228)
        q.line([p(comp, 0), p(larg * 1.25, -math.pi / 4), (350, 350), p(comp, 0)], fill=228, width=4)
q.text((350, 106), "N", font=fonte(104, 600), fill=235, anchor="ms")
rosa = rosa.resize((440, 440), Image.LANCZOS).point(lambda v: int(v * .78))
im.paste(Image.new("RGB", rosa.size, (50, 31, 19)), (int(RX - 220), int(RY - 220)), rosa)

# ---- bordas rasgadas e queimadas
v = folha(im, SAIDA, .84, 1.04)
yy, xx = np.indices((SAIDA, SAIDA)).astype(float)
b = np.minimum(np.minimum(xx, SAIDA - 1 - xx), np.minimum(yy, SAIDA - 1 - yy))
dentro = b - (12 + 3.6 * ruido(26, SAIDA) + 2.2 * ruido(7, SAIDA) + 1.0 * ruido(1.6, SAIDA))
v *= (.24 + .76 * tinta.suave(-3, 15, dentro + 3.5 * ruido(12, SAIDA)))[..., None]
alfa = tinta.suave(-.8, 1.2, dentro) * 255
Image.fromarray(np.dstack([v.clip(0, 255), alfa]).astype("uint8"), "RGBA").save(os.path.join(RAIZ, "assets", "ui", "pergaminho.webp"), quality=88, method=6)
print("mapa feito", [os.path.getsize(os.path.join(RAIZ, "assets", "ui", f)) // 1024 for f in ("mapa_canto.webp", "pergaminho.webp")], "KB")
