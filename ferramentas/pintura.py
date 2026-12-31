#!/usr/bin/env python3
"""pintura.py: transforma as fotografias livres em pinceladas e desenha as folhas. Só tons: a cor vem da terra ou da peça.
Saída: assets/pintura/chao.png (R erva, G terra, B rocha, A calçada), obra.png (R pedra, G tábua, B telha, A reboco), folhas.png.
A fotografia do chão já não vem no jogo: correr antes `texturas_cc0.py chao`."""
import os, numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, uniform_filter
R = os.path.join(os.path.dirname(__file__), '..'); A = R + '/assets/pintura/'; os.makedirs(A, exist_ok=True); N = 1024
fc = Image.open(R + '/assets/texturas/chao_cor.webp').convert('RGB'); fo = Image.open(R + '/assets/texturas/obra_cor.webp').convert('RGB')


def tira(im, c, l, corta=1.0):
    q = im.crop((c * 1024, l * 1024, c * 1024 + 1024, l * 1024 + 1024)); return np.asarray(q.resize((N, N), Image.LANCZOS), np.float32).mean(2) / 255


def kuwahara(a, r):
    """Pinta por manchas: cada ponto fica com a média do quadrante mais liso à sua volta."""
    s = 2 * r + 1; m = uniform_filter(a, r + 1, mode='wrap'); v = uniform_filter(a * a, r + 1, mode='wrap') - m * m; h = r // 2 + 1; o = None; b = None
    for dy, dx in ((-h, -h), (-h, h), (h, -h), (h, h), (0, -h - 1), (0, h + 1), (-h - 1, 0), (h + 1, 0)):
        mm, vv = np.roll(m, (dy, dx), (0, 1)), np.roll(v, (dy, dx), (0, 1))
        if o is None: o, b = mm.copy(), vv.copy()
        else: k = vv < b; o[k] = mm[k]; b[k] = vv[k]
    return o


def pinta(a, raios, contraste, alisa=60):
    a = a - gaussian_filter(a, alisa, mode='wrap')
    for r in raios: a = kuwahara(a, r)
    a = a / (a.std() + 1e-6); a = np.tanh(a * .75) / .75
    luz = a - np.roll(a, (3, 2), (0, 1)); a = a + luz * .5  # a pincelada apanha luz de cima
    return np.clip(.5 + a * contraste, 0, 1)


def pinceladas(n, larg, comp, ang, solta, sem):
    g = np.random.default_rng(sem); im = Image.new('L', (N, N), 128); d = ImageDraw.Draw(im)
    for i in range(n):
        x, y, t, l, w = g.random() * N, g.random() * N, ang + g.normal() * solta, comp * (.5 + g.random()), larg * (.5 + g.random()); c = int(np.clip(128 + g.normal() * 46, 20, 235)); dx, dy = np.cos(t) * l, np.sin(t) * l
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if -l < x + ox < N + l and -l < y + oy < N + l: d.line([(x + ox, y + oy), (x + ox + dx * .5 - dy * .08, y + oy + dy * .5 + dx * .08), (x + ox + dx, y + oy + dy)], fill=c, width=max(1, int(w)))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(.8)), np.float32) / 255


erva = pinceladas(9000, 7, 62, -1.35, .5, 1) * .62 + pinta(tira(fc, 0, 0), (5, 3), .2) * .38
terra = pinta(tira(fc, 1, 2), (7, 4), .17) * .6 + pinceladas(2600, 16, 70, .3, 1.4, 2) * .4
rocha = pinta(tira(fc, 1, 1), (9, 6, 4), .24) * .78 + pinceladas(1400, 18, 120, .1, .35, 3) * .22
calc = pinta(tira(fc, 2, 2), (7, 4), .26, 200)
Image.fromarray((np.stack([erva, terra, rocha, calc], -1) * 255).astype('u1')).save(A + 'chao.png')
pedra = pinta(tira(fo, 0, 0), (6, 4), .2, 200) * .7 + pinceladas(1500, 14, 60, .2, 1.2, 4) * .3
tabua = pinta(tira(fo, 2, 1), (5, 3), .24, 200) * .75 + pinceladas(2600, 5, 150, 1.5708, .04, 5) * .25
telha = pinta(tira(fo, 3, 1), (5, 3), .24, 200)
rebo = pinta(tira(fo, 0, 1), (11, 7), .2) * .55 + pinceladas(2200, 22, 90, .5, .9, 6) * .45
Image.fromarray((np.stack([pedra, tabua, telha, rebo], -1) * 255).astype('u1')).save(A + 'obra.png')

