class_name PowersRegistry
extends RefCounted
## Os 43 poderes: nomes, custos, tempos e o que cada um faz à luta. Só dados; quem os cumpre é MagiaCalcada,
## quem os desenha é VfxRig3D (12 a 42) ou a cena própria (0 a 11).
##
##   fases   segundos de cada tempo: antecipação, aviso (a forma no chão), impacto, dissipação
##   mira    onde nasce: alvo, frente (à frente do herói, a `longe` metros), eu (no herói), segue (anda com o herói)
##   raio    o do aviso no chão, em metros
##   dano    base; cada ato bate `x` vezes isto. Os atos contam-se desde o lançamento (t, de, ate em segundos)
##   vem     como se aprende: inicio, [nivel, n], [fogueira, lugar], [senhor, quem], [folha, n], arca
##
## Os índices ficam escritos nas partidas guardadas: acrescentar sempre no fim.

const TOTAL := 43
const NA_MAO := 4
## Ritmo mínimo entre dois lançamentos, seja qual for o poder.
const FOLEGO := 0.55
## Perfil Mínima: quantas instâncias pesa cada cena própria (0 a 11) na reserva.
const PESO_CENA := 6

const LISTA: Array[Dictionary] = [
	{"id": "selo_de_brasa", "nome": "Selo de Brasa", "escola": "fogo", "icone": "brasa", "frase": "Um selo desenha-se no chão, cala-se e rebenta em coluna de fogo.", "vem": "inicio", "gemas": 1, "descanso": 6.0, "dano": 80.0, "mira": "alvo", "raio": 4.5, "fases": [0.35, 0.9, 1.75, 2.0], "efeito": ["queima", 3.0, 7.0]},
	{"id": "muralha_de_gelo", "nome": "Muralha de Gelo", "escola": "gelo", "icone": "gelo", "frase": "Cristais rompem o chão e prendem quem lá estiver.", "vem": ["nivel", 3], "gemas": 1, "descanso": 7.0, "dano": 78.0, "mira": "alvo", "raio": 4.5, "fases": [0.15, 0.4, 3.45, 0.9], "efeito": ["gela", 1.6, 1.0]},
	{"id": "singularidade", "nome": "Singularidade", "escola": "vazio", "icone": "vazio", "frase": "Um núcleo negro puxa tudo para o meio e rebenta ao fechar.", "vem": "arca", "gemas": 2, "descanso": 12.0, "dano": 48.0, "mira": "alvo", "raio": 4.5, "fases": [0.4, 0.6, 2.4, 1.0], "efeito": ["abranda", 1.5, 0.4], "puxa": 5.0},
	{"id": "tempestade", "nome": "Tempestade do Sineiro", "escola": "raio", "icone": "raio", "frase": "Raios seguidos, ao compasso de um sino.", "vem": ["nivel", 8], "gemas": 2, "descanso": 10.0, "dano": 34.0, "mira": "alvo", "raio": 4.5, "fases": [0.3, 0.5, 2.6, 1.2], "efeito": ["atordoa", 0.7, 1.0]},
	{"id": "ceifa_da_lua", "nome": "Ceifa da Lua", "escola": "lua", "icone": "noite", "frase": "Três crescentes de luar cortam o ar.", "vem": ["nivel", 5], "gemas": 1, "descanso": 6.0, "dano": 66.0, "mira": "alvo", "raio": 4.0, "fases": [0.2, 0.3, 1.2, 1.3]},
	{"id": "mare_dos_afogados", "nome": "Maré dos Afogados", "escola": "agua", "icone": "agua", "frase": "Uma vaga negra levanta-se do chão seco.", "vem": "arca", "gemas": 2, "descanso": 10.0, "dano": 42.0, "mira": "alvo", "raio": 4.5, "fases": [0.3, 0.6, 2.4, 1.2], "efeito": ["abranda", 2.5, 0.5]},
	{"id": "lanca_solar", "nome": "Lança Solar", "escola": "luz", "icone": "luz", "frase": "Um feixe de sol crava-se no alvo.", "vem": ["nivel", 7], "gemas": 1, "descanso": 7.0, "dano": 26.0, "mira": "alvo", "raio": 3.5, "fases": [0.4, 0.5, 1.6, 1.0], "efeito": ["queima", 2.0, 6.0]},
	{"id": "espinheiro", "nome": "Espinheiro", "escola": "terra", "icone": "raiz", "frase": "Raízes com espinhos agarram e apertam.", "vem": "arca", "gemas": 2, "descanso": 10.0, "dano": 48.0, "mira": "alvo", "raio": 4.5, "fases": [0.3, 0.5, 2.8, 1.2], "efeito": ["prende", 2.0, 1.0]},
	{"id": "queda_de_estrelas", "nome": "Queda de Estrelas", "escola": "fogo", "icone": "estrela", "frase": "Pedras a arder caem sobre o alvo. A última é a maior.", "vem": "arca", "gemas": 3, "descanso": 16.0, "dano": 42.0, "mira": "alvo", "raio": 5.0, "fases": [0.4, 0.8, 2.6, 1.6], "efeito": ["queima", 3.0, 6.0]},
	{"id": "revoada", "nome": "Revoada de Corvos", "escola": "sombra", "icone": "corvo", "frase": "Um bando de sombra mergulha, uma e outra vez.", "vem": ["nivel", 10], "gemas": 1, "descanso": 8.0, "dano": 9.0, "mira": "alvo", "raio": 3.5, "fases": [0.3, 0.4, 3.0, 1.0]},
	{"id": "correntes", "nome": "Correntes do Penitente", "escola": "ferro", "icone": "corrente", "frase": "Correntes prendem o alvo e puxam-no ao chão.", "vem": "arca", "gemas": 2, "descanso": 10.0, "dano": 45.0, "mira": "alvo", "raio": 4.0, "fases": [0.3, 0.6, 2.4, 1.2], "efeito": ["prende", 1.8, 1.0]},
	{"id": "tufao", "nome": "Tufão de Cinzas", "escola": "vento", "icone": "tufao", "frase": "Um remoinho de cinza corre e tritura.", "vem": "arca", "gemas": 3, "descanso": 16.0, "dano": 14.0, "mira": "alvo", "raio": 4.5, "fases": [0.4, 0.8, 4.0, 1.2], "puxa": 2.5},

	# ---------- Escola ----------
	{"id": "centelha", "nome": "Centelha", "escola": "fogo", "icone": "centelha", "frase": "Três brasas que perseguem o alvo e lhe pegam fogo.", "vem": "inicio", "gemas": 1, "descanso": 4.0, "dano": 26.0, "mira": "eu", "raio": 0.0, "fases": [0.08, 0.1, 0.6, 0.5], "atos": [{"faz": "tiros", "t": 0.1, "quantos": 3, "abre": 0.55, "x": 1.0, "efeito": ["queima", 3.0, 6.0]}]},
	{"id": "estilha", "nome": "Estilha", "escola": "gelo", "icone": "estilha", "frase": "Um leque de sete lascas de gelo que atravessam tudo.", "vem": ["nivel", 2], "gemas": 1, "descanso": 6.0, "dano": 58.0, "mira": "eu", "raio": 0.0, "fases": [0.1, 0.12, 0.65, 0.8], "atos": [{"faz": "leque", "t": 0.2, "v": 21.0, "longe": 13.0, "arco": 52.0, "x": 1.0, "efeito": ["abranda", 2.5, 0.5], "empurra": 2.0}]},
	{"id": "vaga", "nome": "Vaga", "escola": "agua", "icone": "vaga", "frase": "Uma onda varre o caminho e parte guardas.", "vem": ["fogueira", "nau"], "gemas": 1, "descanso": 7.0, "dano": 62.0, "mira": "eu", "raio": 0.0, "fases": [0.15, 0.15, 1.2, 0.6], "atos": [{"faz": "vaga", "t": 0.25, "v": 13.0, "dur": 1.15, "meia": 3.2, "x": 1.0, "empurra": 13.0, "abala": 60.0}]},
	{"id": "veu", "nome": "Véu", "escola": "lua", "icone": "veu", "frase": "Sete segundos: corta o dano e devolve o que te atiram.", "vem": "inicio", "gemas": 1, "descanso": 16.0, "dano": 0.0, "mira": "segue", "raio": 1.9, "fases": [0.15, 0.25, 7.0, 0.8], "atos": [{"faz": "guarda", "t": 0.2, "dur": 7.0, "corta": 0.6, "raio": 1.7, "tiros": "devolve"}]},
	{"id": "roda_de_brasa", "nome": "Roda de Brasa", "escola": "fogo", "icone": "roda", "frase": "Um anel de fogo à tua volta, que fica a arder.", "vem": ["nivel", 4], "gemas": 1, "descanso": 10.0, "dano": 54.0, "mira": "eu", "raio": 4.8, "fases": [0.15, 0.2, 5.6, 0.9], "atos": [{"faz": "fere", "t": 0.3, "raio": 4.8, "x": 1.0, "empurra": 9.0, "efeito": ["queima", 3.0, 6.0]}, {"faz": "zona", "de": 0.8, "ate": 6.0, "raio": 4.6, "cada": 0.8, "x": 0.12, "efeito": ["queima", 1.5, 6.0]}]},
	{"id": "chao_de_vidro", "nome": "Chão de Vidro", "escola": "gelo", "icone": "vidro", "frase": "O chão gela à tua frente e prende quem lá estiver.", "vem": ["fogueira", "torre"], "gemas": 1, "descanso": 10.0, "dano": 40.0, "mira": "frente", "longe": 4.8, "raio": 5.0, "fases": [0.2, 0.25, 5.6, 0.9], "atos": [{"faz": "fere", "t": 0.4, "raio": 5.0, "x": 1.0, "empurra": 1.0, "efeito": ["gela", 2.0, 1.0]}, {"faz": "zona", "de": 2.0, "ate": 6.4, "raio": 4.8, "cada": 0.5, "x": 0.0, "efeito": ["abranda", 0.8, 0.45]}]},
	{"id": "sorvedouro", "nome": "Sorvedouro", "escola": "agua", "icone": "sorvedouro", "frase": "Um remoinho puxa as bestas para o meio e esmaga-as.", "vem": ["nivel", 9], "gemas": 2, "descanso": 13.0, "dano": 22.0, "mira": "alvo", "raio": 5.4, "fases": [0.2, 0.45, 4.2, 1.0], "atos": [{"faz": "zona", "de": 0.5, "ate": 4.7, "raio": 5.4, "cada": 0.5, "x": 0.6, "puxa": 5.0}, {"faz": "fere", "t": 4.8, "raio": 4.4, "x": 3.2, "empurra": 8.0}]},

	# ---------- Dons ----------
	{"id": "passo_de_nevoa", "nome": "Passo de Névoa", "escola": "vento", "icone": "nevoa", "frase": "Desfazes-te em névoa sete metros. Quem atravessares perde o aprumo.", "vem": "inicio", "gemas": 1, "descanso": 4.0, "dano": 24.0, "mira": "eu", "raio": 0.0, "fases": [0.05, 0.05, 0.32, 0.7], "atos": [{"faz": "investida", "t": 0.02, "dur": 0.30, "longe": 7.0, "x": 1.0, "abala": 80.0, "some": true}]},
	{"id": "jardim_de_lumes", "nome": "Jardim de Lumes", "escola": "terra", "icone": "cogumelo", "frase": "Um círculo de cogumelos: a ti cura-te, às bestas envenena-as.", "vem": ["fogueira", "breu"], "gemas": 2, "descanso": 16.0, "dano": 10.0, "mira": "eu", "raio": 4.6, "fases": [0.2, 0.5, 8.4, 1.0], "atos": [{"faz": "zona", "de": 0.6, "ate": 9.0, "raio": 4.6, "cada": 0.7, "x": 0.35, "efeito": ["veneno", 2.5, 7.0], "cura": 5.5}]},
	{"id": "juramento_dos_reis", "nome": "Juramento dos Reis", "escola": "ouro", "icone": "espadas", "frase": "Três espadas mortas rodam contigo e caem sobre quem se chega.", "vem": ["fogueira", "dentes"], "gemas": 2, "descanso": 15.0, "dano": 25.0, "mira": "segue", "raio": 2.4, "fases": [0.3, 0.4, 9.0, 0.7], "atos": [{"faz": "lutadores", "de": 0.7, "ate": 9.6, "quantos": 3, "alcance": 6.5, "cada": 1.15, "x": 1.0, "em": "roda", "abala": 14.0}]},
	{"id": "sopro_da_serpe", "nome": "Sopro da Serpe", "escola": "sombra", "icone": "sopro", "frase": "Um jorro de fogo violeta que derrete guardas. Podes virar-te.", "vem": ["senhor", "mae"], "gemas": 2, "descanso": 11.0, "dano": 17.0, "mira": "segue", "raio": 0.0, "fases": [0.12, 0.12, 1.5, 0.6], "segura": 1.6, "atos": [{"faz": "cone", "de": 0.2, "ate": 1.65, "longe": 9.0, "arco": 46.0, "cada": 0.16, "x": 1.0, "abala": 14.0, "efeito": ["queima", 2.0, 5.0]}]},
	{"id": "salto_da_fornalha", "nome": "Salto da Fornalha", "escola": "fogo", "icone": "malho", "frase": "Saltas e cais como um malho: o chão racha, arde e atira tudo ao ar.", "vem": ["fogueira", "abadia"], "gemas": 1, "descanso": 8.0, "dano": 84.0, "mira": "alvo", "raio": 5.2, "fases": [0.1, 0.65, 0.6, 2.2], "atos": [{"faz": "salto", "t": 0.05, "dur": 0.72, "alto": 3.2}, {"faz": "fere", "t": 0.78, "raio": 5.2, "x": 1.0, "empurra": 9.0, "abala": 50.0, "efeito": ["queima", 3.0, 6.0]}]},
	{"id": "toque_de_avancar", "nome": "Toque de Avançar", "escola": "sangue", "icone": "trompa", "frase": "A legião caída carrega em linha e leva tudo à frente.", "vem": ["senhor", "alcaide"], "gemas": 2, "descanso": 13.0, "dano": 105.0, "mira": "eu", "raio": 0.0, "fases": [0.3, 0.4, 2.0, 0.8], "atos": [{"faz": "vaga", "t": 0.6, "v": 9.0, "dur": 2.0, "meia": 3.9, "x": 1.0, "empurra": 12.0, "abala": 60.0, "arrasta": true}]},
	{"id": "outro_de_mim", "nome": "Outro de Mim", "escola": "lua", "icone": "espelho", "frase": "O teu reflexo fica no lugar e chama as bestas. Quando se parte, rebenta.", "vem": ["nivel", 6], "gemas": 1, "descanso": 13.0, "dano": 70.0, "mira": "eu", "raio": 4.4, "fases": [0.1, 0.2, 5.4, 0.8], "atos": [{"faz": "isco", "de": 0.1, "ate": 5.6}, {"faz": "recua", "t": 0.05, "longe": 3.2}, {"faz": "fere", "t": 5.65, "raio": 4.4, "x": 1.0, "empurra": 8.0, "abala": 40.0}]},
	{"id": "minuto_parado", "nome": "O Minuto Parado", "escola": "ouro", "icone": "tempo", "frase": "Durante cinco segundos o mundo quase para. Tu não.", "vem": ["nivel", 12], "gemas": 2, "descanso": 22.0, "dano": 0.0, "mira": "eu", "raio": 8.0, "fases": [0.3, 0.3, 5.0, 0.7], "atos": [{"faz": "tempo", "de": 0.45, "ate": 5.45, "lento": 0.14, "raio": 60.0}]},

	# ---------- Cantos ----------
	{"id": "coro_dos_afogados", "nome": "O Coro dos Afogados", "escola": "agua", "icone": "maos", "frase": "O chão enche-se de água negra e as mãos prendem e puxam para baixo.", "vem": ["fogueira", "ermida"], "gemas": 2, "descanso": 14.0, "dano": 20.0, "mira": "alvo", "raio": 5.0, "fases": [0.3, 0.5, 4.6, 1.0], "atos": [{"faz": "zona", "de": 0.7, "ate": 5.2, "raio": 5.0, "cada": 0.6, "x": 0.8, "efeito": ["prende", 0.9, 1.0]}, {"faz": "fere", "t": 5.4, "raio": 4.6, "x": 2.2, "empurra": 4.0}]},
	{"id": "chuva_de_lancas", "nome": "Chuva de Lanças", "escola": "ferro", "icone": "lancas", "frase": "Caem do céu, ficam cravadas e rebentam umas atrás das outras.", "vem": ["nivel", 11], "gemas": 2, "descanso": 13.0, "dano": 24.0, "mira": "alvo", "raio": 5.0, "fases": [0.3, 0.6, 2.9, 0.9], "atos": [{"faz": "chuva", "de": 0.85, "ate": 2.05, "quantos": 12, "raio": 5.0, "cada_raio": 1.5, "x": 1.0, "abala": 12.0}, {"faz": "chuva", "de": 2.7, "ate": 3.7, "quantos": 12, "raio": 5.0, "cada_raio": 1.9, "x": 0.9, "empurra": 4.0, "repete": true}]},
	{"id": "tres_badaladas", "nome": "Três Badaladas", "escola": "ouro", "icone": "sino", "frase": "Um sino de luz desce sobre ti e toca três vezes, cada vez mais forte.", "vem": ["folha", 5], "gemas": 2, "descanso": 14.0, "dano": 40.0, "mira": "segue", "raio": 4.2, "fases": [0.3, 0.5, 2.4, 0.9], "atos": [{"faz": "fere", "t": 0.75, "raio": 4.6, "x": 0.8, "empurra": 3.0, "efeito": ["atordoa", 0.6, 1.0]}, {"faz": "fere", "t": 1.75, "raio": 6.4, "x": 1.1, "empurra": 4.0, "efeito": ["atordoa", 0.8, 1.0]}, {"faz": "fere", "t": 2.85, "raio": 8.6, "x": 1.9, "empurra": 9.0, "efeito": ["atordoa", 1.4, 1.0]}]},
	{"id": "veu_da_aurora", "nome": "O Véu da Aurora", "escola": "lua", "icone": "aurora", "frase": "Um véu do norte anda contigo: cura, corta o dano e abranda quem entra.", "vem": ["folha", 7], "gemas": 2, "descanso": 20.0, "dano": 6.0, "mira": "segue", "raio": 4.4, "fases": [0.3, 0.4, 8.6, 1.2], "atos": [{"faz": "guarda", "t": 0.5, "dur": 8.6, "corta": 0.35, "raio": 0.0, "tiros": ""}, {"faz": "zona", "de": 0.6, "ate": 9.0, "raio": 4.4, "cada": 0.6, "x": 0.7, "efeito": ["abranda", 0.9, 0.5], "cura": 4.5}]},

	# ---------- Artes ----------
	{"id": "olhar_do_firmamento", "nome": "Olhar do Firmamento", "escola": "sangue", "icone": "olho", "frase": "O céu abre um olho e marca as bestas: durante dez segundos sofrem mais.", "vem": ["folha", 3], "gemas": 1, "descanso": 14.0, "dano": 8.0, "mira": "segue", "raio": 5.0, "fases": [0.3, 0.5, 1.6, 0.9], "atos": [{"faz": "fere", "t": 0.75, "raio": 22.0, "x": 1.0, "empurra": 0.0, "efeito": ["marca", 10.0, 1.35]}]},
	{"id": "gravidade_invertida", "nome": "Gravidade Invertida", "escola": "vazio", "icone": "prumo", "frase": "Um círculo sem peso: as bestas ficam suspensas e depois caem.", "vem": ["fogueira", "moinho"], "gemas": 2, "descanso": 14.0, "dano": 62.0, "mira": "alvo", "raio": 5.0, "fases": [0.3, 0.5, 4.2, 0.9], "atos": [{"faz": "zona", "de": 0.7, "ate": 4.6, "raio": 5.0, "cada": 0.4, "x": 0.04, "efeito": ["ergue", 0.6, 1.0]}, {"faz": "fere", "t": 5.0, "raio": 5.2, "x": 1.4, "empurra": 2.0, "abala": 60.0}]},
	{"id": "sentenca", "nome": "Sentença da Lâmina Cravada", "escola": "ferro", "icone": "espada", "frase": "Uma lâmina de gigante crava-se no chão e solta um pulso quando se parte.", "vem": ["nivel", 14], "gemas": 2, "descanso": 15.0, "dano": 88.0, "mira": "alvo", "raio": 5.4, "fases": [0.2, 0.5, 5.6, 0.9], "atos": [{"faz": "fere", "t": 0.75, "raio": 5.4, "x": 1.0, "empurra": 9.0, "abala": 60.0}, {"faz": "muro", "de": 0.75, "ate": 6.2, "pecas": [[0.0, 0.0, 1.5, 0.7, 3.4]]}, {"faz": "fere", "t": 6.25, "raio": 5.0, "x": 0.8, "empurra": 7.0}]},
	{"id": "furia_do_leviata", "nome": "Fúria do Leviatã", "escola": "osso", "icone": "costelas", "frase": "Uma onda de osso corre pelo chão e derruba quem apanha.", "vem": ["fogueira", "aldeia"], "gemas": 2, "descanso": 11.0, "dano": 92.0, "mira": "eu", "raio": 0.0, "fases": [0.25, 0.25, 1.1, 2.6], "atos": [{"faz": "vaga", "t": 0.45, "v": 19.0, "dur": 0.9, "meia": 2.0, "x": 1.0, "empurra": 6.0, "abala": 90.0, "efeito": ["ergue", 0.5, 1.0]}]},
	{"id": "calice_da_fonte", "nome": "Cálice da Fonte", "escola": "agua", "icone": "calice", "frase": "Uma poça que devolve vida e fôlego e prende os pés às bestas.", "vem": ["folha", 1], "gemas": 1, "descanso": 20.0, "dano": 0.0, "mira": "eu", "raio": 4.2, "fases": [0.2, 0.5, 7.4, 1.0], "atos": [{"faz": "zona", "de": 0.6, "ate": 8.0, "raio": 4.2, "cada": 0.5, "x": 0.0, "efeito": ["abranda", 0.8, 0.25], "cura": 6.0, "folego": 22.0}]},
	{"id": "aegis_da_cachoeira", "nome": "Aegis da Cachoeira", "escola": "agua", "icone": "cortina", "frase": "Uma cortina de água à tua frente engole os tiros e empurra.", "vem": ["fogueira", "cruz"], "gemas": 1, "descanso": 12.0, "dano": 9.0, "mira": "frente", "longe": 2.6, "raio": 3.4, "fases": [0.15, 0.3, 7.0, 0.7], "atos": [{"faz": "guarda", "t": 0.3, "dur": 7.2, "corta": 0.0, "raio": 3.4, "tiros": "engole", "fica": true}, {"faz": "zona", "de": 0.4, "ate": 7.4, "raio": 3.2, "cada": 0.6, "x": 0.5, "empurra": 6.0, "efeito": ["abranda", 0.8, 0.45]}]},
	{"id": "muralha_de_inverno", "nome": "Muralha de Inverno", "escola": "gelo", "icone": "muro", "frase": "Três parapeitos de pedra gelada seguram bestas e tiros.", "vem": ["senhor", "abade"], "gemas": 1, "descanso": 14.0, "dano": 36.0, "mira": "frente", "longe": 4.2, "raio": 5.6, "fases": [0.2, 0.35, 6.4, 0.9], "atos": [{"faz": "fere", "t": 0.5, "raio": 5.4, "x": 1.0, "empurra": 8.0, "efeito": ["abranda", 2.5, 0.5]}, {"faz": "muro", "de": 0.5, "ate": 7.0, "pecas": [[0.0, -1.7, 3.0, 0.8, 2.2], [-3.3, -0.5, 2.8, 0.8, 2.0, 0.65], [3.3, -0.5, 2.8, 0.8, 2.0, -0.65]]}, {"faz": "zona", "de": 1.0, "ate": 7.0, "raio": 5.6, "cada": 0.6, "x": 0.0, "efeito": ["abranda", 0.9, 0.5]}]},
	{"id": "salto_do_arquipelago", "nome": "Salto do Arquipélago", "escola": "vento", "icone": "vento", "frase": "Um impulso no ar que atira para longe quem ficou em baixo.", "vem": ["nivel", 7], "gemas": 1, "descanso": 5.0, "dano": 30.0, "mira": "eu", "raio": 3.6, "fases": [0.05, 0.05, 0.9, 0.6], "atos": [{"faz": "impulso", "t": 0.02, "v": 11.5, "frente": 6.0}, {"faz": "fere", "t": 0.06, "raio": 3.8, "x": 1.0, "empurra": 12.0, "abala": 30.0}]},

	# ---------- Artes maiores ----------
	{"id": "engrenagens", "nome": "Engrenagens do Afogado", "escola": "ouro", "icone": "engrenagem", "frase": "Rodas de ouro quase param o tempo. No fim, tudo se paga de uma vez.", "vem": ["senhor", "cantora"], "gemas": 3, "descanso": 28.0, "dano": 60.0, "mira": "eu", "raio": 9.0, "fases": [0.4, 0.5, 5.6, 1.4], "atos": [{"faz": "tempo", "de": 0.6, "ate": 6.4, "lento": 0.10, "raio": 9.5, "guarda": 0.6}, {"faz": "fere", "t": 6.5, "raio": 9.5, "x": 1.5, "empurra": 9.0, "abala": 80.0, "paga": true}]},
	{"id": "asas_da_mare", "nome": "Asas da Maré", "escola": "agua", "icone": "asas", "frase": "Duas asas de água guardam-te, curam-te e fecham-se numa vaga.", "vem": ["nivel", 16], "gemas": 3, "descanso": 26.0, "dano": 130.0, "mira": "segue", "raio": 2.8, "fases": [0.3, 0.4, 7.4, 1.6], "atos": [{"faz": "guarda", "t": 0.5, "dur": 7.4, "corta": 0.7, "raio": 1.8, "tiros": "engole", "cura": 5.0}, {"faz": "vaga", "t": 8.0, "v": 15.0, "dur": 0.95, "meia": 4.6, "x": 1.0, "empurra": 14.0, "abala": 80.0}]},
	{"id": "serpes_do_breu", "nome": "Serpes do Breu", "escola": "sombra", "icone": "serpe", "frase": "Sete serpes de sombra mordem quem se chega e enrolam-se num remoinho.", "vem": ["folha", 10], "gemas": 3, "descanso": 26.0, "dano": 26.0, "mira": "alvo", "raio": 6.6, "fases": [0.4, 0.5, 6.4, 1.4], "atos": [{"faz": "lutadores", "de": 0.9, "ate": 5.8, "quantos": 7, "alcance": 3.6, "cada": 1.3, "x": 1.0, "em": "chao", "raio": 4.8, "abala": 14.0}, {"faz": "zona", "de": 5.8, "ate": 7.2, "raio": 7.0, "cada": 0.4, "x": 0.4, "puxa": 7.0}, {"faz": "fere", "t": 7.3, "raio": 7.0, "x": 4.0, "empurra": 10.0, "abala": 80.0}]},
	{"id": "olho_do_fundo", "nome": "O Olho do Fundo", "escola": "vazio", "icone": "fenda", "frase": "O céu rasga-se e um só fio de luz escolhe onde tudo vai arder.", "vem": ["nivel", 18], "gemas": 3, "descanso": 34.0, "dano": 250.0, "mira": "alvo", "raio": 7.4, "fases": [0.6, 2.8, 0.8, 2.2], "atos": [{"faz": "zona", "de": 2.2, "ate": 3.3, "raio": 7.4, "cada": 0.25, "x": 0.03, "puxa": 3.0, "efeito": ["abranda", 0.6, 0.35]}, {"faz": "fere", "t": 3.4, "raio": 8.4, "x": 1.0, "empurra": 14.0, "abala": 200.0, "efeito": ["queima", 5.0, 12.0]}]},
]

