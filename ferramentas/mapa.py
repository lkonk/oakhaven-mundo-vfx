#!/usr/bin/env python3
"""Pinta o mapa do mundo de 6 km como uma carta de aventura: aguarela por terra, relevo sombreado, desenhos a tinta e nomes.

    python3 ferramentas/mapa.py SAI      (a pasta que ferramentas/web/exporta.js escreveu)

Escreve assets/ui/mapa_canto.webp (limpo, para o minimapa) e assets/ui/pergaminho.webp (a folha inteira, com nomes,
rosa dos ventos e bordas rasgadas). Os lugares desenham-se no jogo, conforme se descobrem.
"""
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ui_tinta as tinta

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SAI = sys.argv[1]
X0, Z0, LADO, N, G = -3072, -662, 6144, 1537, 2048
K = G / LADO
TINTA = np.array([58, 38, 30.])
T = (58, 38, 30, 215)
rng = np.random.default_rng(7)
le = lambda f, t: np.fromfile(os.path.join(SAI, f), t).reshape(N, N)
ampl = lambda a, o=1: nd.zoom(a.astype(np.float32), G / N, order=o)[:G, :G]
H, V, B = ampl(le("alt.f32", "<f4")), le("via.f32", "<f4"), le("bio.u8", "u1")
nomes = json.load(open(os.path.join(SAI, "bio.json")))["nomes"]
# cor de aguarela, desenho que a enche, quantos
TERRAS = {
    "miolo": ((168, 184, 92), "arvore", 60), "cidade": ((196, 176, 122), "", 0), "breu": ((72, 122, 92), "pinho", 40), "m_neve": ((226, 232, 236), "pico", 14),
    "m_brasa": ((150, 84, 58), "tronco", 12), "m_lumes": ((86, 168, 160), "cogumelo", 9), "m_reis": ((212, 184, 98), "campa", 9), "m_roxo": ((164, 128, 188), "flor", 60),
    "m_papoila": ((196, 176, 90), "papoila", 90), "m_azul": ((74, 142, 158), "arvore", 90), "m_lua": ((134, 186, 160), "colina", 34), "m_outono": ((214, 146, 66), "arvore", 90),
    "arcos": ((184, 194, 116), "arvore", 150), "ossario": ((220, 184, 116), "duna", 110), "olhos": ((188, 92, 72), "olho", 46), "penedia": ((200, 122, 70), "mesa", 60),
    "sorvedouro": ((136, 110, 176), "tronco", 60), "laminas": ((152, 164, 116), "lasca", 80), "cascatas": ((104, 172, 104), "arvore", 150), "fontes": ((164, 196, 102), "flor", 150),
    "pontes": ((150, 162, 124), "colina", 60), "prumo": ((120, 156, 178), "mesa", 70), "geada": ((224, 232, 240), "pico", 90), "ilhas": ((96, 186, 164), "ilha", 80),
    "bruma": ((130, 154, 138), "pico", 130)}


