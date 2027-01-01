"""Compõe a música e os sons do trailer (numpy). python3 ferramentas/trailer/trilha.py saida.wav
Ré menor, 120 batidas por minuto: cada corte do roteiro cai numa batida."""
import os, subprocess, sys, wave
import numpy as np
from roteiro import inicios
S, DUR = inicios()
SONS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sons/%s.ogg")
R = 48000; N = int(R * DUR)
rng = np.random.default_rng(31)
musica = np.zeros((N + R * 6, 2)); sala = np.zeros_like(musica); efeitos = np.zeros_like(musica)
def tt(d): return np.arange(int(R * d)) / R
def ruido(d): return rng.standard_normal(int(R * d))
def passa(x, lo, hi, q=1.0):
    n = len(x); f = np.fft.rfft(x); w = np.fft.rfftfreq(n, 1 / R)
    return np.fft.irfft(f / (1 + (w / hi) ** (4 * q)) * (1 - 1 / (1 + (w / max(lo, 1)) ** (4 * q))), n)
def varre(x, f0, f1, n=20):
    o = np.zeros_like(x); h = np.arange(len(x)) / len(x) * (n - 1)
    for i in range(n):
        w = np.clip(1 - abs(h - i), 0, 1); fc = f0 * (f1 / f0) ** (i / (n - 1)); o += passa(x, fc * .6, fc * 1.6) * w
    return o
def poe(x, s, g=1.0, pan=0.0, rev=0.3, bus=None):
    b = musica if bus is None else bus; i = int(s * R)
    if i < 0: x = x[-i:]; i = 0
    x = x[:len(b) - i]; e = np.stack([x * np.cos((pan + 1) * np.pi / 4), x * np.sin((pan + 1) * np.pi / 4)], 1) * 1.414 * g if x.ndim == 1 else x * g
    b[i:i + len(x)] += e; sala[i:i + len(x)] += e * rev
def nota(n): return 440 * 2 ** ((n - 69) / 12)
def serra(f, d, vib=0.0, fase=0.0):
    t = tt(d); g = f * (1 + vib * np.sin(2 * np.pi * 5.3 * t + fase) * np.minimum(t / .8, 1)); p = (np.cumsum(g) / R + fase) % 1
    dt = f / R; x = 2 * p - 1 # serra com o degrau arredondado
    a = p < dt; b = p > 1 - dt; q = p[a] / dt; x[a] -= 2 * q - q * q - 1; q = (p[b] - 1) / dt; x[b] -= q * q + 2 * q + 1
    return x
def cordas(notas, s, d, g, hi=1900, a=.5, sol=.6, rev=.5, vozes=4):
    t = tt(d + sol); e = np.minimum(t / a, 1) ** 1.5 * np.clip((d + sol - t) / sol, 0, 1) ** 1.5
    for k, n in enumerate(notas):
        x = np.zeros((len(t), 2))
        for v in range(vozes):
            y = serra(nota(n) * (1 + rng.normal() * .0022), d + sol, .0035, rng.random())[:len(t)]; p = rng.uniform(-.8, .8)
            x += np.stack([y * (1 - p), y * (1 + p)], 1) * .5
        x = np.stack([passa(x[:, c], nota(n) * .7, hi) for c in (0, 1)], 1)
        poe(x * e[:, None], s, g / vozes ** .5, 0, rev)
def coro(notas, s, d, g, a=.6, sol=1.0, vogal=((650, 1.), (1080, .55), (2700, .16))):
    t = tt(d + sol); e = np.minimum(t / a, 1) ** 1.3 * np.clip((d + sol - t) / sol, 0, 1) ** 1.5
    for n in notas:
        for v in range(4):
            y = serra(nota(n) * (1 + rng.normal() * .004), d + sol, .007, rng.random())[:len(t)] + passa(rng.standard_normal(len(t)), 300, 4000) * .10
            poe(sum(passa(y, c * .86, c * 1.16) * k for c, k in vogal) * e, s, g * .7, rng.uniform(-.85, .85), .9)
def curta(n, s, g, d=.22, hi=1500, pan=0.0):
    t = tt(d); x = serra(nota(n), d) + serra(nota(n) * 1.004, d, 0, .3) + passa(ruido(d), 800, 3500) * .25 * np.exp(-t * 60)
    poe(passa(x, nota(n) * .6, hi) * np.minimum(t / .006, 1) * np.exp(-t * 11) * np.clip((d - t) / .03, 0, 1), s, g, pan, .22)
