"""Compõe a trilha e os sons do trailer (numpy). Correr na raiz: python3 ferramentas/trilha_trailer.py saida.wav"""
import sys, wave, numpy as np
R = 48000; DUR = 39.6; N = int(R * DUR)
rng = np.random.default_rng(13)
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
    with wave.open("mundo_vfx/sons/%s.wav" % nome) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768.0; r = w.getframerate()
    return np.interp(np.arange(int(len(x) * R / r)) * r / R, np.arange(len(x)), x)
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

# ---------- Música: ré menor, 100 batidas por minuto ----------
D, Bb, Gm, F, C, A = (50, 57, 62, 65), (46, 53, 58, 62), (43, 50, 58, 62), (41, 53, 57, 60), (48, 52, 55, 64), (45, 52, 57, 61)
sino(.30, nota(50), 1.0, 6.5); sino(4.8, nota(50), .42, 5, -.4); sino(8.4, nota(53), .30, 5, .4)
t = tt(24.2); b = sum(serra(nota(26) * k, 24.2, 0, k) for k in (1, 1.003, 2.0)) # bordão
poe(passa(b, 30, 230) * np.clip(t / 5, 0, 1) * np.clip((24.2 - t) / .5, 0, 1) * (.75 + .25 * np.sin(2 * np.pi * t / 4.8)), 2.2, .17, 0, .3)
for s, d, c, g in ((2.4, 2.4, D, .045), (4.8, 2.4, Bb, .055), (7.2, 2.4, Gm, .062), (9.6, 2.4, D, .066), (12.0, 2.4, F, .072), (14.4, 1.2, C, .08), (15.6, 2.4, D, .088), (18.0, 1.2, Bb, .092), (19.2, 1.2, Gm, .098), (20.4, 1.2, A, .105)):
    cordas(c, s, d, g, 1300 + s * 45)
for s, d, n in ((4.8, 1.2, 74), (6.0, .6, 77), (6.6, .6, 76), (7.2, 1.8, 70), (9.0, .6, 69), (9.6, 1.8, 74), (11.4, .6, 76), (12.0, 1.8, 77), (13.8, .6, 81), (14.4, 1.2, 79)):
    cordas((n,), s, d, .058, 3200, .18, .35, .8, 3) # canto
r5 = {0: 38, 1: 38, 2: 45, 3: 38, 4: 41, 5: 38, 6: 45, 7: 40}
for i in range(20): curta(r5[i % 8], 9.6 + i * .3, .10 + i * .003, pan=-.2)
raiz = lambda s: 38 if s < 18 else 34 if s < 19.2 else 43 if s < 20.4 else 45
for i in range(40):
    s = 15.6 + i * .15; curta(raiz(s) + (12 if i % 4 == 2 else 7 if i % 8 == 5 else 0), s, (.17 if i % 4 == 0 else .115) + i * .0012, .17, 1700, .25 if i % 2 else -.25)
for s, g in ((7.2, .45), (9.6, .6), (12.0, .5), (14.4, .6), (15.0, .5), (15.3, .55)): tambor(s, g)
for b0 in np.arange(15.6, 21.5, 1.2):
    for o, g, f in ((0, 1, 52), (.45, .5, 70), (.6, .75, 58), (.9, .55, 70), (1.05, .5, 74)): tambor(b0 + o, g * (.75 + (b0 - 15.6) * .04), f, rng.uniform(-.35, .35))
