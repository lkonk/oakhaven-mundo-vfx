#!/usr/bin/env python3
"""Faz as texturas do mundo a partir de fotografias livres (CC0) da Poly Haven.

    python3 ferramentas/texturas_cc0.py [pasta de descargas] [chao] [obra] [folhas] [ervas]

Cada tema junta-se numa grelha que o Godot importa como Texture2DArray: um só material para o chão
inteiro e outro para todas as construções. São dois ficheiros por tema:
    *_cor.webp   cor, já com a sombra das frestas (1024 por camada)
    *_rel.jpg    r e g = relevo (normal), b = altura (512 por camada)
e, à parte, folhas.webp (ramos de abeto e frondes de feto recortados) e ervas.webp (desenhado por este script).
As manchas largas de cada fotografia são alisadas, para não se ver a repetição ao longe, e a cor média
é acertada aqui: é este o sítio para clarear ou escurecer um material.
Só é preciso correr isto para trocar texturas. O jogo não precisa.
"""
import os, sys, urllib.request
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter

AQUI = os.path.dirname(os.path.abspath(__file__))
SAI = os.path.join(AQUI, "..", "assets", "texturas")
CACHE = sys.argv[1] if len(sys.argv) > 1 else "/tmp/cc0"
URL = "https://dl.polyhaven.org/file/ph-assets/%s/%s/%s/%s/%s"

# nome da camada: (fotografia, cor média em sRGB, saturação, força do relevo, quanto alisa as manchas)
CHAO = [
    ("erva", "leafy_grass", (0.272, 0.276, 0.160), 0.62, 1.0, 0.75),
    ("seca", "forrest_ground_01", (0.395, 0.325, 0.190), 0.45, 1.0, 0.75),
    ("mata", "mud_forest", (0.205, 0.168, 0.118), 0.70, 1.1, 0.70),
    ("lama", "brown_mud_03", (0.200, 0.172, 0.140), 0.80, 1.0, 0.55),
    ("rocha", "cliff_side", (0.360, 0.348, 0.338), 0.16, 1.5, 0.80),
    ("cinza", "burned_ground_01", (0.245, 0.235, 0.232), 0.30, 1.1, 0.65),
    ("neve", "snow_02", (0.640, 0.675, 0.730), 0.50, 0.8, 0.85),
    ("terra", "forest_ground_04", (0.305, 0.255, 0.195), 0.75, 1.3, 0.75),
    ("calcada", "cobblestone_floor_04", (0.330, 0.318, 0.295), 0.38, 1.4, 0.70),
]
OBRA = [
    ("pedra", "medieval_blocks_03", (0.395, 0.380, 0.355), 0.55, 1.5, 0.70),
    ("pedra_escura", "rock_wall_08", (0.285, 0.280, 0.285), 0.45, 1.5, 0.75),
    ("laje", "defense_wall", (0.330, 0.325, 0.322), 0.45, 1.3, 0.75),
    ("entulho", "castle_wall_slates", (0.345, 0.330, 0.300), 0.55, 1.5, 0.70),
    ("reboco", "grey_plaster", (0.520, 0.480, 0.405), 0.75, 1.2, 0.35),
    ("viga", "rough_wood", (0.225, 0.172, 0.125), 0.90, 1.3, 0.55),
    ("tabuas", "old_planks_02", (0.290, 0.228, 0.172), 1.00, 1.4, 0.65),
    ("telha", "roof_slates_02", (0.270, 0.222, 0.180), 0.80, 1.6, 0.75),
    ("ardosia", "grey_roof_tiles_02", (0.240, 0.250, 0.266), 0.70, 1.5, 0.75),
    ("casca", "pine_bark", (0.215, 0.180, 0.148), 0.55, 1.4, 0.70),
    ("ferro", "rusty_metal_04", (0.165, 0.148, 0.140), 0.55, 0.8, 0.70),
    ("tecido", "hessian_230", (0.500, 0.500, 0.500), 0.00, 0.9, 0.60),
]


def pega(tipo, nome, mapa, res="1k", ext="jpg"):
    os.makedirs(CACHE, exist_ok=True)
    f = os.path.join(CACHE, f"{nome}_{mapa}.{ext}" if res == "1k" else f"{nome}_{mapa}_{res}.{ext}")
    if not os.path.exists(f):
        u = URL % (tipo, ext, res, nome, f"{nome}_{mapa}_{res}.{ext}")
        with urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "asset-fetch/1.0"})) as r, open(f, "wb") as s:
            s.write(r.read())
    return Image.open(f)


def lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def camada(foto, media, satura, forca, alisa):
    cor = lin(np.asarray(pega("Textures", foto, "diff").convert("RGB").resize((1024, 1024)), np.float32) / 255)
    ao = np.asarray(pega("Textures", foto, "arm").convert("RGB").resize((1024, 1024)), np.float32)[..., 0:1] / 255
    alto = np.asarray(pega("Textures", foto, "disp").convert("L").resize((1024, 1024)), np.float32) / 255
    nor = np.asarray(pega("Textures", foto, "nor_gl").convert("RGB").resize((512, 512), Image.BOX), np.float32) / 127.5 - 1
    cor = cor * (0.35 + 0.65 * ao)
    largo = np.stack([gaussian_filter(cor[..., i], 85, mode="wrap") for i in range(3)], -1)
    cor = cor * (cor.mean((0, 1)) / np.maximum(largo, 1e-4)) ** alisa
    luz = (cor @ np.array([0.2126, 0.7152, 0.0722]))[..., None]
    cor = luz + (cor - luz) * satura
    cor = np.maximum(cor, 0.0) * lin(np.array(media, np.float32)) / np.maximum(cor.mean((0, 1)), 1e-4)
    # claros isolados (pedrinhas, folhas) não podem saltar da média
    pico = lin(np.array(media, np.float32)).mean() * 4.5
    cor = cor / (1 + np.maximum(cor.mean(-1, keepdims=True) - pico * 0.5, 0) / pico)
    alto = alto - gaussian_filter(alto, 120, mode="wrap") * 0.7
    a, b = np.percentile(alto, (1, 99))
    alto = np.clip((alto - a) / max(b - a, 1e-4), 0, 1)
    alto = np.asarray(Image.fromarray((alto * 255).astype(np.uint8)).resize((512, 512), Image.BOX), np.float32) / 255
    xy = nor[..., :2] * forca
    xy = xy / np.maximum(np.sqrt((xy ** 2).sum(-1, keepdims=True) + 1.0 * np.maximum(nor[..., 2:3], 0.2) ** 2), 1e-3)
    return (srgb(cor) * 255 + 0.5).astype(np.uint8), np.dstack([xy * 0.5 + 0.5, alto]) * 255


def grelha(nome, lista, colunas):
    linhas = (len(lista) + colunas - 1) // colunas
    c = np.zeros((linhas * 1024, colunas * 1024, 3), np.uint8)
    r = np.full((linhas * 512, colunas * 512, 3), 128, np.uint8)
    for i, (n, foto, media, satura, forca, alisa) in enumerate(lista):
        x, y = i % colunas, i // colunas
        a, b = camada(foto, media, satura, forca, alisa)
        c[y * 1024:(y + 1) * 1024, x * 1024:(x + 1) * 1024] = a
        r[y * 512:(y + 1) * 512, x * 512:(x + 1) * 512] = (b + 0.5).clip(0, 255).astype(np.uint8)
        print(f"  {i:2d} {n:13s} {foto}")
    Image.fromarray(c).save(os.path.join(SAI, nome + "_cor.webp"), quality=88, method=6)
    Image.fromarray(r).save(os.path.join(SAI, nome + "_rel.jpg"), quality=93, subsampling=0)