def tambor(s, g=1.0, f=58, pan=0.0, d=1.1):
    t = tt(d); c = np.sin(2 * np.pi * np.cumsum(f * (1 + 1.5 * np.exp(-t * 38))) / R) * np.exp(-t * 5.2)
    x = c + passa(ruido(d), 90, 900) * np.exp(-t * 20) * .55 + passa(ruido(d), 1500, 5000) * np.exp(-t * 90) * .16
    poe(np.tanh(x * 1.5), s, g * .62, pan, .38)
def metal(s, n, d, g): # sopro grave de metais que abre e fecha
    t = tt(d); x = sum(serra(nota(m) * (1 + rng.normal() * .003), d, 0, rng.random()) for m in (n, n, n + 12, n + 7, n + 12))
    ab = np.minimum(t / .05, 1) * np.exp(-t * 1.5 / d * 1.6)
    x = passa(x, 30, 480) * (.6 + .4 * ab) + passa(x, 300, 2400) * ab ** 2 * .9
    poe(np.tanh(x * .5) * np.minimum(t / .03, 1) * np.clip((d - t) / (d * .45), 0, 1), s, g, 0, .5)
def sino(s, f, g, d=5.0, pan=0.0):
    t = tt(d); x = np.zeros_like(t)
    for r, k, a in ((.5, .45, .55), (1, .7, .8), (1.19, .9, .6), (1.5, 1.1, .3), (2, 1.3, .55), (2.52, 2, .25), (3.02, 2.6, .22), (4.1, 3.6, .14), (5.4, 5, .08)):
        x += a * np.sin(2 * np.pi * f * r * t + r) * np.exp(-t * k) * (1 + .12 * np.sin(2 * np.pi * (.7 + r * .3) * t))
    poe(x + passa(ruido(d), 900, 4000) * np.exp(-t * 55) * .3, s, g * .30, pan, .8)
def sobe(ate, d, g): # subida de ruído e tom até um corte
    t = tt(d); e = (t / d) ** 2.6; x = varre(ruido(d), 260, 5200) * e * .55
    f = 90 * 2 ** (t / d * 2); x = x + np.sin(2 * np.pi * np.cumsum(f) / R) * e * .25; x[-240:] *= np.linspace(1, 0, 240); poe(x, ate - d, g, 0, .3)
def baque(s, g=1.0, d=3.0):
    t = tt(d); x = np.sin(2 * np.pi * np.cumsum(31 + 50 * np.exp(-t * 7)) / R) * np.exp(-t * 1.7) + passa(ruido(d), 30, 260) * np.exp(-t * 4) * .7 + passa(ruido(d), 500, 5000) * np.exp(-t * 14) * .16
    poe(np.tanh(x * 1.4), s, g * .62, 0, .5)
def ler(nome):
    c = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", SONS % nome, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True)
    return np.frombuffer(c.stdout, "<f4").astype(np.float64)
_som = {}
def fx(nome, s, g=.5, tom=1.0, pan=0.0, rev=.25):
    x = _som.setdefault(nome, ler(nome)) if nome not in _som else _som[nome]
    if tom != 1.0: x = np.interp(np.arange(int(len(x) / tom)) * tom, np.arange(len(x)), x)
    poe(x, s, g, pan, rev, efeitos)
def cama(x, s, g, ent=.4, sai=.4, rev=.1, pan=0.0):
    t = np.arange(len(x)) / R; d = len(x) / R; poe(x * np.clip(t / ent, 0, 1) * np.clip((d - t) / sai, 0, 1), s, g, pan, rev, efeitos)
def trovao(s, g=.6, perto=.5):
    d = 3.6; t = tt(d); r = np.interp(t, np.linspace(0, d, 46), rng.random(46) ** 1.6) * np.exp(-t * .9)
    x = passa(ruido(d), 28, 230) * r * 2.4 + passa(ruido(d), 300, 3800) * np.exp(-t * 7) * perto * np.interp(t, np.linspace(0, d, 160), rng.random(160)); poe(np.tanh(x * 1.3), s, g, rng.uniform(-.4, .4), .5, efeitos)
def vento(d, f=(180, 460, 950)):
    t = tt(d); x = 0
    for i, c in enumerate(f): x = x + passa(ruido(d), c * .8, c * 1.25) * (.55 + .45 * np.sin(2 * np.pi * (.17 + .09 * i) * t + i * 2)) * (1, .8, .45)[i]
    return x * .8
