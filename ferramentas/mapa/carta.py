"""Pinta o mapa do jogo como uma carta de aventura, a partir do relevo final: aguarela por terra, relevo sombreado,
desenhos a tinta e nomes. Norte em cima.

Escreve assets/ui/mapa_canto.webp (limpo, para o minimapa) e assets/ui/pergaminho.webp (a folha inteira, com nomes,
rosa dos ventos e bordas rasgadas). Os lugares desenham-se no jogo, conforme se descobrem.
"""
import math, os
from monta0 import *
from PIL import ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd
sys.path.insert(0, REPO + "ferramentas")
import ui_tinta as tinta

RAIZ = REPO; D = pickle.load(open(S + "b.pkl", "rb")); C2 = pickle.load(open(S + "c.pkl", "rb"))
N, G = 1025, 2048; LADO = 4096.; K = G / LADO
TINTA = np.array([58, 38, 30.]); T = (58, 38, 30, 215); rng = np.random.default_rng(11)
ampl = lambda a, o=1: nd.zoom(a.astype(np.float32), G / N, order=o)[:G, :G]
px = lambda x, z: ((X0 + LADO - x) * K, (Z0 + LADO - z) * K)
gz, gx_ = np.mgrid[0:N, 0:N] * 4.; q_ = np.hypot((gx_ + X0 + 320) / 106, (gz + Z0 + 192) / 118) # a ilha de chegada é moldada no jogo
alt_ = np.maximum(D["H"], 9 * (1 - ss(.8, 1.05, q_)) - 1.5 * (q_ < 1.1) - 7 * (q_ >= 1.1))[::-1, ::-1]
H = ampl(alt_); B = C2["BIO"][::-1, ::-1]; nomes = C2["NOMES"]
# cor de aguarela, desenho que a enche, quantos
TERRAS = {
    "breu": ((72, 122, 92), "pinho", 150), "m_neve": ((226, 232, 236), "pico", 26), "m_brasa": ((150, 84, 58), "tronco", 60), "m_lumes": ((86, 168, 160), "cogumelo", 60),
    "m_reis": ((212, 184, 98), "campa", 60), "m_roxo": ((164, 128, 188), "flor", 170), "m_papoila": ((196, 176, 90), "papoila", 170), "m_azul": ((74, 142, 158), "arvore", 110),
    "m_lua": ((134, 186, 160), "colina", 40), "m_outono": ((214, 146, 66), "arvore", 110), "arcos": ((184, 194, 116), "arvore", 90), "ossario": ((220, 184, 116), "duna", 70),
    "olhos": ((188, 92, 72), "olho", 34), "penedia": ((200, 122, 70), "mesa", 40), "sorvedouro": ((136, 110, 176), "tronco", 60), "laminas": ((152, 164, 116), "lasca", 60),
    "cascatas": ((104, 172, 104), "arvore", 90), "fontes": ((164, 196, 102), "flor", 120), "pontes": ((150, 162, 124), "colina", 30), "prumo": ((120, 156, 178), "mesa", 44),
    "geada": ((224, 232, 240), "pico", 34), "ilhas": ((96, 186, 164), "ilha", 16), "bruma": ((130, 154, 138), "pico", 22), "miolo": ((168, 184, 92), "arvore", 60),
    "cidade": ((196, 176, 122), "", 0), "costa": ((196, 200, 124), "arvore", 60), "portagem": ((178, 194, 98), "arvore", 90), "paul": ((112, 142, 98), "pinho", 60),
    "lancas": ((186, 170, 110), "lasca", 60), "cinza": ((170, 162, 150), "campa", 44), "lagoa": ((120, 142, 120), "tronco", 14), "serra": ((166, 156, 130), "pico", 34),
    "ermo": ((168, 160, 158), "tronco", 60), "marca": ((158, 172, 130), "colina", 30)}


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
wx, wy = ruido(26) * 3.2 + ruido(7) * 1., ruido(30) * 3.2 + ruido(8) * 1.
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
mar = agua
grande, _ = nd.label(mar); maior = grande == np.argmax(np.bincount(grande[mar])) if mar.any() else mar
c = mistura(c, nd.gaussian_filter(agua * 1., .8), [92, 158, 170], .86)
d = nd.distance_transform_edt(agua)
c = mistura(c, np.clip(d / 90, 0, 1) * agua, [44, 98, 126], .55)
for q, r in enumerate((6, 13, 22)):
    c = mistura(c, np.exp(-((d - r - 1.5 * ruido(12)) / 1.1) ** 2) * agua * maior, [236, 244, 236], .5 - .12 * q)
c = mistura(c, np.clip(1 - np.abs(d - .9) / 1.5, 0, 1) * agua, TINTA, .8)
# rios, estradas (fita clara com beira a tinta) e pontes
def fita(linhas, larg):
    m = Image.new("L", (G * 2, G * 2), 0); d_ = ImageDraw.Draw(m)
    for l, w in linhas:
        d_.line([(a * 2, b * 2) for a, b in (px(*p[:2]) for p in np.asarray(l, float))], fill=255, width=int((w + larg) * 2), joint="curve")
    return np.asarray(m.resize((G, G), Image.LANCZOS)) / 255.


rios = []
for nome, l, nv, lg in D["RIOS"]:
    k = int(np.argmax(nv < -.7)) if (nv < -.7).any() else len(l); rios.append((l[:k + 1], float(np.clip(np.mean(lg) / 4, 2, 6))))
