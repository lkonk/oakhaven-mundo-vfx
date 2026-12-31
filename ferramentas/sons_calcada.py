"""Sons e música de A Calçada dos Afogados (numpy + ffmpeg). Correr na raiz: python3 ferramentas/sons_calcada.py [nomes…]"""
import sys, os, subprocess, tempfile, wave
import numpy as np
R = 32000
PASTA = "assets/sons/"
rng = np.random.default_rng(21)
def tt(d): return np.arange(int(R * d)) / R
def ruido(d): return rng.standard_normal(int(R * d))
def passa(x, lo, hi, q=1.0):
    f = np.fft.rfft(x); w = np.fft.rfftfreq(len(x), 1 / R)
    return np.fft.irfft(f / (1 + (w / hi) ** (4 * q)) * (1 - 1 / (1 + (w / max(lo, 1)) ** (4 * q))), len(x))
def env(d, a, k): t = tt(d); return np.minimum(t / a, 1) * np.exp(-t * k)
def modos(d, fs, ks, gs): t = tt(d); return sum(g * np.sin(2 * np.pi * f * t + i) * np.exp(-t * k) for i, (f, k, g) in enumerate(zip(fs, ks, gs)))
def varre(x, f0, f1, n=24):
    o = np.zeros_like(x); h = np.arange(len(x)) / len(x) * (n - 1)
    for i in range(n):
        c = f0 * (f1 / f0) ** (i / (n - 1)); o += passa(x, c * .6, c * 1.6) * np.clip(1 - abs(h - i), 0, 1)
    return o
def nota(n): return 440 * 2 ** ((n - 69) / 12)
def soma(*l):
    o = np.zeros(max(map(len, l)))
    for x in l: o[:len(x)] += x
    return o
def atras(x, s): return np.concatenate([np.zeros(int(R * s)), x])
def serra(f, d, vib=0.003):
    t = tt(d); p = (np.cumsum(f * (1 + vib * np.sin(2 * np.pi * 5.1 * t + rng.random() * 6) * np.minimum(t / .9, 1))) / R + rng.random()) % 1
    return 2 * p - 1
def sino(f, d, k=1.0):
    return modos(d, [f * r for r in (.5, 1, 1.19, 1.5, 2, 2.52, 3.02, 4.1, 5.4)], [k * q for q in (.45, .7, .9, 1.1, 1.3, 2, 2.6, 3.6, 5)], (.55, .8, .6, .3, .55, .25, .22, .14, .08)) + passa(ruido(d), 900, 4000) * env(d, .001, 50) * .25
def corda(n, d, brilho=.5): # corda beliscada: ruído num laço que amacia
    p = int(R / nota(n)); b = passa(ruido(p / R * 1.0 + .001)[:p], 80, 1200 + 5000 * brilho); o = np.zeros(int(R * d)); k = len(o) // p + 1
    F = np.fft.rfft(b); w = np.arange(len(F)); a = np.cos(np.pi * w / p) ** (2.2 - brilho) * .9965
    for i in range(k):
        s = np.fft.irfft(F * a ** i, p); q = o[i * p:(i + 1) * p]; q += s[:len(q)]
    return o / (abs(o).max() + 1e-9) * np.minimum(tt(d) / .002, 1)[:len(o)] * np.clip((d - tt(d)) / .1, 0, 1)
_sala = {}
def sala(d, k, hi):
    if (d, k, hi) not in _sala: _sala[d, k, hi] = passa(rng.standard_normal((int(R * d))) * np.exp(-tt(d) * k), 160, hi)
    return _sala[d, k, hi]
def eco(x, d=.9, g=.3, k=6, hi=3500):
    c = sala(d, k, hi); n = len(x) + len(c); m = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(c, n), n)
    return soma(x, m / (abs(m).max() + 1e-9) * abs(x).max() * g)
def escreve(nome, x, q):
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        with wave.open(f.name, "wb") as w:
            w.setnchannels(1 if x.ndim == 1 else 2); w.setsampwidth(2); w.setframerate(R); w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f.name, "-c:a", "libvorbis", "-q:a", str(q), PASTA + nome + ".ogg"], check=True, stdin=subprocess.DEVNULL)