def mar(d):
    t = tt(d); return passa(ruido(d), 60, 700) * (.55 + .45 * np.sin(2 * np.pi * .23 * t)) + passa(ruido(d), 900, 5200) * np.clip(np.sin(2 * np.pi * .23 * t - .9), 0, 1) ** 2 * .30
def fogo(d):
    x = passa(ruido(d), 90, 700) * .5; k = (rng.random(int(R * d)) > .99975) * rng.random(int(R * d)); return x + passa(np.convolve(k, np.exp(-np.arange(900) / 110), "full")[:len(x)] * rng.standard_normal(len(x)), 900, 6000) * 2.6

# ---------- Música ----------
Dm, Bb, Gm, F, C, A = (50, 57, 62, 65), (46, 53, 58, 62), (43, 50, 58, 62), (41, 53, 57, 60), (48, 52, 55, 64), (45, 52, 57, 61)
RAIZ = {Dm: 38, Bb: 34, Gm: 43, F: 41, C: 36, A: 45}
def bordao(s, d, g, n=26, hi=230, ent=2.0, sai=.6):
    t = tt(d); b = sum(serra(nota(n) * k, d, 0, k) for k in (1, 1.003, 2.0))
    poe(passa(b, 28, hi) * np.clip(t / ent, 0, 1) * np.clip((d - t) / sai, 0, 1), s, g, 0, .3)
def canto(l, g=.06, hi=3200, coro_tambem=False):
    for s, d, n in l:
        cordas((n,), s, d, g, hi, .14, .35, .8, 3)
        if coro_tambem: coro((n,), s, d, g * 1.5, .1, .35)
def anda(s, d, acorde, g=.12, passo=.25): # as cordas curtas que empurram
    r = RAIZ[acorde]; f = (0, 12, 7, 12, 0, 12, 10 if acorde != A else 8, 7)
    for i in range(int(d / passo)): curta(r + f[i % 8], s + i * passo, g * (1.35 if i % 4 == 0 else 1), .2, 1900, .25 if i % 2 else -.25)
def bate(s, d, g=.8, forte=False): # tambores de dois em dois segundos
    desenho = ((0, 1, 50), (.5, .45, 70), (.75, .6, 62), (1, .9, 52), (1.5, .55, 70), (1.75, .7, 60)) + (((.25, .4, 74), (1.25, .5, 74)) if forte else ())
    for b0 in np.arange(s, s + d - .01, 2.0):
        for o, a, f in desenho:
            if b0 + o < s + d - .01: tambor(b0 + o, g * a, f, rng.uniform(-.4, .4))
# 0 a 5: o mar. Sino, bordão e um canto só
sino(.4, nota(50), .9, 6.5); sino(3.0, nota(45), .4, 5, -.4); bordao(.2, 5.0, .15, sai=.3)
for s, d, c, g in ((1.0, 2.0, Dm, .05), (3.0, 2.0, Gm, .07)): cordas(c, s, d, g, 1300 + s * 90)
canto(((2.0, 1.0, 74), (3.0, 1.0, 77), (4.0, .5, 72), (4.5, .5, 73)), .055); sobe(5.0, 1.8, .32)
# 5 a 9: a galope
baque(5.0, .8); bate(5.0, 4.0, .7); anda(5.0, 2.0, Dm); anda(7.0, 2.0, Bb); cordas(Dm, 5.0, 2.0, .085, 2300); cordas(Bb, 7.0, 2.0, .09, 2400)
canto(((5.0, 1.0, 74), (6.0, .5, 76), (6.5, .5, 77), (7.0, 1.5, 81), (8.5, .5, 79)), .07); metal(5.0, 26, 2.4, .15); sobe(9.0, 1.0, .25)
# 9 a 37: as terras. O tema cresce, um acorde por terra; a partir das horas abranda com a luz
baque(9.0, .75)
TERRAS = ((9.0, 2.5, Dm), (11.5, 2.0, F), (13.5, 2.0, C), (15.5, 2.0, Bb), (17.5, 2.0, Gm), (19.5, 2.0, Dm), (21.5, 2.0, Bb), (23.5, 2.0, C), (25.5, 2.5, Gm), (28.0, 2.5, F), (30.5, 2.0, Bb), (32.5, 2.0, Gm), (34.5, 2.5, A))
for i, (s, d, c) in enumerate(TERRAS):
    g = min(.085 + i * .004, .115)
    cordas(c, s, d, g, 2500 + i * 80, .12, .4)
    if s < 30: anda(s, d, c, .10 + i * .0035); bate(s, d, .62 + i * .028, i > 3); metal(s, RAIZ[c] - 12, 1.6, .09 + i * .007); tambor(s, .9, 46)
    if i >= 3: coro([n + 12 for n in c[1:]], s, d, .10 + i * .006, .15, .4)
