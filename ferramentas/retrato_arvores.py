#!/usr/bin/env python3
"""Junta os quatro retratos em assets/texturas/arvores_longe.webp (1024 x 512), com a cor a passar para lá do recorte."""
import sys
import numpy as np
from PIL import Image

pasta = sys.argv[1]
fora = np.zeros((512, 1024, 4), np.float32)
for i in range(4):
    a = np.asarray(Image.open(f"{pasta}/arvore{i}.png").convert("RGBA"), np.float32) / 255
    a = a.reshape(512, 4, 256, 4, 4)
    peso = a[..., 3:4].sum((1, 3))
    cor = ((a[..., :3] ** 2.2) * a[..., 3:4]).sum((1, 3)) / np.maximum(peso, 1e-4)
    fora[:, i * 256:(i + 1) * 256] = np.dstack([cor ** (1 / 2.2), peso / 16])
fora[:, [0, 255, 256, 511, 512, 767, 768, 1023], 3] = 0
# alarga a cor para fora, para o recorte não ficar com orla escura
cor, cheio = fora[..., :3].copy(), fora[..., 3] > 0.02
for _ in range(24):
    s = np.zeros_like(cor); n = np.zeros(cheio.shape, np.float32)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        c = np.roll(cheio, (dy, dx), (0, 1)); s += np.roll(cor, (dy, dx), (0, 1)) * c[..., None]; n += c
    novo = ~cheio & (n > 0)
    cor[novo] = s[novo] / n[novo][:, None]; cheio |= novo
cor[~cheio] = cor[cheio].mean(0)
saida = (np.dstack([cor, fora[..., 3]]).clip(0, 1) * 255).astype(np.uint8)
Image.fromarray(saida, "RGBA").save("assets/texturas/arvores_longe.webp", quality=92, method=6, exact=True)
print("arvores_longe.webp", saida.shape, "cobre", [round(float(fora[:, i*256:(i+1)*256, 3].mean()), 2) for i in range(4)])