# Folhas: à esquerda um tufo de pinceladas largas, à direita um ramo de agulhas. R tom, A recorte.
E = 3; g = np.random.default_rng(9); W = 512
im = Image.new('LA', (W * 2 * E, W * E), (110, 0)); d = ImageDraw.Draw(im)
def folha(x, y, t, l, w, c):
    p = [];
    for s in np.linspace(0, 1, 9): p.append((s, w * np.sin(np.pi * s ** .8) * .5))
    for s in np.linspace(1, 0, 9): p.append((s, -w * np.sin(np.pi * s ** .8) * .5))
    ct, st = np.cos(t), np.sin(t); q = [((x + ct * a * l - st * b) * E, (y + st * a * l + ct * b) * E) for a, b in p]; d.polygon(q, fill=(int(np.clip(c, 20, 250)), 255))
    d.line([(x * E, y * E), ((x + ct * l * .85) * E, (y + st * l * .85) * E)], fill=(int(np.clip(c * .8, 15, 250)), 255), width=E)
for i in range(380):
    k = i / 380; r = np.sqrt(g.random()) * 205 * (1.02 - .1 * k); a = g.random() * 6.283; x, y = 256 + np.cos(a) * r, 256 + np.sin(a) * r * .94; c = 66 + 122 * k + g.normal() * 16 - (y - 256) * .12
    folha(x, y, a + g.normal() * .7 - .2, 34 + g.random() * 24, 19 + g.random() * 12, c)
def ramo(x0, y0, x1, y1, m, f, w):
    L = np.hypot(x1 - x0, y1 - y0); t0 = np.arctan2(y1 - y0, x1 - x0); d.line([(x0 * E, y0 * E), (x1 * E, y1 * E)], fill=(60, 255), width=int(w * E))
    for i in range(m):
        t = i / m; s = 1 if i % 2 else -1; x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t; a = t0 + s * (.62 + g.random() * .5); l = f * (1 - t * .55) * (.8 + g.random() * .4); c = 84 + g.random() * 110 + 34 * t
        folha(x, y, a, l, 6.5 + g.random() * 3, c)
for i in range(13):
    t = i / 13; s = 1 if i % 2 else -1; X = 530 + t * 415; l = 215 * (1 - t * .74); ramo(X, 256, X + l * .64, 256 + s * l, 34, 44, 5)
ramo(522, 256, 1012, 256, 60, 48, 8)
im = im.resize((W * 2, W), Image.LANCZOS); a = np.asarray(im, np.float32); t = a[..., 0]; al = a[..., 1]
# o tom sangra para fora do recorte, para a borda não escurecer nas miniaturas
m = (al > 128).astype(np.float32); s = gaussian_filter(t * m, 14); w = gaussian_filter(m, 14); t = np.where(al > 128, t, s / np.maximum(w, 1e-3)); t = np.clip(t, 0, 255)
Image.fromarray(np.stack([t, t, t, al], -1).astype('u1')).save(A + 'folhas.png')
Image.fromarray(np.random.default_rng(3).integers(0, 256, (256, 256, 4), dtype='u1')).save(A + 'grao.png')
if '-v' not in __import__('sys').argv: raise SystemExit
v = Image.new('RGB', (1560, 780))
for i, n in enumerate(('chao', 'obra')):
    q = np.asarray(Image.open(A + n + '.png'))
    for k in range(4): v.paste(Image.fromarray(q[..., k]).resize((385, 385)), (k * 390, i * 390))
v.save('/tmp/coz/pint.png'); f = Image.new('RGB', (1024, 512), (40, 60, 90)); q = Image.open(A + 'folhas.png'); f.paste(q.convert('RGB'), (0, 0), q.split()[3]); f.save('/tmp/coz/folhas.png')