canto(((9.0, 1.0, 74), (10.0, .5, 77), (10.5, 1.0, 81), (11.5, 1.0, 84), (12.5, .5, 82), (13.0, .5, 81), (13.5, 1.5, 79), (15.0, .5, 76), (15.5, 1.0, 77), (16.5, 1.0, 74), (17.5, 1.0, 82), (18.5, .5, 81), (19.0, .5, 79),
    (19.5, 1.5, 81), (21.0, .5, 77), (21.5, 1.0, 82), (22.5, 1.0, 86), (23.5, 1.5, 84), (25.0, .5, 82), (25.5, 1.5, 82), (27.0, 1.0, 86), (28.0, 1.5, 84), (29.5, 1.0, 81), (30.5, 2.0, 82), (32.5, 2.0, 79), (34.5, 2.4, 76)), .068, 3600, True)
sobe(25.5, 1.0, .18); sobe(30.5, 1.2, .20)
for i, n in enumerate((81, 86, 88, 93)): sino(34.6 + i * .5, nota(n), .16, 3, (-.5, .5, -.2, .3)[i]) # as luzes do castelo
# 37 a 40: um vulto diante da torre, quase nada
bordao(35.5, 4.6, .13, 26, 190, 1.5, .1); sino(37.1, nota(38), .6, 4.5); coro((50, 57, 61), 37.4, 2.0, .11, .8, .5); sobe(40.0, 1.3, .30)
# 40 a 45,5: os olhos. Meios-tons que se roçam, um coração e vozes que sobem com a torre
def olhar(s, d, g, n=(50, 51, 57, 63)):
    coro(n, s, d, g, d * .6, .3, ((420, 1.), (900, .35), (2500, .10))); cordas(n[:2], s, d, g * .5, 1100, d * .5, .3)
    t = tt(d); f = nota(n[-1] + 12) * 2 ** (np.sin(np.pi * t / d) * .5 / 12); poe(np.sin(2 * np.pi * np.cumsum(f) / R + 1.6 * np.sin(2 * np.pi * np.cumsum(f * 1.41) / R)) * np.sin(np.pi * t / d) ** 2, s, g * .16, .4, .9)
baque(40.0, .7, 2.6); olhar(40.0, 3.0, .15); olhar(43.0, 2.5, .21, (53, 54, 60, 66)); bordao(40.0, 5.5, .17, 26, 210, .3, .1)
for s in np.arange(40.0, 45.4, 1.0): tambor(s, .62 + (s - 40) * .05, 44); tambor(s + .22, .36 + (s - 40) * .04, 40)
for i in range(20): curta((38, 39)[i % 2], 43.0 + i * .125, .05 + i * .006, .2, 1300, .3 if i % 2 else -.3)
sobe(45.5, 2.0, .42)
# 45,5 a 52,5: a lua de sangue abre a torre, a lava e dois gigantes ao longe
for s, d, c in ((45.5, 2.5, Dm), (48.0, 2.0, Bb), (50.0, 2.5, A)):
    baque(s, .9, 2.4); metal(s, RAIZ[c] - 12, d, .22); metal(s + d / 2, RAIZ[c] - 12, d / 2, .13); coro([n + 12 for n in c], s, d, .19, .06, .2); cordas([n + 12 for n in c], s, d, .09, 2900, .04, .2)
    bate(s, d, .85, True); anda(s, d, c, .14, .125)
canto(((45.5, 1.5, 81), (47.0, 1.0, 82), (48.0, 2.0, 86), (50.0, 1.5, 88), (51.5, 1.0, 85)), .06, 3800, True); sobe(52.5, 1.2, .34)
# 52,5 a 65: os poderes, um golpe por corte
P = [(k, S[k]) for k in S if k.startswith("p_")]; F0 = S["olho"]
for i, (k, s) in enumerate(P):
    d = (P[i + 1][1] if i + 1 < len(P) else F0) - s; c = (Dm, Bb, F, C, Gm, Bb, A)[i]; g = 1 + i * .04
    baque(s, .72 * g, 1.7); metal(s, RAIZ[c] - 12, d + .2, .20 * g); cordas([n + 12 for n in c], s, d, .11 * g, 3400, .03, .15); coro([n + 12 for n in c], s, d, .22 * g, .05, .2)
    anda(s, d, c, .17, .125); bate(s, d, 1.0, True)