def curto(nome, x, pico=.7):
    x = x - x.mean(); x = np.tanh(x / abs(x).max() * 1.3); x *= pico / abs(x).max(); f = min(500, len(x) // 4); x[-f:] *= np.linspace(1, 0, f); escreve(nome, x, 4)

# ---------- Música: laços fechados. A cauda e o eco do fim caem sobre o começo ----------
class Laco:
    def __init__(s, d): s.n = int(R * d); s.x = np.zeros((s.n, 2)); s.m = np.zeros((s.n, 2))
    def poe(s, x, t, g=1.0, pan=0.0, rev=.4):
        i = (int(t * R) + np.arange(len(x))) % s.n
        for c, k in ((0, np.cos((pan + 1) * np.pi / 4)), (1, np.sin((pan + 1) * np.pi / 4))):
            np.add.at(s.x[:, c], i, x * g * k); np.add.at(s.m[:, c], i, x * g * k * rev)
    def fecha(s, nome, pico, seg=2.6, hi=2600):
        for c in (0, 1): # eco em círculo: o laço não tem costura
            r = passa(rng.standard_normal(int(R * seg)) * np.exp(-tt(seg) * 2.4), 140, hi); q = np.zeros(s.n); q[:min(len(r), s.n)] = r[:s.n]
            e = np.fft.irfft(np.fft.rfft(s.m[:, c]) * np.fft.rfft(q), s.n); s.x[:, c] += e / (np.sqrt((r ** 2).sum()) + 1e-9) * 1.1
        x = s.x - s.x.mean(0); x = np.tanh(x / abs(x).max() * 1.5); escreve(nome, x / abs(x).max() * pico, 3)
def arco(ns, d, hi=1500, a=1.4, sol=1.8, vozes=3): # cordas de arco
    t = tt(d + sol); e = np.minimum(t / a, 1) ** 1.4 * np.clip((d + sol - t) / sol, 0, 1) ** 1.4
    return sum(passa(sum(serra(nota(n) * (1 + rng.normal() * .002), d + sol) for _ in range(vozes)), nota(n) * .7, hi) for n in ns) * e / (vozes * len(ns)) ** .6
def vozes(ns, d, a=1.2, sol=2.0): # coro sem palavras
    t = tt(d + sol); e = np.minimum(t / a, 1) ** 1.3 * np.clip((d + sol - t) / sol, 0, 1) ** 1.5; o = 0
    for n in ns:
        for _ in range(3):
            y = serra(nota(n) * (1 + rng.normal() * .004), d + sol, .008) + passa(ruido(d + sol), 300, 4000)[:len(t)] * .1
            o = o + sum(passa(y, c * .86, c * 1.16) * k for c, k in ((480, 1.), (920, .5), (2600, .1)))
    return o * e / (3 * len(ns)) ** .5
def tambor(f=56, d=1.3, duro=.5):
    t = tt(d); return np.tanh((np.sin(2 * np.pi * np.cumsum(f * (1 + 1.4 * np.exp(-t * 36))) / R) * np.exp(-t * 4.6) + passa(ruido(d), 90, 800) * np.exp(-t * 20) * duro) * 1.4)

def m_dia(): # ré dórico, 64 s: alaúde sozinho sobre um bordão
    l = Laco(64); b = 1.0
    for i, (g, h) in enumerate([(38, 45), (36, 43), (41, 48), (38, 45)] * 2): l.poe(arco([g, h], 7.2, 700), i * 8, .34, 0, .5)
    fr = [[(0, 62), (1.5, 65), (2, 69), (4, 67), (5, 65), (6, 64)], [(0, 60), (1, 64), (3, 67), (4.5, 65), (6, 60)], [(0, 65), (1, 69), (2, 72), (4, 71), (5.5, 69)], [(0, 62), (2, 57), (3, 60), (4, 62)],
          [(0, 69), (1.5, 67), (2, 65), (4, 64), (6, 65)], [(0, 67), (2, 64), (3, 60), (5, 62)], [(0, 60), (1, 65), (2, 69), (3, 72), (5, 74)], [(0, 74), (2, 69), (3, 65), (4, 62)]]
    for i, f in enumerate(fr):
        for t, n in f: l.poe(corda(n, 3.2, .35), i * 8 + t * b + rng.normal() * .012, .30 * rng.uniform(.8, 1.05), -.2, .55)
        for t, n in ((0, 50), (3.5, 57)): l.poe(corda(n - (2 if i % 4 == 1 else -3 if i % 4 == 2 else 0), 4, .2), i * 8 + t, .24, .25, .5)
    for t, n in ((24, 74), (28, 72), (56, 69), (60, 65)): l.poe(vozes([n - 12], 3), t, .16, .4, 1)
    l.fecha("dia", .5)
def m_tarde(): # o acorde desce meio tom de cada vez
    l = Laco(48)
    for i, a in enumerate([(38, 45, 53, 57), (37, 45, 52, 57), (36, 43, 51, 55), (34, 41, 50, 53), (31, 43, 50, 58), (33, 45, 49, 52)]): l.poe(arco(a, 7.6, 1300), i * 8, .40, 0, .6); l.poe(tambor(48, 2, .2), i * 8, .30); l.poe(tambor(48, 2, .2), i * 8 + 5, .16)
    for t, n in ((2, 69), (5, 68), (10, 67), (14, 64), (18, 63), (22, 60), (26, 62), (30, 65), (34, 62), (37, 58), (42, 57), (45, 61)): l.poe(corda(n, 4, .3), t, .24, rng.uniform(-.5, .5), .7)
    for t in (0, 24): l.poe(sino(147, 7), t, .20, .5, .9)
    l.fecha("tarde", .5)
def m_noite(): # passos ao longe, quase sem melodia
    l = Laco(48)
    for i, a in enumerate([(26, 38), (26, 39), (26, 38), (25, 37)]): l.poe(arco(a, 11, 420, 2.5, 3), i * 12, .55, 0, .4)
    for i in range(16):
        l.poe(tambor(52, 1.4, .35), i * 3, .46, -.1, .5); l.poe(tambor(60, .9, .3), i * 3 + .42, .20, .15, .5)
        if i % 4 == 3: l.poe(tambor(74, .7, .5), i * 3 + 2.0, .22, .4, .6); l.poe(tambor(74, .7, .5), i * 3 + 2.4, .28, .4, .6)
    for t, a in ((6, (62, 63)), (18, (61, 62)), (30, (65, 66)), (42, (61, 64))): l.poe(arco(a, 3.5, 2600, 2.2, 1.6), t, .15, rng.uniform(-.7, .7), .9)
    for t, a in ((12, (50, 57)), (36, (49, 56))): l.poe(vozes(a, 5), t, .26, 0, 1)
    l.fecha("noite", .55)
def m_chefe(): # 120 bpm, 32 s
    l = Laco(32); b = .5
    for c in range(16):
        r = [38, 38, 34, 36][c // 2 % 4] - 12
        for k, (q, g) in enumerate(((0, .6), (1.5, .4), (2, .5), (3, .34), (3.5, .42))): l.poe(tambor(54 if k != 2 else 66, .8, .6), (c * 4 + q) * b, g, (k - 2) * .15, .35)
        for q in range(8): # cordas curtas
            n = r + 24 + [0, 0, 1, 0, 3, 0, 1, 0][q]; t = tt(.22); x = passa(serra(nota(n), .22) + serra(nota(n) * 1.004, .22), nota(n) * .6, 1700) * np.minimum(t / .006, 1) * np.exp(-t * 10); l.poe(x, (c * 4 + q * .5) * b, .26, .3 - (q % 2) * .6, .3)
        l.poe(arco([r + 12, r + 19], 1.6, 600, .1, .5), c * 2, .34, 0, .4)
    for i, a in enumerate([(62, 65, 69), (61, 64, 69), (62, 65, 70), (60, 63, 69), (62, 65, 74), (61, 64, 73), (65, 69, 74), (61, 67, 70)]): l.poe(vozes([n - 12 for n in a] + [a[2]], 3.4, .25, 1.2), i * 4, .30, 0, .9)
    l.fecha("chefe", .62, 1.8)
def laco_ruido(d, f): # espectro com período inteiro: o fim cola no começo
    n = int(R * d); w = np.fft.rfftfreq(n, 1 / R); return np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * f(w), n), np.arange(n) / n * 2 * np.pi
def m_mar():
    g, t = laco_ruido(16, lambda w: 1 / (1 + (w / 260) ** 1.6)); e, _ = laco_ruido(16, lambda w: np.exp(-((np.log(w + 1) - np.log(2400)) / .8) ** 2))
    o = (.5 + .5 * np.sin(2 * t)) ** 2 * .6 + (.5 + .5 * np.sin(3 * t + 1.4)) ** 3 * .5; e2, _ = laco_ruido(16, lambda w: np.exp(-((np.log(w + 1) - np.log(1500)) / .8) ** 2))
    n = lambda x: x / x.std(); x = np.stack([n(g) * (.45 + .5 * o) + n(e) * o * .28, n(g) * (.45 + .5 * np.roll(o, R)) + n(e2) * np.roll(o, R) * .28], 1); escreve("mar", x / abs(x).max() * .6, 3)
def m_chuva():
    c = []
    for _ in range(2):
        a, _t = laco_ruido(9, lambda w: np.exp(-((np.log(w + 1) - np.log(4200)) / 1.0) ** 2)); x = a / a.std(); g = np.zeros(len(x))
        for _i in range(420):
            p = tt(.03); k = rng.uniform(900, 3400); y = np.sin(2 * np.pi * k * p * (1 + p * 8)) * np.exp(-p * 220) * rng.uniform(1, 4); i = (rng.integers(len(x)) + np.arange(len(y))) % len(x); np.add.at(g, i, y)
        c.append(x + g)
    x = np.stack(c, 1); escreve("chuva", x / abs(x).max() * .5, 3)

# ---------- Poderes: por escola, um som de lançar (sobe até ao golpe) e um de acertar ----------
def incha(d, topo, solta=6.0): t = tt(d); return np.where(t < topo, (t / topo) ** 2, np.exp(-(t - topo) * solta)) # cresce devagar e larga
def estalos(d, n, lo, hi, k=220): return soma(ruido(d) * 0, *[atras(passa(ruido(.03), lo, hi) * env(.03, .0008, k) * rng.uniform(.3, 1), rng.uniform(0, 1) ** 1.6 * (d - .04)) for _ in range(n)])
def bolhas(d, n, lo, hi): return soma(ruido(d) * 0, *[atras(np.sin(2 * np.pi * np.cumsum(f * (1 + tt(.09) * 7)) / R) * env(.09, .004, 40) * rng.uniform(.2, .8), rng.uniform(0, d - .1)) for f in rng.uniform(lo, hi, n)])
def desce(d, f0, f1, k): return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-tt(d) * k)) / R)
def sopro(d, f0, f1, topo, solta=6.0): return varre(ruido(d), f0, f1) * incha(d, topo, solta)
def vidro(d, n, lo, hi): return soma(ruido(d) * 0, *[atras(modos(.5, [f, f * 2.76, f * 5.4], [rng.uniform(7, 16), 18, 30], [.4, .25, .1]), rng.uniform(0, 1) ** 2 * (d - .5)) for f in rng.uniform(lo, hi, n)])
LANCA = {
    "fogo": lambda: eco(soma(sopro(1.1, 180, 1500, .28, 4), estalos(1.0, 26, 1200, 6500) * .5, tambor(48, .8, .3) * .5), .7, .25),
    "gelo": lambda: eco(soma(vidro(1.2, 16, 1800, 5200) * .7, sopro(.8, 3800, 1600, .22, 7) * .5, estalos(.4, 14, 2500, 9000) * .6), 1.3, .4, 4, 6500),
    "agua": lambda: eco(soma(sopro(1.2, 260, 900, .35, 3.6), bolhas(1.1, 26, 260, 900) * .5, desce(.9, 120, 62, 4) * env(.9, .05, 4) * .5), .9, .3),
    "lua": lambda: eco(soma(vozes([69, 76], 1.0, .18, .7) * .6, vidro(1.1, 7, 1100, 2500) * .35, sopro(.8, 2200, 900, .25, 6) * .25), 1.9, .6, 2.6),
    "vento": lambda: eco(soma(sopro(1.0, 420, 2600, .3, 5), sopro(.9, 900, 380, .42, 5) * .6), .8, .25),
    "terra": lambda: eco(soma(passa(ruido(1.1), 60, 420) * incha(1.1, .3, 4) * 1.4, estalos(1.0, 22, 300, 1700, 90) * .9, tambor(42, .9, .4) * .6), .7, .25, 6, 1800),
    "ouro": lambda: eco(soma(sino(294, 1.8, 2.0) * .6, *[atras(corda(n, 1.2, .8) * .4, .05 * i) for i, n in enumerate((62, 69, 74))], sopro(.6, 1200, 3600, .2, 8) * .15), 1.6, .45, 3),
    "sombra": lambda: eco(soma(desce(1.2, 74, 41, 2.5) * incha(1.2, .3, 3.4), sopro(1.1, 1500, 240, .34, 4) * .6, passa(serra(55, 1.0, .02), 90, 700) * incha(1.0, .32, 5) * .7), 1.5, .5, 3, 1700),
    "sangue": lambda: eco(soma(tambor(52, .5, .4), atras(tambor(47, .8, .4) * .9, .19), passa(serra(98, .9, .015), 160, 1200) * incha(.9, .24, 5) * .7), 1.0, .35, 5, 2200),
    "ferro": lambda: eco(soma(varre(ruido(.5), 1800, 6200) * incha(.5, .2, 9) * .6, modos(1.2, [612, 1377, 2210, 3480], [4, 6, 9, 13], [.4, .4, .3, .2]) * np.minimum(tt(1.2) / .08, 1)), 1.0, .35, 5, 5200),
    "osso": lambda: eco(soma(*[atras(modos(.16, [f, f * 2.3, f * 3.9], [34, 48, 70], [.7, .4, .2]), i * .055 + rng.uniform(0, .02)) for i, f in enumerate((420, 510, 380, 610, 470, 720))], sopro(.8, 300, 1100, .3, 6) * .35), .9, .35),
    "vazio": lambda: eco(soma(desce(1.4, 150, 33, 2.2) * incha(1.4, .45, 3.2), (varre(ruido(.9), 500, 3000) * np.linspace(0, 1, int(R * .9)) ** 3) * .5, desce(1.2, 233, 220, 1) * incha(1.2, .4, 4) * .2), 1.7, .55, 2.6, 1500),
    "luz": lambda: eco(soma(vozes([62, 69, 74], 1.2, .25, .8) * .6, vidro(1.0, 8, 1500, 3400) * .3, tambor(60, .6, .2) * .35), 2.0, .55, 2.4),
    "raio": lambda: eco(soma(estalos(.5, 34, 1800, 12000, 300), passa(np.sign(np.sin(2 * np.pi * 92 * tt(.6))) * .5, 200, 5200) * incha(.6, .24, 10) * (.6 + .4 * np.sin(2 * np.pi * 31 * tt(.6)))), .8, .3, 6, 6000)}