## Cor de cada escola: funda (contorno), meia (corpo), clara (miolo). Saturação contida; só o miolo é claro.
const CORES := {
	"fogo": [Color(0.20, 0.03, 0.01), Color(0.95, 0.30, 0.05), Color(1.0, 0.82, 0.48)],
	"gelo": [Color(0.03, 0.10, 0.20), Color(0.34, 0.62, 0.86), Color(0.86, 0.96, 1.0)],
	"agua": [Color(0.01, 0.07, 0.10), Color(0.08, 0.42, 0.50), Color(0.70, 0.94, 0.92)],
	"lua": [Color(0.06, 0.08, 0.20), Color(0.48, 0.56, 0.92), Color(0.94, 0.95, 1.0)],
	"vento": [Color(0.07, 0.11, 0.12), Color(0.46, 0.62, 0.60), Color(0.90, 0.97, 0.94)],
	"terra": [Color(0.03, 0.08, 0.04), Color(0.30, 0.62, 0.26), Color(0.86, 0.95, 0.55)],
	"ouro": [Color(0.16, 0.08, 0.01), Color(0.88, 0.58, 0.18), Color(1.0, 0.92, 0.66)],
	"sombra": [Color(0.04, 0.01, 0.08), Color(0.42, 0.14, 0.68), Color(0.88, 0.70, 1.0)],
	"sangue": [Color(0.12, 0.01, 0.01), Color(0.78, 0.13, 0.08), Color(1.0, 0.72, 0.52)],
	"ferro": [Color(0.05, 0.06, 0.09), Color(0.52, 0.58, 0.74), Color(0.95, 0.97, 1.0)],
	"osso": [Color(0.10, 0.06, 0.02), Color(0.80, 0.56, 0.26), Color(1.0, 0.92, 0.74)],
	"vazio": [Color(0.02, 0.01, 0.05), Color(0.30, 0.28, 0.80), Color(0.86, 0.84, 1.0)],
	"luz": [Color(0.18, 0.10, 0.01), Color(1.0, 0.66, 0.22), Color(1.0, 0.95, 0.76)],
	"raio": [Color(0.02, 0.05, 0.16), Color(0.36, 0.54, 1.0), Color(0.94, 0.97, 1.0)],
}
const FAZERES: Array[String] = ["fere", "zona", "vaga", "leque", "cone", "tiros", "guarda", "investida", "recua", "salto", "impulso", "isco", "tempo", "lutadores", "chuva", "muro"]
const EFEITOS: Array[String] = ["queima", "veneno", "gela", "prende", "atordoa", "abranda", "marca", "ergue"]