canto(((52.5, 1.0, 86), (53.5, 1.0, 88), (54.5, 1.5, 89), (56.0, 1.0, 84), (57.0, 1.0, 86), (58.0, 1.5, 88), (59.5, 1.5, 91), (61.0, 1.0, 89), (62.0, 1.0, 93), (63.0, 2.0, 97)), .055, 4200, True); sobe(F0, 1.4, .30)
# 65 a 67: o olho olha de volta. Um crescendo e corte seco
baque(F0, .9, 2.4); bordao(F0, 1.95, .20, 26, 260, .3, .02); coro((50, 51, 57, 62, 63, 69, 75), F0 + .1, 1.85, .34, 1.5, .05); cordas((38, 50, 51, 62, 63, 75), F0 + .1, 1.85, .10, 3300, 1.6, .04); sobe(F0 + 2.0, 1.9, .5)
for i in range(12): tambor(F0 + .3 + 1.65 * (1 - (1 - i / 12) ** 1.6), .3 + i * .055, 50)
# o título
T = S["fecho"]; baque(T, 1.1, 4.5); sino(T, nota(50), 1.0, 6); sino(T, nota(38), .55, 6); metal(T, 26, 3.4, .22); cordas(Dm, T, 2.6, .065, 1600, .02, 1.6); coro((50, 57, 62), T, 2.0, .14, .02, 1.9); canto(((T + 1.0, 1.0, 74), (T + 2.0, 1.6, 77)), .04)

# ---------- Sons das cenas ----------
def em(p, q): return S[p] + q
cama(mar(5.4), 0, .30, 1.2, .5); cama(vento(5.2), .2, .10, 1.4, .4)
for i in range(16): fx("casco_pedra", em("calcada", .05 + i * .235 + (.06 if i % 2 else 0)), .26 * (1 if i < 6 else .62), .9 + .05 * (i % 3), -.1 + .02 * i)
fx("relincho", em("calcada", .15), .22, 1.0, -.3); cama(mar(4.4), 5.0, .22, .4, .5); cama(vento(4.0), 5.0, .12, .3, .3)
cama(vento(28.0, (200, 520, 1200)), 9.0, .13, .5, 1.0)
for p in ("vidral", "rubral", "carvalho", "serpe_morta", "dragoes", "penedia", "geada", "sorvo", "ilhas", "titas"): # o sopro das passagens
    d = .55; t = tt(d); poe(varre(ruido(d), 300, 3600) * np.sin(np.pi * t / d) ** 2, S[p] - .30, .34, 0, .15, efeitos)
cama(fogo(2.0), S["rubral"], .10); cama(mar(3.0), S["ilhas"] - .2, .10)
for i in range(6): fx("i_terra", em("sorvo", .15 + i * .37), .16, .55 + .07 * (i % 3), rng.uniform(-.7, .7), .7) # pedras a subir
fx("noite", em("horas", 2.0), .35, 1.0, .2, .5); cama(vento(8.6, (120, 300, 700)), S["vulto"] - .4, .22, .5, .4)
for i in range(6): fx("passo_seco", em("vulto", .2 + i * .5), .30, .85, .1, .9)
def pisca(s, g, tom=1.0, pan=0.0): # um olho que se abre: molhado e grave
    d = .34; t = tt(d); f = 190 * tom * (1 + 1.3 * np.exp(-t * 26)); poe((np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-t * 16) + passa(ruido(d), 500 * tom, 1700 * tom) * np.exp(-((t - .05) / .03) ** 2) * .7) * np.minimum(t / .004, 1), s, g, pan, .7, efeitos)
for i in range(9): pisca(em("olhos_a", .3 + i * .29 + .06 * (i % 3)), .16 + .012 * i, .8 + .13 * (i % 4), (-.7, .5, -.2, .8, -.5, .1, .6, -.8, .3)[i])
for i in range(12): pisca(em("olhos_b", .1 + i * .19), .20 + .012 * i, .75 + .11 * (i % 5), (-.6, .6, 0, .8, -.8, .3)[i % 6])
trovao(em("olhos_c", 0), .65, .9); cama(fogo(4.6), S["lava"], .22, .1, .2); pisca(em("olho", .05), .8, .5)
def rosnado(s, d, g, f=62): # a garganta da serpe
    t = tt(d); h = np.sin(np.pi * np.clip(t / d, 0, 1)) ** .6; a = np.cumsum(f * (1 + .5 * np.sin(np.pi * t / d)) * (1 + .05 * passa(ruido(d), 2, 30) * 6)) / R
    x = np.tanh(3 * (2 * (a % 1) - 1) * (.6 + .4 * np.sin(2 * np.pi * 27 * t))) ; poe((passa(x, 90, 900) + passa(x, 900, 2600) * .5 + passa(ruido(d), 400, 3500) * .5) * h, s, g, 0, .55, efeitos)