sobe(15.6, 2.2, .30); baque(15.6, .85); metal(15.6, 26, 2.6, .20); metal(19.2, 31, 1.4, .15); metal(20.4, 33, 1.3, .17); sobe(21.6, 1.2, .26)
# catedral: só coro e sino
baque(21.6, .40); sino(21.7, nota(45), .75, 5); coro((50, 57, 62, 69), 21.6, 2.4, .15); coro((46, 58, 65, 70), 24.0, 1.9, .18); cordas((62, 74), 21.6, 4.6, .035, 2600, 1.2, .4)
metal(25.2, 26, 1.3, .20); tambor(25.2, .8, 48); sobe(26.4, 1.2, .42)
# montagem: seis golpes de 0,8 s, em tercinas
for i, (r0, c) in enumerate(((38, D), (38, D), (34, Bb), (34, Bb), (43, Gm), (45, A))):
    s = 26.4 + i * .8; baque(s, .62, 1.6); metal(s, r0 - 12, .8, .19 + i * .008); cordas(c, s, .8, .10 + i * .006, 3000, .03, .12); coro([n + 12 for n in c[1:]], s, .75, .22 + i * .02, .05, .2)
    for k in range(6): tambor(s + k * .8 / 6, (1, .4, .5, .8, .5, .6)[k] * .8, (50, 72, 72, 58, 72, 66)[k], (-.3, .3)[k % 2]); curta(r0 + (0, 0, 12, 0, 7, 12)[k], s + k * .8 / 6, .19, .14, 2200)
sobe(31.2, 1.6, .34)
# silêncio, o colosso e o corte
baque(31.2, .75, 4.5); t = tt(4.7); poe(passa(serra(nota(26), 4.7) + serra(nota(26) * 1.004, 4.7), 25, 170) * np.clip(t / 1.5, 0, 1), 31.25, .16, 0, .4)
sino(31.9, nota(38), .5, 4); coro((50, 57, 62), 32.4, 1.6, .14, 1.0, .5); coro((50, 57, 62, 65, 69, 74), 33.6, 2.3, .40, 1.6, .12); cordas((38, 50, 57, 62, 65, 74), 33.6, 2.35, .10, 3200, 1.9, .06)
metal(32.4, 26, 2.0, .16); metal(34.1, 26, 1.9, .24); sobe(36.0, 2.4, .42)
for i in range(12): tambor(34.2 + 1.8 * (1 - (1 - i / 12) ** 1.5), .25 + i * .05, 50)
baque(36.0, 1.05, 4.5); sino(36.0, nota(50), 1.0, 6); sino(36.0, nota(38), .55, 6); metal(36.0, 26, 3.2, .22); cordas((38, 50, 57, 62), 36.0, 2.2, .06, 1500, .02, 1.6); coro((50, 57, 62), 36.0, 1.6, .13, .02, 2.0)