c = mistura(c, fita(rios, 3) * terra, TINTA, .5); c = mistura(c, fita(rios, 0) * terra, [92, 158, 170], .95)
via = fita([(l, 10 if i.startswith("calcada") else 4.5) for i, l, y, p in D["TR"]] + [([(-320, -88), (-320, 64), (-324, 120)], 4.5)], 0)
c = mistura(c, fita([(l, 10 if i.startswith("calcada") else 4.5) for i, l, y, p in D["TR"]] + [([(-320, -88), (-320, 64), (-324, 120)], 4.5)], 4), TINTA, .62)
c = mistura(c, via, [240, 218, 168], .95)
c = mistura(c, fita([(p["v"], 3.4) for p in D["PON"] if "calcada" not in p], 0), [126, 84, 58], .85)

im = Image.fromarray(np.clip(c, 0, 255).astype("uint8"))
dr = ImageDraw.Draw(im, "RGBA")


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


R = json.load(open(S + "mundo.json"))["regioes"]
for id_, x, z, tam, curva, giro in [("arcos", -1180, 110, 46, 10, 0), ("ossario", -1850, 800, 36, -10, 0), ("olhos", -1400, 2330, 42, 8, 0), ("penedia", -1790, 1800, 42, 10, 0), ("sorvedouro", -1830, 2610, 32, 8, 0),
        ("laminas", -760, 2560, 40, 0, 0), ("cascatas", -90, 2290, 34, 6, 0), ("fontes", 330, 2060, 34, 8, 0), ("pontes", 60, 2560, 32, 4, 0), ("prumo", -1010, 3000, 36, -8, 0), ("geada", -330, 3330, 50, 8, 0),
        ("ilhas", -1790, 3370, 36, 10, 0), ("bruma", 1290, 3010, 36, 8, 0), ("breu", 1290, 560, 50, 8, 0), ("neve", 560, 3230, 42, -6, 0), ("brasa", -1560, 1240, 42, 0, 0), ("lumes", -1400, 560, 34, 6, 0),
        ("reis", -1010, 1330, 40, 0, 0), ("roxo", 1420, 1330, 46, 8, 0), ("papoila", 660, 1330, 34, 0, 0), ("azul", 960, 1700, 38, 6, 0), ("lua", 860, 2360, 34, 6, 0), ("outono", 1370, 2170, 27, 0, 0),
        ("costa", 740, 200, 44, 8, 0), ("paul", 480, 800, 34, 0, 0), ("lancas", -830, 820, 38, 0, 0), ("lagoa", -260, 1290, 60, -10, 0), ("serra", 960, 2790, 40, 0, 0), ("ermo", -880, 2090, 40, 6, 0)]:
    letreiro(R[id_], x, z, tam, .12, curva, giro)
letreiro("Mar dos Afogados", 560, -310, 58, .3, 0, 0)


def carimbo(tracos, x, z, tam, forca=.85, cor=(24, 52, 70)):
    t = Image.fromarray(tinta.desenha(tracos, rng, tam)).point(lambda v: int(v * forca)); X, Y = px(x, z)
    im.paste(Image.new("RGB", t.size, cor), (int(X - tam / 2), int(Y - tam / 2)), t)


carimbo(tinta.ICONES["nau"], -1500, -250, 130)
rosa = Image.new("L", (700, 700), 0); q = ImageDraw.Draw(rosa)
for r, w in ((236, 5), (120, 3), (40, 4)):
    q.ellipse([350 - r, 350 - r, 350 + r, 350 + r], outline=235, width=w)
for passo, comp, larg in ((45, 150, 30), (0, 208, 44)):
    for k in range(4):
        t = math.radians(k * 90 + passo); p = lambda r, o: (350 + math.sin(t + o) * r, 350 - math.cos(t + o) * r)
        q.polygon([p(comp, 0), p(larg * 1.25, math.pi / 4), (350, 350)], fill=245); q.polygon([p(comp, 0), p(larg * 1.25, -math.pi / 4), (350, 350)], fill=60, outline=245)
q.text((350, 100), "N", font=fonte(110, 700), fill=250, anchor="ms")
rosa = rosa.resize((210, 210), Image.LANCZOS); X, Y = px(1500, -200)
im.paste(Image.new("RGB", (330, 330), (236, 220, 180)), (int(X - 165), int(Y - 165)), Image.fromarray((np.clip(1.25 - np.hypot(*(np.indices((330, 330)) - 165)) / 132, 0, .7) * 255).astype("uint8")))
im.paste(Image.new("RGB", rosa.size, (52, 30, 26)), (int(X - 105), int(Y - 105)), rosa)

# ---- bordas rasgadas e queimadas
v = np.asarray(im).astype(float); yy, xx = np.indices((G, G)).astype(float)
r = np.maximum(abs(xx - G / 2), abs(yy - G / 2)) / (G / 2); v *= (1 - .34 * np.clip((r - .88) / .2, 0, 1) ** 2)[..., None]
b = np.minimum(np.minimum(xx, G - 1 - xx), np.minimum(yy, G - 1 - yy))
dentro = b - (16 + 5 * ruido(38) + 3 * ruido(10) + 1.2 * ruido(1.8))
v *= (.24 + .76 * tinta.suave(-4, 22, dentro + 4 * ruido(18)))[..., None]
Image.fromarray(np.dstack([v.clip(0, 255), tinta.suave(-1, 1.6, dentro) * 255]).astype("uint8"), "RGBA").save(os.path.join(RAIZ, "assets", "ui", "pergaminho.webp"), quality=86, method=6)
print("mapa feito", [os.path.getsize(os.path.join(RAIZ, "assets", "ui", f)) // 1024 for f in ("mapa_canto.webp", "pergaminho.webp")], "KB")