rosnado(em("titas", .1), 1.0, .30, 58); fx("i_ferro", em("titas", 1.1), .8, .5, 0, .7); fx("i_terra", em("titas", 1.12), .8, .6, 0, .6); fx("i_ferro", em("titas", 1.75), .8, .45, 0, .7); fx("i_fogo", em("titas", 1.75), .5, .7)
for p, a, b, q in (("naufragio", "p_agua", "i_agua", .30), ("cavalaria", "trompa", "i_gelo", .55), ("corvo", "p_sombra", "i_sombra", .45), ("pendulo", "p_ouro", "i_ouro", .55), ("cadafalso", "p_ferro", "i_ferro", .88), ("farol", "p_luz", "i_luz", .60), ("leviata", "p_agua", "i_agua", .40)):
    fx(a, em("p_" + p, .02), .62, .9, -.15, .4); fx(b, em("p_" + p, q), .85, .85, .1, .4)
fx("sino", em("p_cadafalso", .9), .5, .6, 0, .8); fx("badalada", em("p_pendulo", .55), .5, .8, 0, .6)
for i in range(7): fx("casco_terra", em("p_cavalaria", .12 + i * .15), .55, .85, rng.uniform(-.6, .6))
cama(mar(4.5), S["fecho"], .16, .6, 1.4); cama(vento(4.5), S["fecho"], .08, .5, 1.2)

# ---------- Sala e mistura ----------
L = musica.shape[0]; m = 3.4; t = tt(m); saida = np.zeros((L, 2))
for c in (0, 1):
    h = passa(ruido(m), 170, 4200) * np.exp(-t * 1.9) * np.clip(t / .012, 0, 1); h /= np.sqrt((h ** 2).sum())
    n = L + len(h); saida[:, c] = np.fft.irfft(np.fft.rfft(sala[:, c], n) * np.fft.rfft(h, n), n)[:L]
corte = np.ones(L); i = int((S["vazio"] - .02) * R); corte[i - 300:i] = np.linspace(1, .03, 300); corte[i:int((T - .03) * R)] = .03 # um fôlego antes do título
x = (musica * 1.0 + efeitos * .85 + saida * .42) * corte[:, None]
w = np.fft.rfftfreq(L, 1 / R); curva = 0.66 + 0.34 / (1 + (75 / np.maximum(w, 1)) ** 3) + 1.35 / (1 + (1700 / np.maximum(w, 1)) ** 2.4) # menos subgrave e mais presença: ouve-se em celular
x = np.stack([np.fft.irfft(np.fft.rfft(x[:, c]) * curva, L) for c in (0, 1)], 1)
x = x[:N]; x[:, 0] = passa(x[:, 0], 24, 17000); x[:, 1] = passa(x[:, 1], 24, 17000)
x[-int(R * 1.1):] *= (np.linspace(1, 0, int(R * 1.1)) ** 1.4)[:, None]
q = int(.02 * R); p = np.sqrt(np.convolve((x ** 2).mean(1), np.ones(q * 8) / (q * 8), "same")); x *= (1 / (1 + np.maximum(p / .24 - 1, 0) * .30))[:, None] # compressor suave
# o desenho do volume: começa baixo, cresce pelas terras, cala-se à noite, abre nos chefes e nos poderes
PT = ((0, -8), (2, -8), (4.8, -6.5), (5, -3.2), (11, -3.6), (17, -2.2), (23, -1.4), (29, -1.0), (31, -2.4), (34.5, -4.5), (36.8, -6), (37.2, -9), (39.7, -8), (40, -5.5), (43, -4.5), (45.3, -2), (45.5, -.2), (52.4, -.6), (52.5, .3), (64.9, .8), (65, -3.5), (66.9, 1.2), (67.5, 1), (72, -1))
x /= np.percentile(abs(x), 99.7); x *= 10 ** (np.interp(np.arange(N) / R, [a for a, _ in PT], [b for _, b in PT]) / 20)[:, None]; x = np.tanh(x * 1.12) * .66 # perto de -13 LUFS
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