static func de(i: int) -> Dictionary:
	return LISTA[clampi(i, 0, LISTA.size() - 1)]


static func indice(id: String) -> int:
	for i in LISTA.size():
		if LISTA[i].id == id:
			return i
	return -1


static func cores(i: int) -> Array:
	return CORES[de(i).escola]


static func duracao(i: int) -> float:
	var s := 0.0
	for f: float in de(i).fases:
		s += f
	return s


## Quando acaba o aviso e começa a bater.
static func aviso(i: int) -> float:
	return float(de(i).fases[0]) + float(de(i).fases[1])


## Em que fase vai (0 a 3) quem foi lançado há `t` segundos; 4 = acabou.
static func fase(i: int, t: float) -> int:
	var s := 0.0
	for k in 4:
		s += float(de(i).fases[k])
		if t < s:
			return k
	return 4


static func gemas(i: int) -> String:
	var n := int(de(i).gemas)
	return "%d gema%s" % [n, "" if n == 1 else "s"]


## Quem se aprende por esta via: aprende_de("nivel", 4), aprende_de("fogueira", "nau").
static func aprende_de(via: String, qual: Variant) -> Array[int]:
	var l: Array[int] = []
	for i in LISTA.size():
		var v: Variant = LISTA[i].vem
		if v is String:
			if v == via:
				l.append(i)
		elif v[0] == via and (int(v[1]) <= int(qual) if via in ["nivel", "folha"] else v[1] == qual):
			l.append(i)
	return l