def cola(tela, peca, x, y, ang, tam):
    """Cola um raminho com a base em x, y. ang = 0 aponta para cima; negativo, para a direita."""
    p = peca.resize((max(int(peca.width * tam), 2), max(int(peca.height * tam), 2)), Image.LANCZOS)
    q = Image.new("RGBA", (p.height * 2 + p.width,) * 2, (0, 0, 0, 0))
    q.paste(p, (q.width // 2 - p.width // 2, q.height // 2 - p.height), p)
    q = q.rotate(ang, Image.BICUBIC)
    camada = Image.new("RGBA", tela.size, (0, 0, 0, 0))
    camada.paste(q, (int(x) - q.width // 2, int(y) - q.height // 2), q)
    tela.alpha_composite(camada)


def pernada(pecas, rng):
    """Uma pernada de abeto inteira, da esquerda (tronco) para a direita (ponta), em 1024 x 340."""
    t = Image.new("RGBA", (2048, 680), (0, 0, 0, 0))
    for camada in range(2): # atrás, os raminhos à sombra; à frente, os que apanham luz
        for i in range(17):
            f = i / 16
            for s in (-1, 1):
                p = pecas[rng.integers(0, 4)]
                comp = 335 * (0.60 + 0.50 * np.sin(np.pi * min(0.25 + f * 0.75, 1.0))) * rng.uniform(0.85, 1.15) * (1.0 - 0.25 * f)
                cola(t, p, 30 + f * 1640, 340 + s * 5, -90 + s * rng.uniform(34, 66) * (1.0 - 0.50 * f), comp / p.height)
        for i in range(8):
            cola(t, pecas[rng.integers(0, 4)], 20 + i * 215, 340, -90 + rng.uniform(-6, 6), 0.62 * (1.0 - 0.05 * i))
        if camada == 0:
            v = np.asarray(t, np.float32).copy()
            v[..., :3] *= 0.52
            t = Image.fromarray(v.astype(np.uint8))
    cola(t, pecas[2], 1600, 340, -90, 0.66)
    return t.resize((1024, 340), Image.LANCZOS)


def folhas():
    """Atlas de 1024 x 1024: duas pernadas de abeto em cima; em baixo três frondes de feto e a casca do tronco."""
    m = pega("Models", "fir_sapling_medium", "twigs_diff", "2k").convert("RGB").resize((2048, 2048))
    m.putalpha(pega("Models", "fir_sapling_medium", "twigs_alpha", "2k", "png").convert("L").resize((2048, 2048)))
    # os quatro raminhos da fotografia que servem, em fracções da largura
    pecas = [m.crop([int(v * 2048) for v in b]) for b in ((0.190, 0.044, 0.430, 0.314), (0.650, 0.036, 0.942, 0.372), (0.306, 0.398, 0.648, 0.780), (0.630, 0.450, 0.960, 0.834))]
    rng = np.random.default_rng(7)
    atlas = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    for r in range(2):
        atlas.paste(pernada(pecas, rng), (0, r * 342))
    f = pega("Models", "fern_02", "diff").convert("RGB").resize((1024, 1024))
    a = np.asarray(pega("Models", "fern_02", "alpha", "1k", "png"), np.float32)
    f.putalpha(Image.fromarray((a / a.max() * 255).astype(np.uint8)).resize((1024, 1024)))
    for i, b in enumerate(((0.090, 0.108, 0.234, 0.956), (0.322, 0.018, 0.452, 0.768), (0.720, 0.104, 0.840, 0.868))):
        atlas.paste(f.crop([int(v * 1024) for v in b]).resize((250, 336), Image.LANCZOS), (i * 256 + 3, 686))
    c = sangra(atlas)
    # verdes puxados para o frio e escuros: a cor final afina-se no material
    l = lin(c[..., :3]); luz = (l @ np.array([0.2126, 0.7152, 0.0722]))[..., None]
    l = luz + (l - luz) * 0.62
    c = np.dstack([srgb(l), c[..., 3]])
    casca = Image.fromarray(camada(*[x for x in OBRA if x[0] == "casca"][0][1:])[0])
    c[684:1024, 764:1024, :3] = np.asarray(casca.resize((260, 340), Image.LANCZOS), np.float32) / 255
    c[684:1024, 764:1024, 3] = 1.0
    Image.fromarray((c * 255 + 0.5).clip(0, 255).astype(np.uint8)).save(os.path.join(SAI, "folhas.webp"), quality=90, method=6, exact=True)


def sangra(img, voltas=48):
    """Enche o vazio com a cor da borda: sem isto as folhas ganham um risco escuro à volta."""
    d = np.asarray(img, np.float32) / 255
    cor, a = d[..., :3] * d[..., 3:4], d[..., 3].copy()
    peso = a.copy()
    s = 1.0
    while s < voltas:
        c2 = np.stack([gaussian_filter(cor[..., i], s) for i in range(3)], -1)
        p2 = gaussian_filter(peso, s)
        falta = peso < 0.5
        cor[falta] = c2[falta]
        peso[falta] = p2[falta]
        s *= 2
    c = cor / np.maximum(peso, 1e-3)[..., None]
    return np.dstack([c, a])


def lamina(d, x, base, alto, curva, largo, cor0, cor1, rng):
    """Uma folha de erva: fita que afina, dobrada para um lado, mais clara na ponta."""
    n = 14
    pts = []
    for i in range(n + 1):
        f = i / n
        pts.append((x + curva * f ** 2.1, base - alto * f * (1.0 - 0.16 * abs(curva) / max(alto, 1) * f), largo * (1.0 - f) ** 0.62))
    for i in range(n):
        (x0, y0, w0), (x1, y1, w1) = pts[i], pts[i + 1]
        f = (i + 0.5) / n
        c = [cor0[k] + (cor1[k] - cor0[k]) * f ** 0.8 for k in range(3)]
        for lado, luz in ((-1, 0.80), (1, 1.12)): # a nervura parte a folha em dois tons
            d.polygon([(x0, y0), (x0 + lado * w0, y0), (x1 + lado * w1, y1), (x1, y1)], fill=tuple(int(min(v * luz, 1.0) * 255) for v in c) + (255,))


def ervas():
    """Atlas de 1024 x 512, desenhado aqui: dois tufos de prado, um de erva alta com espiga e um de junco."""
    rng = np.random.default_rng(11)
    k = 4
    atlas = Image.new("RGBA", (1024, 512), (0, 0, 0, 0))

    def folha(w, h, quantas, faz):
        t = Image.new("RGBA", (w * k, h * k), (0, 0, 0, 0))
        d = ImageDraw.Draw(t)
        for i in range(quantas):
            faz(d, i / max(quantas - 1, 1), w * k, h * k)
        return t.resize((w, h), Image.LANCZOS)

    def prado(d, f, w, h):
        x = w * (0.5 + 0.42 * np.clip(rng.normal(0, 0.55), -1, 1))
        alto = h * rng.uniform(0.42, 0.95) * (1.0 - 0.45 * abs(x / w - 0.5) * 2 * 0.8)
        seca = rng.random() < 0.16
        luz = (0.45 + 0.55 * f) * rng.uniform(0.85, 1.15)
        c1 = np.array([0.60, 0.55, 0.36] if seca else [0.42, 0.50, 0.27]) * luz
        lamina(d, x, h, alto, rng.uniform(-0.17, 0.17) * w * (0.6 + abs(x / w - 0.5)), rng.uniform(4.5, 8.5) * k / 4 * 2.2, c1 * 0.42, c1, rng)

    def alta(d, f, w, h):
        x = w * (0.5 + 0.30 * np.clip(rng.normal(0, 0.6), -1, 1))
        luz = (0.5 + 0.5 * f) * rng.uniform(0.85, 1.12)
        c1 = np.array([0.66, 0.54, 0.33]) * luz
        alto = h * rng.uniform(0.45, 0.88)
        cur = rng.uniform(-0.20, 0.20) * w
        lamina(d, x, h, alto, cur, rng.uniform(5, 8) * k / 4 * 1.7, c1 * 0.45, c1, rng)
        if rng.random() < 0.55: # espiga
            px, py = x + cur, h - alto * (1.0 - 0.16 * abs(cur) / alto)
            for g in range(16):
                q = g / 15
                r = (7.5 - 4.0 * q) * k / 4 * 1.7
                gx, gy = px + cur * 0.16 * q + (-1) ** g * r * 0.8, py + h * 0.035 - q * h * 0.115
                c = c1 * rng.uniform(0.85, 1.2)
                d.ellipse((gx - r * 0.75, gy - r * 1.7, gx + r * 0.75, gy + r * 1.7), fill=tuple(int(min(v, 1) * 255) for v in c) + (255,))

    def junco(d, f, w, h):
        x = w * (0.5 + 0.34 * np.clip(rng.normal(0, 0.6), -1, 1))
        luz = (0.45 + 0.55 * f) * rng.uniform(0.85, 1.12)
        c1 = np.array([0.36, 0.38, 0.22] if rng.random() < 0.6 else [0.48, 0.40, 0.25]) * luz
        alto = h * rng.uniform(0.40, 0.97)
        lamina(d, x, h, alto, rng.uniform(-0.24, 0.24) * w, rng.uniform(9, 15) * k / 4 * 1.7, c1 * 0.40, c1, rng)
        if f > 0.62 and rng.random() < 0.55: # tabua
            t, y = 3.2 * k, h * rng.uniform(0.08, 0.26)
            d.line((x, h, x + w * 0.02, y), fill=(92, 78, 50, 255), width=int(2.0 * k))
            d.rounded_rectangle((x + w * 0.02 - t, y, x + w * 0.02 + t, y + h * 0.13), t, fill=(74, 46, 28, 255))

    atlas.paste(folha(512, 256, 120, prado), (0, 0))
    atlas.paste(folha(512, 256, 92, prado), (0, 256))
    atlas.paste(folha(256, 512, 46, alta), (512, 0))
    atlas.paste(folha(256, 512, 30, junco), (768, 0))
    c = sangra(atlas, 24)
    Image.fromarray((c * 255 + 0.5).clip(0, 255).astype(np.uint8)).save(os.path.join(SAI, "ervas.webp"), quality=92, method=6, exact=True)


if __name__ == "__main__":
    os.makedirs(SAI, exist_ok=True)
    so = sys.argv[2:] or ["chao", "obra", "folhas", "ervas"]
    if "chao" in so:
        grelha("chao", CHAO, 3)
    if "obra" in so:
        grelha("obra", OBRA, 4)
    if "folhas" in so:
        folhas()
    if "ervas" in so:
        ervas()