# ---------- Sons das cenas ----------
cama(mar(8.2), 1.6, .26, 1.6, .5); cama(vento(8.0), 1.8, .13, 1.4, .5); cama(passa(ruido(7.4), 2500, 9000), 2.4, .022, .8, .3)
trovao(3.95, .62); trovao(6.15, .5, .3); trovao(8.5, .62, .7); cama(fogo(2.4), 7.2, .13, .1, .1)
cama(vento(6.4, (260, 620, 1500)), 9.5, .24, .3, .4)
for i in range(6): fx("passo_terra", 9.9 + i * .58, .16, .8, .1)
fx("fogo", 13.35, .55, .7); cama(fogo(2.2), 13.4, .14, .3, .2); fx("magia", 13.3, .3, .8)
for i, p in enumerate((-.6, .5, -.1, .8, -.8)): fx("sussurro", 13.9 + i * .2, .30, .8 + i * .07, p, .8)
cama(fogo(6.0), 15.6, .14, .1, .1); cama(vento(6.0, (120, 300, 620)), 15.6, .12, .1, .1)
for i, q in enumerate((.55, .95, 1.0, 1.25, 1.35, 1.45, 1.6)): fx("rosna", 15.6 + q, .20 + .02 * i, .8 + .06 * (i % 4), (-.6, .5, 0, .7, -.7, .2, -.3)[i], .4)
for i in range(5): fx("passo_terra", 19.25 + i * .24, .42, 1.0, -.1 + i * .05)
fx("rosna", 19.5, .3, 1.1, .4)
fx("corta", 20.4, .55, .8); fx("metal", 20.52, .45, .9); fx("carne", 20.53, .7, .85); fx("morte", 20.62, .3, .9, -.2); fx("corta", 20.95, .6, .7, .2); fx("carne", 21.12, .5, .8)
cama(vento(4.8, (90, 210, 400)), 21.6, .13, .3, .2, .6)
for i in range(6): fx("passo_pedra", 21.95 + i * .55, .22, .85, .1, .9)
fx("passo_pesado", 25.45, .6, .7, 0, .7); fx("metal", 25.5, .22, .5, 0, .8); fx("aviso", 25.7, .22, .7, 0, .8)
fx("pancada", 26.62, .9, .75); fx("estoura", 26.64, .8, .7); fx("estoura", 27.2, .6, .6); fx("rosna", 27.3, .35, .8)
for q in (0, .22, .5, .72): trovao(28.0 + q, .42, 1.1)
fx("rosna", 28.8, .4, .6); fx("pancada", 29.22, 1.0, .65); fx("poder", 29.6, .6, .9); fx("estoura", 29.75, .5, 1.0); fx("poder", 30.12, .8, .75); fx("aparo", 30.5, .75, .9, 0, .6); fx("metal", 30.5, .6, .8); fx("corta", 30.8, .45, .7)
d = 4.7; t = tt(d); cama(passa(ruido(d), 24, 130) * np.interp(t, (0, .5, 1.2, 3.2, 4.7), (.15, .3, 1, .8, .5)) * 1.5, 31.3, .42, .3, .05) # a terra a tremer
for i, q in enumerate((.6, 1.3, 2.1, 2.7)): fx("metal", 31.2 + q, .20, .32 + .04 * i, (-.3, .3, -.1, .1)[i], .9); fx("passo_pesado", 31.2 + q, .7, .5, 0, .6)
cama(vento(4.6, (110, 260, 520)), 31.3, .16, .4, .05); fx("aviso", 34.1, .55, .45, 0, 1.0); fx("viagem", 34.05, .4, .6, 0, .7)
cama(fogo(3.6), 36.0, .07, .3, 1.2)

# ---------- Sala e mistura ----------
L = musica.shape[0]; m = 3.4; t = tt(m); saida = np.zeros((L, 2))
for c in (0, 1):
    h = passa(ruido(m), 170, 4200) * np.exp(-t * 1.9) * np.clip(t / .012, 0, 1); h /= np.sqrt((h ** 2).sum())
    n = L + len(h); saida[:, c] = np.fft.irfft(np.fft.rfft(sala[:, c], n) * np.fft.rfft(h, n), n)[:L]
corte = np.ones(L); i = int(35.93 * R); corte[i - 300:i] = np.linspace(1, .12, 300); corte[i:int(36.0 * R)] = .12 # um fôlego antes do título
x = (musica * 1.0 + efeitos * .85 + saida * .42) * corte[:, None]
w = np.fft.rfftfreq(L, 1 / R); curva = 0.66 + 0.34 / (1 + (75 / np.maximum(w, 1)) ** 3) + 1.35 / (1 + (1700 / np.maximum(w, 1)) ** 2.4) # menos subgrave e mais presença: ouve-se em celular
x = np.stack([np.fft.irfft(np.fft.rfft(x[:, c]) * curva, L) for c in (0, 1)], 1)
x = x[:N]; x[:, 0] = passa(x[:, 0], 24, 17000); x[:, 1] = passa(x[:, 1], 24, 17000)
x[-int(R * 1.1):] *= (np.linspace(1, 0, int(R * 1.1)) ** 1.4)[:, None]
q = int(.02 * R); p = np.sqrt(np.convolve((x ** 2).mean(1), np.ones(q * 8) / (q * 8), "same")); x *= (1 / (1 + np.maximum(p / .20 - 1, 0) * .45))[:, None] # compressor suave
x /= np.percentile(abs(x), 99.9); x = np.tanh(x * 1.05) * .86
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