## O ponto `k` de `n` numa área redonda, em espiral de girassol. A regra e a imagem usam o mesmo.
static func espalha(k: int, n: int, raio: float) -> Vector3:
	var r := raio * 0.92 * sqrt((k + 0.4) / n)
	var g := k * 2.39996
	return Vector3(cos(g) * r, 0.0, sin(g) * r)


## Frase curta do sítio onde se aprende.
static func onde(i: int) -> String:
	var v: Variant = de(i).vem
	if v is String:
		return "Numa arca, longe daqui" if v == "arca" else "Já nasce contigo"
	match v[0]:
		"nivel":
			return "Nível %d" % int(v[1])
		"folha":
			return "Com %d folha%s do Livro Afogado" % [int(v[1]), "" if int(v[1]) == 1 else "s"]
		"fogueira":
			for l in LugaresCalcada.LISTA:
				if l.id == v[1]:
					return "Na fogueira: " + String(l.nome)
		"senhor":
			return "De quem guarda: " + String({"mae": "a Mãe", "alcaide": "o Alcaide", "abade": "o Abade", "cantora": "Ausenda"}.get(v[1], v[1]))
	return ""


## Para os testes: devolve o que estiver mal escrito na lista.
## `icones` são as casas de IconesTinta (vem de fora: os autoloads não podem depender de imagens por importar).
static func confere(icones: Dictionary) -> Array[String]:
	var e: Array[String] = []
	if LISTA.size() != TOTAL:
		e.append("são %d, deviam ser %d" % [LISTA.size(), TOTAL])
	var ids := {}
	for i in LISTA.size():
		var p := LISTA[i]
		var n: String = p.get("id", "?")
		if ids.has(n):
			e.append(n + ": repetido")
		ids[n] = true
		for c: String in ["nome", "frase", "escola", "icone", "vem", "gemas", "descanso", "dano", "mira", "raio", "fases"]:
			if not p.has(c):
				e.append("%s: falta %s" % [n, c])
		if not CORES.has(p.get("escola", "")):
			e.append(n + ": escola sem cor")
		if (p.get("fases", []) as Array).size() != 4 or (p.fases as Array).any(func(f: float) -> bool: return f <= 0.0):
			e.append(n + ": faltam fases")
		if not icones.has(p.get("icone", "")):
			e.append("%s: sem desenho '%s'" % [n, p.icone])
		if p.has("efeito") and p.efeito[0] not in EFEITOS:
			e.append(n + ": efeito desconhecido")
		if onde(i) == "":
			e.append(n + ": não se sabe onde se aprende")
		if i >= 12:
			if (p.get("atos", []) as Array).is_empty():
				e.append(n + ": não faz nada")
			for a: Dictionary in p.get("atos", []):
				if a.faz not in FAZERES:
					e.append("%s: não sei fazer '%s'" % [n, a.faz])
				if a.has("efeito") and a.efeito[0] not in EFEITOS:
					e.append(n + ": efeito desconhecido")
				if float(a.get("ate", a.get("t", 0.0))) > duracao(i) + 0.01:
					e.append("%s: '%s' acaba depois da imagem" % [n, a.faz])
				if a.faz == "fere" and float(a.t) < float(p.fases[0]) * 0.9 and p.mira != "eu":
					e.append(n + ": bate antes de avisar")
	return e