BATE = {
    "fogo": lambda: eco(soma(tambor(58, .8, .9), varre(ruido(.7), 2800, 260) * env(.7, .003, 7), estalos(.8, 20, 900, 5200) * .5), .9, .35),
    "gelo": lambda: eco(soma(passa(ruido(.1), 1500, 9000) * env(.1, .0008, 55), vidro(.9, 20, 1500, 6200) * .8, tambor(76, .4, .6) * .7), 1.0, .3, 5, 6500),
    "agua": lambda: eco(soma(varre(ruido(.8), 2400, 320) * env(.8, .006, 6), bolhas(.8, 18, 300, 1100) * .5, tambor(50, .6, .5) * .8), .8, .3),
    "lua": lambda: eco(soma(modos(1.1, [880, 1318, 2217, 3520], [4, 6, 9, 14], [.4, .3, .25, .15]), varre(ruido(.4), 5200, 900) * env(.4, .002, 11) * .5, tambor(66, .4, .4) * .5), 1.5, .5, 3),
    "vento": lambda: eco(soma(varre(ruido(.5), 3200, 420) * env(.5, .004, 9), tambor(70, .4, .4) * .7), .7, .25),
    "terra": lambda: eco(soma(tambor(44, 1.1, 1.0), estalos(1.0, 30, 180, 1500, 70), passa(ruido(.9), 50, 300) * env(.9, .004, 5)), .9, .3, 5, 1800),
    "ouro": lambda: eco(soma(sino(220, 1.6, 2.2) * .8, tambor(64, .5, .6) * .8, passa(ruido(.12), 1500, 7000) * env(.12, .001, 40) * .4), 1.3, .4, 3.4),
    "sombra": lambda: eco(soma(desce(.9, 130, 36, 9) * env(.9, .003, 4), varre(ruido(.6), 1500, 200) * env(.6, .004, 8) * .8, passa(serra(46, .7, .03), 80, 600) * env(.7, .01, 6) * .6), 1.4, .5, 3, 1500),
    "sangue": lambda: eco(soma(tambor(60, .6, .8), passa(ruido(.25), 200, 1700) * env(.25, .001, 18), bolhas(.4, 10, 180, 460) * .7), .7, .25, 7, 2200),
    "ferro": lambda: eco(soma(passa(ruido(.06), 2000, 9000) * env(.06, .0006, 80), modos(1.3, [523, 1171, 1874, 2913, 4120], [4.5, 6, 8, 12, 18], [.5, .5, .4, .3, .2]), tambor(72, .5, .7) * .8), 1.0, .3, 5, 5600),
    "osso": lambda: eco(soma(estalos(.3, 14, 500, 3400, 110), modos(.22, [340, 790, 1430], [22, 32, 46], [.8, .5, .3]), tambor(54, .7, .6)), .8, .3),
    "vazio": lambda: eco(soma(desce(1.3, 190, 28, 6) * env(1.3, .004, 2.8), varre(ruido(1.0), 3200, 160) * env(1.0, .02, 5) * .7), 1.8, .55, 2.4, 1500),
    "luz": lambda: eco(soma(modos(1.2, [587, 880, 1174, 1760], [3, 4, 6, 9], [.4, .35, .25, .2]), tambor(56, .8, .7), varre(ruido(.4), 1400, 6000) * env(.4, .002, 10) * .4), 1.7, .5, 2.6),
    "raio": lambda: eco(soma(passa(ruido(.05), 1200, 14000) * env(.05, .0004, 70) * 1.5, varre(ruido(.9), 5200, 130) * env(.9, .001, 5), estalos(.5, 18, 1500, 9000, 260) * .5, tambor(46, .9, .6) * .8), 1.4, .4, 3.4, 3000)}

