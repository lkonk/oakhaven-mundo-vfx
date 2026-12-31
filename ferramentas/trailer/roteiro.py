"""O roteiro do trailer: cada plano com a sua duração (múltiplos de meio segundo, a batida da música) e como passa ao seguinte."""
FPS = 30
# plano, segundos, passagem para o seguinte, letra
PLANOS = [
    ("mar", 5.0, "funde", None),
    ("rosto", 3.0, "corte", None),
    ("calcada", 4.0, "corte", None),
    ("se", 2.5, "mergulho", "Sé dos Afogados"),
    ("vidral", 2.0, "varre_e", "Vidral"),
    ("rubral", 2.0, "varre_d", "Rubral"),
    ("carvalho", 2.0, "tinta", "Carvalhosa"),
    ("serpe_morta", 2.0, "varre_e", "Vale das Lâminas"),
    ("penedia", 2.0, "mergulho", "Penedia Vermelha"),
    ("geada", 2.0, "varre_c", "Muralhas da Geada"),
    ("ilhas", 2.5, "funde", "Arquipélago do Céu"),
    ("horas", 4.0, "funde", "Altalua"),
    ("noite", 3.0, "preto", None),
    ("fundidor", 2.5, "clarao", "O Fundidor"),
    ("viuva", 1.5, "clarao", "A Viúva Branca"),
    ("serpe", 2.5, "tinta", "Urrasca, a Serpe"),
    ("luta1", 1.5, "corte", "O Rei Debaixo"),
    ("luta2", 1.5, "corte", None),
    ("luta3", 2.0, "corte", None),
    ("luta4", 2.0, "varre_d", None),
    ("duelo", 2.0, "corte", None),
    ("duelo_b", 1.5, "mergulho", None),
    ("duelo2", 2.5, "corte", None),
    ("duelo2_b", 1.5, "clarao", None),
    ("p_naufragio", 1.5, "varre_d", None),
    ("p_cavalaria", 1.5, "clarao", None),
    ("p_corvo", 1.0, "varre_e", None),
    ("p_pendulo", 1.0, "clarao", None),
    ("p_matilha", 1.0, "varre_d", None),
    ("p_cadafalso", 1.5, "clarao", None),
    ("p_lanternas", 1.0, "mergulho", None),
    ("p_farol", 1.5, "tinta", None),
    ("p_leviata", 1.5, "clarao", None),
    ("final", 2.0, "corte", None),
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
