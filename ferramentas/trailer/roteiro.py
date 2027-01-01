"""O roteiro do trailer: cada plano com a sua duração (múltiplos de meio segundo, a batida da música) e como passa ao seguinte."""
FPS = 30
# plano, segundos, passagem para o seguinte, letra
PLANOS = [
    ("mar", 5.0, "funde", None),
    ("calcada", 4.0, "corte", None),
    ("se", 2.5, "mergulho", "Sé dos Afogados"),
    ("vidral", 2.0, "varre_e", "Vidral"),
    ("rubral", 2.0, "varre_d", "Rubral"),
    ("carvalho", 2.0, "tinta", "Carvalhosa"),
    ("serpe_morta", 2.0, "varre_e", "Vale das Lâminas"),
    ("dragoes", 2.0, "varre_d", "Estreito dos Dragões"),
    ("penedia", 2.0, "mergulho", "Penedia Vermelha"),
    ("geada", 2.0, "varre_c", "Muralhas da Geada"),
    ("sorvo", 2.5, "varre_c", "Ruína do Sorvedouro"),
    ("ilhas", 2.5, "funde", "Arquipélago do Céu"),
    ("horas", 4.0, "funde", "Altalua"),
    ("estrela", 2.5, "funde", "Castelo da Estrela"),
    ("vulto", 3.0, "preto", None),
    ("olhos_a", 3.0, "corte", "Torre dos Mil Olhos"),
    ("olhos_b", 2.5, "clarao", None),
    ("olhos_c", 2.5, "tinta", None),
    ("lava", 2.0, "varre_d", "Fornalha dos Mortos"),
    ("titas", 2.5, "clarao", None),
    ("p_naufragio", 2.0, "varre_d", None),
    ("p_corvo", 1.5, "clarao", None),
    ("p_cavalaria", 2.0, "varre_e", None),
    ("p_pendulo", 1.5, "clarao", None),
    ("p_cadafalso", 1.5, "clarao", None),
    ("p_farol", 2.0, "tinta", None),
    ("p_leviata", 2.0, "clarao", None),
    ("olho", 2.0, "corte", None),
    ("vazio", 0.5, "corte", None),
    ("fecho", 4.5, "corte", None),
]


def inicios():
    t, s = 0.0, {}
    for n, d, _, _ in PLANOS:
        s[n] = t
        t += d
    return s, t


if __name__ == "__main__":
    s, t = inicios()
    print(t, s)
