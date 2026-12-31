"""Monta o trailer: cortes, passagens, cor e letras. python3 ferramentas/trailer/monta.py QUADROS saida.mp4 [som.wav] [largura]
QUADROS é a pasta com PLANO_0000.jpg…, feita por ferramentas/testes/cenas/trailer.gd."""
import glob, os, subprocess, sys
from functools import lru_cache
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from roteiro import FPS, PLANOS, inicios

PASTA, SAIDA = sys.argv[1], sys.argv[2]
SOM = sys.argv[3] if len(sys.argv) > 3 and sys.argv[3] != "-" else None
W = int(sys.argv[4]) if len(sys.argv) > 4 else 1920
H = round(W * 888 / 1920 / 2) * 2
E = W / 1920
FONTES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../mundo_vfx/fontes/")
INI, TOTAL = inicios()
N = round(TOTAL * FPS)
ORDEM = [(n, round(INI[n] * FPS), round((INI[n] + d) * FPS), p, l) for n, d, p, l in PLANOS]
MEIO = {"varre_e": 6, "varre_d": 6, "varre_c": 6, "mergulho": 6, "tinta": 8}


@lru_cache(None)
def ficheiros(n):
    return sorted(glob.glob(f"{PASTA}/{n}_[0-9]*.jpg"))


@lru_cache(6)
def quadro(n, i):
    f = ficheiros(n)
    if n == "vazio" or not f:
        return np.zeros((H, W, 3), np.float32)
    im = Image.open(f[min(max(i, 0), len(f) - 1)]).convert("RGB")
    if im.size != (W, H):
        im = im.resize((W, H), Image.LANCZOS)
    return np.asarray(im, np.float32) / 255


# ---------- Passagens ----------

