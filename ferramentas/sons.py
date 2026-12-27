"""Gera os sons do teste (numpy). Correr na raiz: python3 ferramentas/sons.py"""
import numpy as np, wave, os
R = 32000
rng = np.random.default_rng(13)
S = "mundo_vfx/sons/"
os.makedirs(S, exist_ok=True)
def tt(d): return np.arange(int(R * d)) / R
def ruido(d): return rng.standard_normal(int(R * d))
def passa(x, lo, hi, q=1.0):
    f = np.fft.rfft(x); w = np.fft.rfftfreq(len(x), 1 / R)
    m = 1 / (1 + (w / hi) ** (4 * q)) * (1 - 1 / (1 + (w / max(lo, 1)) ** (4 * q)))
    return np.fft.irfft(f * m, len(x))
def env(d, a, k): t = tt(d); return np.minimum(t / a, 1) * np.exp(-t * k)
def varre(x, f0, f1, n=24):
    """filtro que anda de f0 a f1"""
    o = np.zeros_like(x); L = len(x); h = np.linspace(0, 1, n)
    for i, c in enumerate(h):
        fc = f0 * (f1 / f0) ** c
        w = np.clip(1 - abs(np.arange(L) / L * (n - 1) - i), 0, 1)
        o += passa(x, fc * 0.6, fc * 1.6) * w
    return o
def modos(d, fs, ks, gs):
    t = tt(d); return sum(g * np.sin(2 * np.pi * f * t + i) * np.exp(-t * k) for i, (f, k, g) in enumerate(zip(fs, ks, gs)))
def sino(f0, f1, d, k): t = tt(d); return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t * 30)) / R) * np.exp(-t * k)
def soma(*l):
    n = max(len(x) for x in l); o = np.zeros(n)
    for x in l: o[:len(x)] += x
    return o
def atras(x, s): return np.concatenate([np.zeros(int(R * s)), x])
def eco(x, d=0.5, g=0.25):
    c = ruido(d) * np.exp(-tt(d) * 9); c = passa(c, 200, 3500); n = len(x) + len(c)
    m = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(c, n), n); return soma(x, m / (abs(m).max() + 1e-9) * abs(x).max() * g)