def ruido(e, s=G):
    p = max(1, int(e // 4))
    r = nd.gaussian_filter(rng.random((s // p, s // p)), e / p, mode="wrap")
    r = nd.zoom(r, s / r.shape[0], order=1)[:s, :s]
    return (r - r.mean()) / r.std()


def mistura(c, m, cor, k):
    m = np.clip(m, 0, 1)[..., None] * k
    return c * (1 - m) + np.array(cor, float) * m


# ---- papel e aguarela: cada terra seca com a borda mais escura
c = np.ones((G, G, 3)) * np.array([226, 208, 168.])
c += (ruido(110) * 7 + ruido(22) * 4 + ruido(1.3) * 2.6)[..., None]
agua = H < -0.75
terra = ~agua
i, j = np.indices((G, G)) * N / G
wx, wy = ruido(26) * 4.5 + ruido(7) * 1.4, ruido(30) * 4.5 + ruido(8) * 1.4
Bg = B[np.clip(i + wy, 0, N - 1).astype(int), np.clip(j + wx, 0, N - 1).astype(int)]
Bg[agua] = 255
lav = np.clip(.78 + .13 * ruido(40) + .09 * ruido(9), .4, 1)
for q, n in enumerate(nomes):
    m = Bg == q
    if not m.any():
        continue
    cor = np.array(TERRAS[n][0], float)
    c = mistura(c, m * lav, cor, .80)
    d = nd.distance_transform_edt(m)
    c = mistura(c, np.exp(-d / 5.) * m, cor * .52, .55)
hs = nd.gaussian_filter(H, 1.6)
gy, gx = np.gradient(hs)
luz = np.clip((-gx - gy) * .62, -1, 1)
c *= 1 + np.where(agua, 0, luz * np.where(luz > 0, .22, .36))[..., None]
c = mistura(c, np.clip(-luz - .35, 0, .6) * terra, [70, 62, 96], .55)  # sombra fria
mar = ampl(le("alt.f32", "<f4") < -0.75) > .5
grande, _ = nd.label(mar); maior = grande == np.argmax(np.bincount(grande[mar])) if mar.any() else mar
c = mistura(c, nd.gaussian_filter(agua * 1., .8), [92, 158, 170], .86)
d = nd.distance_transform_edt(agua)
c = mistura(c, np.clip(d / 90, 0, 1) * agua, [44, 98, 126], .55)
for q, r in enumerate((6, 13, 22)):
    c = mistura(c, np.exp(-((d - r - 1.5 * ruido(12)) / 1.1) ** 2) * agua * maior, [236, 244, 236], .5 - .12 * q)
c = mistura(c, np.clip(1 - np.abs(d - .9) / 1.5, 0, 1) * agua, TINTA, .8)
# estradas: fita clara com beira a tinta
v = ampl(V); via = np.clip(1 - v / 7., 0, 1) * terra
c = mistura(c, np.clip((nd.maximum_filter(via, 5) - .15) * 2.4, 0, 1), TINTA, .42)
c = mistura(c, np.clip(via * 2.2, 0, 1), [240, 218, 168], .92)

im = Image.fromarray(np.clip(c, 0, 255).astype("uint8"))
dr = ImageDraw.Draw(im, "RGBA")
px = lambda x, z: ((x - X0) * K, (z - Z0) * K)


def desenho(q, x, y, t, cor):
    e = tuple(int(a * .66) for a in cor); f = tuple(int(a * .84) for a in cor); cl = tuple(min(255, int(a * 1.16 + 12)) for a in cor)
    P = lambda *p: [(x + a * t, y + b * t) for a, b in p]
    if q == "arvore":
        dr.line(P((0, 2), (0, 8)), fill=T, width=2)
        dr.ellipse([*P((-6, -9))[0], *P((6, 4))[0]], fill=(*f, 245), outline=T); dr.ellipse([*P((-4, -8))[0], *P((2, -2))[0]], fill=(*cl, 200))
    elif q == "pinho":
        dr.polygon(P((-5, 5), (0, -11), (5, 5)), fill=(*e, 245), outline=T); dr.line(P((0, 5), (0, 9)), fill=T, width=2)
    elif q == "pico":
        dr.polygon(P((-13, 8), (-3, -13), (0, -9), (3, -12), (13, 8)), fill=(*f, 250)); dr.polygon(P((-13, 8), (-3, -13), (-1, -3), (-5, 8)), fill=(252, 252, 250, 235))
        dr.line(P((-13, 8), (-3, -13), (0, -9), (3, -12), (13, 8)), fill=T, width=2); dr.line(P((3, -12), (5, -3), (3, 3)), fill=T, width=1)
    elif q == "mesa":
        dr.polygon(P((-10, 7), (-7, -8), (6, -9), (10, 7)), fill=(*f, 250)); dr.polygon(P((-7, -8), (6, -9), (7, -5), (-7, -4)), fill=(*cl, 250))
        dr.line(P((-10, 7), (-7, -8), (6, -9), (10, 7)), fill=T, width=2); dr.line(P((-2, -3), (-3, 6)), fill=T); dr.line(P((3, -4), (4, 5)), fill=T)
    elif q == "colina":
        dr.chord([*P((-12, -8))[0], *P((12, 14))[0]], 180, 360, fill=(*f, 235)); dr.arc([*P((-12, -8))[0], *P((12, 14))[0]], 180, 360, fill=T, width=2); dr.arc([*P((-8, -4))[0], *P((4, 10))[0]], 200, 280, fill=(*cl, 220), width=2)
    elif q == "duna":
        dr.arc([*P((-14, -4))[0], *P((6, 10))[0]], 190, 350, fill=T, width=2); dr.arc([*P((0, -1))[0], *P((16, 10))[0]], 190, 330, fill=(*e, 220), width=2)
    elif q in ("flor", "papoila"):
        k = (206, 62, 44) if q == "papoila" else (232, 190, 226) if cor[2] < 150 else (206, 156, 230)
        for a, b in ((-4, 0), (2, -4), (4, 3)):
            dr.ellipse([x + a * t - 2.2, y + b * t - 2.2, x + a * t + 2.2, y + b * t + 2.2], fill=(*k, 245), outline=(*e, 200))
    elif q == "tronco":
        dr.line(P((0, 7), (0, -4), (-5, -10)), fill=T, width=2); dr.line(P((0, -2), (5, -9)), fill=T, width=2)
    elif q == "cogumelo":
        dr.line(P((0, 7), (0, -3)), fill=(236, 230, 206, 255), width=4); dr.pieslice([*P((-8, -11))[0], *P((8, 6))[0]], 180, 360, fill=(110, 226, 206, 250), outline=T)
    elif q == "campa":
        dr.rectangle([*P((-4, -7))[0], *P((4, 6))[0]], fill=(*cl, 250), outline=T); dr.line(P((0, -4), (0, 3)), fill=T); dr.line(P((-2, -2), (2, -2)), fill=T)
    elif q == "olho":
        dr.ellipse([*P((-9, -5))[0], *P((9, 5))[0]], fill=(*e, 220), outline=T); dr.ellipse([*P((-3, -4))[0], *P((3, 4))[0]], fill=(250, 214, 150, 250), outline=T)
    elif q == "lasca":
        dr.polygon(P((-3, 8), (2, -14), (6, 8)), fill=(198, 208, 212, 250), outline=T); dr.line(P((2, -14), (2, 8)), fill=T)
    elif q == "ilha":
        dr.polygon(P((-9, -2), (9, -2), (3, 9), (0, 13), (-4, 8)), fill=(150, 130, 112, 250), outline=T); dr.ellipse([*P((-9, -6))[0], *P((9, 1))[0]], fill=(*f, 255), outline=T); dr.ellipse([*P((-3, -13))[0], *P((4, -4))[0]], fill=(*e, 255), outline=T)


perto = nd.maximum_filter(via, 17) > .05
beira = nd.distance_transform_edt(Bg != 255)
postos = np.zeros((G // 8, G // 8), bool)
fila = []
for q, n in enumerate(nomes):
    cor, que, quantos = TERRAS[n]
    ii, jj = np.where((Bg == q) & ~perto & (beira > 9))
    if not que or not len(ii):
        continue
    postas = 0
    for k in rng.permutation(len(ii))[:9000]:
        y, x = ii[k], jj[k]
        r = 2 if que in ("pico", "mesa", "ilha", "duna", "colina", "olho") else 1
        s = postos[max(0, y // 8 - r):y // 8 + r + 1, max(0, x // 8 - r):x // 8 + r + 1]
        if s.any() or min(x, y, G - x, G - y) < 40:
            continue
        postos[y // 8, x // 8] = True
        fila.append((y, x, que, cor)); postas += 1
        if postas >= quantos * 2.2:
            break
for y, x, que, cor in sorted(fila, key=lambda f: f[0]):
    desenho(que, x, y, rng.uniform(.85, 1.25) * (1.15 if que in ("pico", "mesa", "ilha") else .9), cor)
im = im.filter(ImageFilter.GaussianBlur(.45))
Image.fromarray(np.asarray(im)).save(os.path.join(RAIZ, "assets", "ui", "mapa_canto.webp"), quality=84, method=6)


# ---- nomes
def fonte(t, peso=500):
    f = ImageFont.truetype(os.path.join(RAIZ, "mundo_vfx", "fontes", "GrenzeGotisch.ttf"), t)
    f.set_variation_by_axes([peso])
    return f


def letreiro(texto, x, z, tam, espaco=.12, curva=0., giro=0.):
    """Letras soltas ao longo de um arco, com uma mancha de papel por baixo."""
    f = fonte(tam); larg = [f.getlength(q) + tam * espaco for q in texto]; total = sum(larg); X, Y = px(x, z); s = -total / 2
    cam = Image.new("L", im.size, 0)
    for q, w in zip(texto, larg):
        m = s + w / 2; g = math.radians(giro); dx, dy = m, 0
        if curva:
            a = math.radians(curva); raio = total / a; dx, dy = raio * math.sin(a * m / total), raio * (1 - math.cos(a * m / total)); g += a * m / total
        kx, ky = math.cos(math.radians(giro)), math.sin(math.radians(giro))
        t = Image.new("L", (tam * 3, tam * 3), 0); ImageDraw.Draw(t).text((tam * 1.5, tam * 1.85), q, font=f, fill=255, anchor="ms")
        t = t.rotate(-math.degrees(g), Image.BICUBIC); p = (int(X + dx * kx - dy * ky - tam * 1.5), int(Y + dx * ky + dy * kx - tam * 1.5))
        cam.paste(255, p, t); s += w
    halo = cam.filter(ImageFilter.GaussianBlur(tam * .13)).point(lambda v: min(int(v * 2.1), 205))
    im.paste(Image.new("RGB", im.size, (244, 230, 194)), (0, 0), halo)
    im.paste(Image.new("RGB", im.size, (52, 30, 26)), (0, 0), cam)


R = json.load(open(os.path.join(RAIZ, "data", "lugares.json")))["regioes"]
for id_, x, z, tam, curva, giro in [("ossario", 2060, 900, 58, -14, 0), ("olhos", -2150, 860, 58, 12, 4), ("penedia", 2130, 2200, 54, 14, 0), ("sorvedouro", -2170, 2430, 54, 16, 0),
        ("laminas", 1290, 2760, 48, 0, 62), ("cascatas", 130, 2210, 46, 10, 0), ("fontes", -1130, 3180, 50, 16, 0), ("pontes", 320, 3790, 48, 10, 0), ("prumo", -2170, 3860, 54, -14, 0),
        ("geada", 30, 4900, 58, 14, 0), ("ilhas", 1980, 4980, 60, 14, 0), ("roxo", 800, 690, 30, 0, 0), ("papoila", -780, 760, 28, 0, 0), ("azul", -710, 1640, 28, 0, 0), ("lua", -5, 1660, 26, 0, 0),
        ("outono", 700, 1690, 22, 0, 0)]:
    letreiro(R[id_], x, z, tam, .12, curva, giro)
letreiro("Costa dos Arcos", 2000, 120, 50, .12, 10, -2); letreiro("Costa dos Arcos", -2000, 90, 50, .12, -8, 6)
letreiro("Esporões da Bruma", -1700, 4730, 56, .12, -16, -14); letreiro("Esporões da Bruma", 2250, 3400, 50, .12, 10, -24)
letreiro("Mar dos Afogados", 0, -520, 64, .3, 0, 0)


def carimbo(tracos, x, z, tam, forca=.85, cor=(24, 52, 70)):
    t = Image.fromarray(tinta.desenha(tracos, rng, tam)).point(lambda v: int(v * forca)); X, Y = px(x, z)
    im.paste(Image.new("RGB", t.size, cor), (int(X - tam / 2), int(Y - tam / 2)), t)


carimbo(tinta.ICONES["nau"], 1420, -480, 150)
rosa = Image.new("L", (700, 700), 0); q = ImageDraw.Draw(rosa)
for r, w in ((236, 5), (120, 3), (40, 4)):
    q.ellipse([350 - r, 350 - r, 350 + r, 350 + r], outline=235, width=w)
for passo, comp, larg in ((45, 150, 30), (0, 208, 44)):
    for k in range(4):
        t = math.radians(k * 90 + passo); p = lambda r, o: (350 + math.sin(t + o) * r, 350 - math.cos(t + o) * r)
        q.polygon([p(comp, 0), p(larg * 1.25, math.pi / 4), (350, 350)], fill=245); q.polygon([p(comp, 0), p(larg * 1.25, -math.pi / 4), (350, 350)], fill=60, outline=245)
q.text((350, 100), "N", font=fonte(110, 700), fill=250, anchor="ms")
rosa = rosa.resize((250, 250), Image.LANCZOS); X, Y = px(-2620, 5000)
im.paste(Image.new("RGB", (330, 330), (236, 220, 180)), (int(X - 165), int(Y - 165)), Image.fromarray((np.clip(1.25 - np.hypot(*(np.indices((330, 330)) - 165)) / 150, 0, .8) * 255).astype("uint8")))
im.paste(Image.new("RGB", rosa.size, (52, 30, 26)), (int(X - 125), int(Y - 125)), rosa)

# ---- bordas rasgadas e queimadas
v = np.asarray(im).astype(float); yy, xx = np.indices((G, G)).astype(float)
r = np.maximum(abs(xx - G / 2), abs(yy - G / 2)) / (G / 2); v *= (1 - .34 * np.clip((r - .88) / .2, 0, 1) ** 2)[..., None]
b = np.minimum(np.minimum(xx, G - 1 - xx), np.minimum(yy, G - 1 - yy))
dentro = b - (16 + 5 * ruido(38) + 3 * ruido(10) + 1.2 * ruido(1.8))
v *= (.24 + .76 * tinta.suave(-4, 22, dentro + 4 * ruido(18)))[..., None]
Image.fromarray(np.dstack([v.clip(0, 255), tinta.suave(-1, 1.6, dentro) * 255]).astype("uint8"), "RGBA").save(os.path.join(RAIZ, "assets", "ui", "pergaminho.webp"), quality=86, method=6)
print("mapa feito", [os.path.getsize(os.path.join(RAIZ, "assets", "ui", f)) // 1024 for f in ("mapa_canto.webp", "pergaminho.webp")], "KB")