def corre(x, eixo, anda, rasto):
    """A imagem foge para o lado, espelhada nas beiras, com o rasto do movimento."""
    n = x.shape[eixo]; r = max(int(rasto * n), 1)
    onde = np.arange(-(r // 2) - 1, n + r - r // 2) + int(anda * n)
    m = np.mod(onde, 2 * n); m = np.where(m >= n, 2 * n - 1 - m, m)
    y = np.cumsum(np.take(x, m, axis=eixo), axis=eixo, dtype=np.float64)
    a = np.take(y, np.arange(r, n + r), axis=eixo); b = np.take(y, np.arange(0, n), axis=eixo)
    return ((a - b) / r).astype(np.float32)


def funil(x, perto, rasto, voltas=26):
    """Mergulho: aproxima com o rasto a abrir do meio."""
    im = Image.fromarray((np.clip(x, 0, 1) * 255).astype(np.uint8)); s = np.zeros_like(x)
    for k in range(voltas):
        z = perto * (1 + rasto * k / (voltas - 1)); w, h = W / z, H / z
        s += np.asarray(im.resize((W, H), Image.BILINEAR, ((W - w) / 2, (H - h) / 2, (W + w) / 2, (H + h) / 2)), np.float32)
    return s / (255 * voltas)


@lru_cache(8)
def mancha(sem):
    """Campo de tinta: por onde ela chega primeiro."""
    g = np.random.default_rng(sem); s = np.zeros((H, W), np.float32)
    for o, a in ((3, 1.0), (7, .5), (17, .25), (41, .12), (110, .05)):
        s += a * np.asarray(Image.fromarray(g.random((max(o // 2, 2), o)).astype(np.float32)).resize((W, H), Image.BICUBIC))
    x = np.linspace(0, 1, W, dtype=np.float32)[None, :]; s = (s - s.min()) / (s.max() - s.min()) * .62 + x * .38
    return s


def passa(f, k):
    """Quadro f do filme, dentro do plano k, com a passagem de cada ponta."""
    n, a, b, sai, _ = ORDEM[k]
    entra = ORDEM[k - 1][3] if k else "abre"
    x = quadro(n, f - a)
    m = MEIO.get(sai, 0)
    if m and b - f <= m:
        q = 1 - (b - f - .5) / m # 0 a 1 até ao corte
        if sai == "tinta":
            return tinta(x, quadro(ORDEM[k + 1][0], 0), .5 * q, k)
        if sai == "mergulho":
            x = funil(x, 1 + 1.1 * q ** 2.6, .55 * q ** 2)
        else:
            d = {"varre_e": (1, 1), "varre_d": (1, -1), "varre_c": (0, -1)}[sai]
            x = corre(x, d[0], d[1] * .55 * q ** 2.6, .42 * q ** 2)
    m = MEIO.get(entra, 0)
    if m and f - a < m:
        q = 1 - (f - a + .5) / m
        if entra == "tinta":
            return tinta(quadro(ORDEM[k - 1][0], 10 ** 6), x, 1 - .5 * q, k - 1)
        if entra == "mergulho":
            x = funil(x, 1 + .35 * q ** 2.6, .4 * q ** 2)
        else:
            d = {"varre_e": (1, 1), "varre_d": (1, -1), "varre_c": (0, -1)}[entra]
            x = corre(x, d[0], -d[1] * .55 * q ** 2.6, .42 * q ** 2)
    if entra == "funde" and f - a < 12:
        q = (f - a + 1) / 13; q = q * q * (3 - 2 * q)
        y = quadro(ORDEM[k - 1][0], ORDEM[k - 1][2] - ORDEM[k - 1][1] + f - a)
        x = np.sqrt(y ** 2 * (1 - q) + x ** 2 * q)
    if entra == "clarao" and f - a < 5: # um lampejo quente, sem estourar
        q = (1 - (f - a) / 5) ** 2 * .42
        x = x + (np.array([1.0, .93, .80], np.float32) - x) * q
    if entra == "abre" and f < 40:
        x = x * (f / 40) ** 1.6
    if sai == "preto":
        x = x * min((b - f - 1) / 14, 1.0) ** 1.3
    return x


def tinta(de, para, q, sem):
    s = mancha(sem); c = q * 1.16 - .08
    k = np.clip((c - s) / .022 + .5, 0, 1)[..., None]
    beira = np.exp(-((s - c - .018) / .030) ** 2)[..., None] # a orla molhada, quase preta
    return (de * (1 - k) + para * k) * (1 - .92 * beira) + np.array([.03, .03, .055], np.float32) * .92 * beira


# ---------- Cor ----------

yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
VINHETA = (1 - .20 * np.clip(((xx / W - .5) ** 2 * 2.0 + (yy / H - .5) ** 2 * 2.2), 0, 1) ** 1.1)[..., None]
_x = np.linspace(0, 1, 1024)
CURVA = np.interp(_x, (0, .06, .25, .5, .75, .92, 1), (0, .038, .218, .525, .80, .945, .99)).astype(np.float32)


def cor(x):
    x = CURVA[np.clip(x * 1023, 0, 1023).astype(np.int32)]
    l = (x @ np.array([.3, .59, .11], np.float32))[..., None]
    x = l + (x - l) * .94
    frio = np.array([-.012, .002, .020], np.float32); quente = np.array([.018, .004, -.014], np.float32)
    x = x + frio * (1 - l) ** 2 + quente * l ** 2
    return x * VINHETA


# ---------- Letras ----------

@lru_cache(None)
def fonte(qual, t):
    return ImageFont.truetype(FONTES + qual, max(int(t * E), 6))


@lru_cache(None)
def letras(texto, qual, t, espaco=0.0):
    """Máscara do texto e o seu tamanho."""
    f = fonte(qual, t); ws = [f.getlength(c) + espaco * E for c in texto]
    if espaco == 0: ws = [f.getlength(texto)]
    w = int(sum(ws) + 40 * E); h = int(t * 1.7 * E); im = Image.new("L", (w, h)); d = ImageDraw.Draw(im); x = 20 * E
    if espaco == 0: d.text((x, h * .16), texto, font=f, fill=255)
    else:
        for c, q in zip(texto, ws): d.text((x, h * .16), c, font=f, fill=255); x += q
    return im


def cola(x, m, px, py, tom, forca, sombra=.55):
    px, py = int(px), int(py); a = np.asarray(m, np.float32) / 255
    r = np.asarray(m.filter(ImageFilter.GaussianBlur(9 * E)), np.float32) / 255
    h, w = a.shape; x0, y0 = max(px, 0), max(py, 0); x1, y1 = min(px + w, W), min(py + h, H)
    if x1 <= x0 or y1 <= y0: return
    s = np.s_[y0 - py:y1 - py, x0 - px:x1 - px]; z = x[y0:y1, x0:x1]
    z *= 1 - np.clip(r[s] * 1.7, 0, 1)[..., None] * sombra * forca
    z += (np.array(tom, np.float32) - z) * a[s][..., None] * forca


OSSO = (.93, .88, .77)


def vai(t, a, b, entra=.35, sai=.3):
    k = min(max((t - a) / entra, 0), 1) * min(max((b - t) / sai, 0), 1)
    return k * k * (3 - 2 * k)


def letreiro(x, f, k):
    n, a, b, _, l = ORDEM[k]; t = f / FPS
    if l: # nome da terra ou do dono dela, em baixo à esquerda, com um risco que cresce
        q = (f - a) / FPS; d = (b - a) / FPS; v = vai(q, .16, d - .10, .28, .16)
        if v > 0:
            m = letras(l, "GrenzeGotisch.ttf", 74); cola(x, m, 92 * E - (1 - min(q / .5, 1)) ** 3 * 26 * E, H - 190 * E, OSSO, v)
            c = int(min(max((q - .1) / .5, 0), 1) ** .6 * 210 * E); y = int(H - 68 * E); e = max(int(2.5 * E), 1)
            x[y:y + e, int(112 * E):int(112 * E) + c] = x[y:y + e, int(112 * E):int(112 * E) + c] * (1 - v * .9) + np.array((.80, .56, .30), np.float32) * v * .9
    for a, b, l in ((1.5, 4.7, "O mar devolve quem ainda tem caminho."),):
        v = vai(t, a, b, .8, .6)
        if v > 0: m = letras(l, "GrenzeGotisch.ttf", 66, 2); cola(x, m, (W - m.width) / 2, H * .74, OSSO, v)


def titulo(x, f, a):
    """O nome aparece como tinta a correr, com um brilho que passa uma vez."""
    q = (f - a) / FPS; x *= .30 + .22 * min(q / 1.5, 1)
    m = letras("A Calçada dos Afogados", "GrenzeGotisch.ttf", 190); w, h = m.size; px, py = int((W - w) / 2), int(H * .29)
    s = mancha(99)[:h, :w] if w <= W and h <= H else None
    s = np.asarray(Image.fromarray(mancha(99)).resize((w, h)), np.float32); c = min(q / 1.0, 1) ** .7 * 1.2
    k = np.clip((c - s) / .10, 0, 1); z = Image.fromarray((np.asarray(m, np.float32) * k).astype(np.uint8))
    fim = min(max((4.5 - q) / .7, 0), 1)
    halo = np.asarray(z.filter(ImageFilter.GaussianBlur(26 * E)), np.float32)[..., None] / 255 * np.array([.55, .30, .12], np.float32) * .55
    x[py:py + h, px:px + w] += halo
    cola(x, z, px, py, (.95, .89, .76), 1.0, .5)
    p = np.arange(w, dtype=np.float32) / w; b = np.exp(-((p - (q - 1.0) / 1.1) / .06) ** 2)[None, :, None] * np.asarray(z, np.float32)[..., None] / 255
    x[py:py + h, px:px + w] += b * np.array([.10, .10, .09], np.float32)
    v = vai(q, 1.3, 9, .6); r = letras("Filmado dentro do jogo", "AlegreyaSans-Medium.ttf", 44, 5); cola(x, r, (W - r.width) / 2, H * .29 + 330 * E, (.80, .77, .70), v * .95, .3)
    c = int(min(max((q - .7) / .9, 0), 1) ** .6 * 330 * E); y = int(H * .29 + 308 * E)
    x[y:y + max(int(3 * E), 1), W // 2 - c:W // 2 + c] = np.array([.80, .56, .30], np.float32)
    x *= fim


def faz(f):
    k = next(i for i, o in enumerate(ORDEM) if o[1] <= f < o[2])
    x = cor(passa(f, k)).copy()
    if ORDEM[k][0] == "fecho": titulo(x, f, ORDEM[k][1])
    else: letreiro(x, f, k)
    g = np.random.default_rng(f).normal(0, .0035, (H, W, 1)).astype(np.float32) # só o bastante para o céu não fazer degraus
    return (np.clip(x + g, 0, 1) * 255 + .5).astype(np.uint8)


if __name__ == "__main__":
    so = os.environ.get("SO") # SO=30,60,90: guarda só esses quadros em SAIDA_*.jpg
    if so:
        for f in map(int, so.split(",")): Image.fromarray(faz(f)).save(f"{SAIDA}_{f:04d}.jpg", quality=92)
        sys.exit()
    c = ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-"]
    if SOM: c += ["-i", SOM, "-c:a", "aac", "-b:a", "192k", "-shortest"]
    c += ["-vf", "scale=out_color_matrix=bt709:out_range=tv", "-c:v", "libx264", "-preset", os.environ.get("PRESET", "medium"), "-crf", os.environ.get("CRF", "19"), "-maxrate", "16M", "-bufsize", "24M",
          "-pix_fmt", "yuv420p", "-profile:v", "high", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-movflags", "+faststart", SAIDA]
    p = subprocess.Popen(c, stdin=subprocess.PIPE)
    with Pool(int(os.environ.get("NUCLEOS", "4"))) as g:
        for q in g.imap(faz, range(N), 8): p.stdin.write(q.tobytes())
    p.stdin.close(); sys.exit(p.wait())