def grava(nome, x, pico=0.7):
    x = x - x.mean(); x = np.tanh(x / abs(x).max() * 1.4); x = x / abs(x).max() * pico
    f = min(400, len(x) // 4)
    if nome != "vento": x[-f:] *= np.linspace(1, 0, f)
    with wave.open(S + nome + ".wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())

grava("corta", varre(ruido(.26), 900, 3800) * np.sin(np.pi * tt(.26) / .26) ** 2, .45)
grava("carne", soma(sino(190, 70, .22, 16), passa(ruido(.2), 250, 1800) * env(.2, .002, 26) * .9, passa(ruido(.12), 2500, 6000) * env(.12, .001, 60) * .3), .75)
grava("metal", soma(modos(.5, [820, 1370, 2210, 3170, 4480], [16, 18, 22, 28, 36], [.5, .5, .4, .3, .2]), passa(ruido(.1), 1500, 7000) * env(.1, .001, 60) * .8, sino(150, 80, .15, 24) * .7), .6)
grava("aparo", eco(soma(modos(1.1, [1240, 1885, 2790, 3960, 5210], [5, 6, 8, 10, 14], [.6, .5, .4, .3, .2]), passa(ruido(.08), 2000, 9000) * env(.08, .001, 70)), .6, .3), .7)
grava("pancada", eco(soma(sino(120, 38, .8, 5.5) * 1.3, passa(ruido(.7), 60, 700) * env(.7, .003, 8), passa(ruido(.5), 900, 3000) * env(.5, .002, 16) * .35), .5, .3), .9)
grava("estoura", eco(soma(sino(160, 55, .4, 10), passa(ruido(.5), 150, 2400) * env(.5, .002, 11)), .4, .25), .7)
grava("fogo", varre(ruido(.42), 380, 1700) * np.minimum(tt(.42) / .05, 1) * np.exp(-tt(.42) * 6), .5)
grava("magia", eco(soma(varre(ruido(.6), 300, 2600) * np.sin(np.pi * tt(.6) / .6) ** 2 * .7, modos(.6, [294, 441, 588], [3, 3, 4], [.12, .1, .08]) * np.minimum(tt(.6) / .35, 1)), .6, .35), .45)
grava("poder", eco(soma(varre(ruido(.7), 1500, 200) * env(.7, .02, 4), sino(95, 42, .8, 4) * .9), .8, .4), .7)
grava("rola", passa(ruido(.4), 180, 1500) * (np.sin(np.pi * tt(.4) / .4) ** 2) * (.6 + .4 * np.sin(tt(.4) * 70)), .4)
grava("salto", varre(ruido(.2), 400, 1200) * env(.2, .02, 12), .3)
grava("pousa", soma(sino(140, 60, .2, 18), passa(ruido(.2), 200, 1600) * env(.2, .002, 24) * .7), .55)
grava("ferido", soma(sino(210, 80, .25, 14), passa(ruido(.25), 300, 2200) * env(.25, .002, 18)), .7)
grava("passo_terra", soma(passa(ruido(.13), 150, 900) * env(.13, .003, 32), passa(ruido(.12), 1500, 4000) * env(.12, .01, 38) * .2), .5)
grava("passo_pedra", soma(passa(ruido(.1), 500, 3000) * env(.1, .001, 52), sino(230, 120, .07, 50) * .5), .5)
grava("passo_agua", soma(varre(ruido(.3), 500, 1700) * env(.3, .02, 12), modos(.2, [620, 890], [22, 26], [.2, .15])), .45)
grava("agua", eco(soma(varre(ruido(.8), 2200, 350) * env(.8, .01, 5), sino(130, 50, .3, 10) * .6), .5, .2), .7)
grava("passo_pesado", soma(sino(85, 36, .4, 11), passa(ruido(.25), 100, 800) * env(.25, .003, 18) * .6, atras(modos(.2, [1700, 2600], [24, 30], [.1, .07]), .02)), .75)
grava("aviso", modos(.4, [1870, 2810, 3740], [9, 11, 14], [.4, .25, .15]) * np.minimum(tt(.4) / .03, 1), .35)
def garganta(f, d, formas, asp):
    t = tt(d); v = f * (1 + .10 * np.sin(2 * np.pi * 5 * t) + .05 * np.cumsum(ruido(d)) / 60)
    p = (np.cumsum(v) / R) % 1.0; g = (1 - p) ** 3 - .25 + ruido(d) * asp
    return sum(passa(g, c * .8, c * 1.25) * a for c, a in formas) * np.sin(np.pi * np.minimum(t / d, 1)) ** .7
grava("rosna", eco(garganta(72, .95, [(340, 1), (780, .7), (1900, .25)], .25), .5, .25), .7)
grava("morte", eco(garganta(105, .8, [(420, 1), (980, .6), (2300, .2)], .3) * np.exp(-tt(.8) * 2), .7, .35), .7)
grava("geme", eco(soma(garganta(210, 1.3, [(520, 1), (1150, .5)], .5), varre(ruido(1.3), 1800, 700) * .3 * np.sin(np.pi * tt(1.3) / 1.3)), .9, .5), .5)
grava("sussurro", eco(varre(ruido(.8), 3200, 1500) * np.sin(np.pi * tt(.8) / .8) ** 2 * (.6 + .4 * np.sin(tt(.8) * 38)), .7, .5), .4)
grava("viagem", eco(varre(ruido(1.1), 180, 2400) * (tt(1.1) / 1.1) ** 1.5, .8, .5), .55)
d = 8.0; n = int(R * d); f = np.fft.rfft(rng.standard_normal(n)); w = np.fft.rfftfreq(n, 1 / R)
b = [np.fft.irfft(f * np.exp(-((np.log(w + 1) - np.log(c)) / .45) ** 2) , n) for c in (180, 420, 900)]
t = np.arange(n) / n * 2 * np.pi # tudo com período inteiro: o fim cola no começo
grava("vento", b[0] * (.7 + .3 * np.sin(2 * t)) + b[1] * (.5 + .4 * np.sin(3 * t + 1)) * .8 + b[2] * (.3 + .3 * np.sin(5 * t + 2)) * .45, .5)