SONS = {
    "cura": lambda: curto("cura", eco(soma(*[atras(modos(1.4, [nota(n), nota(n) * 2.01], [3.2, 5], [.5, .15]) * np.minimum(tt(1.4) / .05, 1), i * .09) for i, n in enumerate((62, 69, 74, 77))], passa(ruido(.8), 1500, 6000) * np.sin(np.pi * tt(.8) / .8) ** 2 * .06), 1.4, .5, 4), .5),
    "passo_madeira": lambda: curto("passo_madeira", soma(modos(.18, [210, 338, 520], [30, 36, 48], [.7, .5, .3]), passa(ruido(.1), 400, 2400) * env(.1, .001, 60) * .5), .5),
    "alma": lambda: curto("alma", eco(soma(varre(ruido(.4), 2600, 500) * env(.4, .004, 9), modos(.5, [311, 466, 740], [9, 10, 13], [.3, .3, .2])), .8, .5), .55),
    "badalada": lambda: curto("badalada", eco(sino(196, 4.5, 1.1), 1.8, .4, 3), .7),
    "sino": lambda: curto("sino", eco(soma(sino(147, 6, .8), atras(sino(196, 5, .9) * .8, 1.3), atras(sino(147, 5, .8) * .7, 2.6)), 2, .4, 2.6), .7),
    "canto": lambda: curto("canto", eco(soma(*[atras(vozes([n], d, .3, .8), s) for n, d, s in ((69, 1.3, 0), (68, .7, 1.4), (72, 1.5, 2.2), (69, 1.8, 3.8))]), 2.4, .8, 2.2), .6),
    "trompa": lambda: curto("trompa", eco(soma(*[atras(np.tanh(passa(sum(serra(nota(n) * q, 1.9) for q in (1, 1.003, 2)), 60, 900) * np.minimum(tt(1.9) / .12, 1) * np.clip((1.9 - tt(1.9)) / .7, 0, 1)), s) for n, s in ((38, 0), (45, 1.5))]), 2.2, .6, 2.6, 1800), .75),
    "toque": lambda: curto("toque", modos(.07, [1250, 1910], [70, 90], [.6, .3]), .28),
    "vira": lambda: curto("vira", varre(ruido(.24), 1400, 4200) * np.sin(np.pi * tt(.24) / .24) ** 2, .28),
    "folha": lambda: curto("folha", soma(*[atras(varre(ruido(.2), 1800, 5200) * np.sin(np.pi * tt(.2) / .2) ** 2 * g, s) for s, g in ((0, .7), (.16, 1), (.34, .5))]), .35),
    "moeda": lambda: curto("moeda", soma(*[atras(modos(.4, [f, f * 1.51, f * 2.3], [13, 16, 22], [.5, .35, .2]), s) for f, s in ((2350, 0), (2790, .06), (2100, .13))]), .32),
    "nivel": lambda: curto("nivel", eco(soma(*[atras(corda(n, 1.8, .5), i * .11) for i, n in enumerate((50, 57, 62, 65, 69, 74))], atras(vozes([62, 69], 1.0, .4, .9) * .25, .5)), 1.8, .5, 3), .6),
    "acende": lambda: curto("acende", soma(varre(ruido(.7), 260, 1500) * np.minimum(tt(.7) / .06, 1) * np.exp(-tt(.7) * 4.5), *[atras(passa(ruido(.02), 1500, 6000) * env(.02, .001, 200) * rng.uniform(.3, .8), rng.uniform(.1, .9)) for _ in range(12)]), .6),
    "portao": lambda: curto("portao", eco(soma(tambor(62, .8, .7), modos(.7, [173, 291, 446, 730], [9, 11, 14, 20], [.5, .4, .3, .2]), *[atras(modos(.12, [1500 + i * 170, 2600], [50, 60], [.16, .1]), .06 + i * .05) for i in range(6)]), 1.0, .35), .8),
    "arca": lambda: curto("arca", eco(soma(modos(.2, [900, 1700], [40, 50], [.4, .2]), atras(passa(serra(1, .7) * 0 + np.sign(np.sin(2 * np.pi * np.cumsum(28 + 30 * tt(.7)) / R)) * .3 + ruido(.7) * .1, 350, 1700) * np.sin(np.pi * tt(.7) / .7), .12), atras(tambor(90, .4, .5) * .7, .8)), .8, .3), .5),
    "balista": lambda: curto("balista", eco(soma(corda(33, .7, .9) * .9, tambor(80, .4, .6), atras(varre(ruido(.3), 3800, 1200) * env(.3, .01, 9) * .6, .03)), .7, .25), .7),
    "dia": m_dia, "tarde": m_tarde, "noite": m_noite, "chefe": m_chefe, "mar": m_mar, "chuva": m_chuva}
