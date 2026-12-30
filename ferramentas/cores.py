#!/usr/bin/env python3
"""Tabela de cor do jogo (32 x 32 x 32), numa tira de 1024 x 32: assets/texturas/cores.png.
Sombras puxadas para azul-ardósia, luzes para quente, verdes e cianos contidos, fogo e sangue inteiros.
Não mexe nas cores vivas e claras: essas são dos poderes. Uso: python3 ferramentas/cores.py"""
import sys
import numpy as np
from PIL import Image

N = 32


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grade(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    mx, mn = c.max(-1), c.min(-1)
    d = mx - mn
    sat = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    h = np.zeros_like(y)
    s = np.maximum(d, 1e-6)
    h = np.where(mx == r, ((g - b) / s) % 6, h)
    h = np.where((mx == g) & (mx != r), (b - r) / s + 2, h)
    h = np.where((mx == b) & (mx != r) & (mx != g), (r - g) / s + 4, h)
    h = h * 60
    # saturação escolhida por cor
    pts = np.array([0, 25, 45, 70, 110, 160, 200, 240, 290, 340, 360.0])
    val = np.array([1.06, 1.06, 1.0, 0.82, 0.74, 0.78, 0.86, 0.92, 0.95, 1.04, 1.06])
    k = np.interp(h, pts, val)
    vivo = suave(0.42, 0.78, sat * mx)
    k = k * (1 - vivo) + vivo
    o = y[..., None] + (c - y[..., None]) * k[..., None]
    # sombra de ardósia, luz quente
    escuro = (1 - suave(0.05, 0.42, y)) * (1 - vivo)
    claro = suave(0.45, 0.95, y) * (1 - vivo)
    ardosia = np.array([0.90, 0.99, 1.16])
    quente = np.array([1.035, 1.0, 0.925])
    o = o * (1 + (ardosia - 1) * escuro[..., None]) * (1 + (quente - 1) * claro[..., None])
    # joelho e ombro suaves: preto que é preto, branco que não rebenta
    x = np.clip(o, 0, 1)
    curva = x * x * (3 - 2 * x)
    return np.clip(x * 0.80 + curva * 0.20, 0, 1)


e = np.linspace(0, 1, N)
b, g, r = np.meshgrid(e, e, e, indexing="ij")
v = grade(np.stack([r, g, b], -1))
tira = np.concatenate([v[i] for i in range(N)], axis=1)
Image.fromarray((tira * 255 + 0.5).astype(np.uint8)).save(sys.argv[1] if len(sys.argv) > 1 else "assets/texturas/cores.png")