def casco(f, duro, terra, agua=0): return soma(modos(.16, [f, f * 1.72, f * 2.9], [34, 46, 60], [.8, .4 * duro, .3 * duro]), passa(ruido(.12), 120, 700 + 2600 * duro) * env(.12, .0015, 46) * terra, passa(ruido(.3), 500, 4200) * env(.3, .01, 16) * agua)
def voz_cavalo(): # nasal, a tremer e a cair
    d = 1.25; t = tt(d); f = (520 + 330 * np.exp(-((t - .22) / .16) ** 2) - 250 * t) * (1 + .055 * np.sin(2 * np.pi * (15 - 4 * t) * t) * np.minimum(t / .25, 1))
    fase = 2 * np.pi * np.cumsum(f) / R; x = sum(np.sin(fase * n) / n ** 1.1 for n in range(1, 9)); a = np.minimum(t / .05, 1) * np.clip((d - t) / .5, 0, 1) * (.72 + .28 * np.sin(2 * np.pi * (15 - 4 * t) * t))
    return eco(soma(passa(x, 480, 3200) * a, passa(ruido(d), 900, 4200) * a * .22), .8, .2, 6)
def assobio():
    t = tt(.78); f = np.where(t < .3, 1500 + 900 * (t / .3) ** 2, 2350 - 700 * np.clip((t - .42) / .3, 0, 1)); a = np.minimum(t / .03, 1) * np.clip((.78 - t) / .16, 0, 1) * np.where((t > .31) & (t < .39), .12, 1)
    return eco(soma(np.sin(2 * np.pi * np.cumsum(f) / R) * a, passa(ruido(.78), 1800, 5200) * a * .1), 1.1, .3, 5)
SONS |= {
    "casco_terra": lambda: curto("casco_terra", casco(74, .12, .75), .6), "casco_pedra": lambda: curto("casco_pedra", casco(168, 1, .5), .55),
    "casco_madeira": lambda: curto("casco_madeira", casco(112, .55, .45), .6), "casco_agua": lambda: curto("casco_agua", casco(70, .1, .5, .8), .5),
    "relincho": lambda: curto("relincho", voz_cavalo(), .6), "assobio": lambda: curto("assobio", assobio(), .45),
    "derrapa": lambda: curto("derrapa", soma(varre(ruido(.8), 1400, 300) * np.minimum(tt(.8) / .04, 1) * np.exp(-tt(.8) * 3.4), estalos(.6, 14, 500, 2400, 90) * .5), .6),
    "espora": lambda: curto("espora", soma(modos(.22, [2900, 4300], [26, 34], [.35, .2]), casco(90, .2, .5) * .8), .4)}
SONS |= {"p_" + n: (lambda n=n, f=f: curto("p_" + n, f(), .6)) for n, f in LANCA.items()}
SONS |= {"i_" + n: (lambda n=n, f=f: curto("i_" + n, f(), .75)) for n, f in BATE.items()}
# Corpo a corpo da Etapa 2. O aparo perfeito é um sino de ferro limpo sobre um estalo seco; o normal ("aparo") é mais curto e baço.
def _ferro(d, f, k): return modos(d, [f, f * 1.506, f * 2.13, f * 2.96, f * 4.07, f * 5.3], [k, k * 1.2, k * 1.7, k * 2.4, k * 3.6, k * 5], [.55, .5, .42, .3, .2, .12])
def _estalo(d=.05, hi=9000): return passa(ruido(d), 1800, hi) * env(d, .0006, 95)
SONS |= {
    "aparo_perfeito": lambda: curto("aparo_perfeito", eco(soma(_estalo(.07) * 1.3, _ferro(1.5, 1480, 3.4), atras(_ferro(1.2, 2220, 4.2) * .4, .018), modos(.22, [118, 176], [19, 24], [.8, .4])), 1.2, .34, 4, 6000), .72),
    "transforma": lambda: curto("transforma", soma(varre(ruido(.17), 700, 5200) * np.minimum(tt(.17) / .12, 1) * .5, *[atras(soma(_estalo(.03) * g, _ferro(.12, f, 34) * g), s) for s, f, g in ((.05, 1900, .35), (.09, 1700, .45), (.15, 760, 1.0))], atras(_ferro(.7, 930, 8) * .5, .15)), .6),
    "transforma_fecha": lambda: curto("transforma_fecha", soma(varre(ruido(.14), 4600, 800) * env(.14, .01, 9) * .5, *[atras(soma(_estalo(.03) * g, _ferro(.1, f, 40) * g), s) for s, f, g in ((.04, 1500, .4), (.12, 610, 1.0))], atras(_ferro(.4, 820, 14) * .4, .12)), .55),
    "executa": lambda: curto("executa", eco(soma(varre(ruido(.12), 5200, 1200) * env(.12, .004, 16) * .6, atras(modos(.5, [62, 93, 141], [7, 10, 15], [1.0, .6, .35]), .03), atras(passa(ruido(.34), 180, 1500) * env(.34, .004, 12) * .9, .03), atras(_ferro(.9, 640, 6) * .28, .035)), .8, .3, 5, 2600), .78),
    "passo_seco": lambda: curto("passo_seco", soma(varre(ruido(.2), 500, 2600) * np.sin(np.pi * tt(.2) / .2) ** 2 * .8, modos(.1, [96, 150], [34, 44], [.7, .3]), atras(passa(ruido(.09), 300, 1900) * env(.09, .003, 38) * .8, .17)), .42)}
if __name__ == "__main__":
    os.makedirs(PASTA, exist_ok=True)
    for n in sys.argv[1:] or SONS: SONS[n](); print(n, os.path.getsize(PASTA + n + ".ogg") // 1024, "KB")
