class_name PowersRegistry
extends RefCounted
## Os 61 poderes: nomes, custos, tempos e o que cada um faz à luta. Só dados; quem os cumpre é MagiaCalcada,
## quem os desenha é VfxRig3D ou, em nove dos doze primeiros, a cena própria (ver REFEITOS).
##
##   fases   segundos de cada tempo: antecipação, aviso (a forma no chão), impacto, dissipação
##   mira    onde nasce: alvo, frente (à frente do herói, a `longe` metros), eu (no herói), segue (anda com o herói)
##   raio    o do aviso no chão, em metros
##   dano    base; cada ato bate `x` vezes isto. Os atos contam-se desde o lançamento (t, de, ate em segundos)
##   vem     como se aprende: inicio, [nivel, n], [fogueira, lugar], [senhor, quem], [folha, n], arca
##
##   sons    a mais dos da escola: [nome, instante, decibéis, tom]
##
## Os índices ficam escritos nas partidas guardadas: acrescentar no fim, ou trocar um poder por outro no mesmo lugar.

const TOTAL := 61
## Dos doze primeiros, os que já não usam a cena antiga: desenha-os o VfxRig3D, como todos os outros.
const REFEITOS: Array[int] = [7, 9, 10]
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
	{"id": "naufragio", "nome": "Proa do Naufrágio", "escola": "agua", "icone": "nau", "frase": "Um navio afogado rompe o chão de proa ao alto e tomba sobre quem lá estiver.", "vem": "arca", "gemas": 2, "descanso": 12.0, "dano": 74.0, "mira": "alvo", "raio": 4.6, "fases": [0.3, 0.55, 2.9, 1.1], "sons": [["mar", 0.25, -6.0, 1.15], ["portao", 0.75, -3.0, 0.8], ["portao", 2.4, -4.0, 0.65]], "atos": [{"faz": "fere", "t": 0.85, "raio": 4.6, "x": 0.8, "empurra": 3.0, "efeito": ["ergue", 0.9, 1.0]}, {"faz": "fere", "t": 2.95, "raio": 5.6, "x": 1.2, "empurra": 9.0, "abala": 90.0, "efeito": ["atordoa", 1.2, 1.0]}]},
	{"id": "queda_de_estrelas", "nome": "Queda de Estrelas", "escola": "fogo", "icone": "estrela", "frase": "Pedras a arder caem sobre o alvo. A última é a maior.", "vem": "arca", "gemas": 3, "descanso": 16.0, "dano": 42.0, "mira": "alvo", "raio": 5.0, "fases": [0.4, 0.8, 2.6, 1.6], "efeito": ["queima", 3.0, 6.0]},
	{"id": "corvo_mor", "nome": "Corvo-Mor", "escola": "sombra", "icone": "corvo", "frase": "O pai de todos os corvos desce por cima de ti e rasga o caminho com as garras.", "vem": ["nivel", 10], "gemas": 1, "descanso": 9.0, "dano": 84.0, "mira": "eu", "raio": 0.0, "fases": [0.25, 0.4, 0.95, 0.9], "sons": [["alma", 0.1, -2.0, 0.6]], "atos": [{"faz": "vaga", "t": 0.62, "v": 21.0, "dur": 0.8, "meia": 2.7, "x": 1.0, "empurra": 5.0, "abala": 45.0, "efeito": ["ergue", 0.7, 1.0]}]},
	{"id": "manopla", "nome": "Manopla do Gigante", "escola": "ferro", "icone": "manopla", "frase": "A mão de ferro de um gigante sai do chão e varre tudo de um lado ao outro.", "vem": "arca", "gemas": 2, "descanso": 11.0, "dano": 88.0, "mira": "frente", "longe": 5.0, "raio": 0.0, "fases": [0.25, 0.5, 0.75, 1.0], "sons": [["portao", 0.1, -4.0, 1.2]], "atos": [{"faz": "vaga", "t": 0.78, "v": 27.0, "dur": 0.48, "meia": 3.2, "de_lado": 6.4, "x": 1.0, "empurra": 15.0, "abala": 80.0}]},
	{"id": "tufao", "nome": "Tufão de Cinzas", "escola": "vento", "icone": "tufao", "frase": "Um remoinho de cinza corre e tritura.", "vem": "arca", "gemas": 3, "descanso": 16.0, "dano": 14.0, "mira": "alvo", "raio": 4.5, "fases": [0.4, 0.8, 4.0, 1.2], "puxa": 2.5},

	# ---------- Escola ----------
	{"id": "centelha", "nome": "Andorinhas de Brasa", "escola": "fogo", "icone": "andorinha", "frase": "Três andorinhas de lume perseguem o alvo e pegam-lhe fogo.", "vem": "inicio", "gemas": 1, "descanso": 4.0, "dano": 26.0, "mira": "eu", "raio": 0.0, "fases": [0.08, 0.1, 0.6, 0.5], "atos": [{"faz": "tiros", "t": 0.1, "quantos": 3, "abre": 0.55, "x": 1.0, "efeito": ["queima", 3.0, 6.0]}]},
	{"id": "estilha", "nome": "Estilha", "escola": "gelo", "icone": "estilha", "frase": "Um leque de sete lascas de gelo que atravessam tudo.", "vem": ["nivel", 2], "gemas": 1, "descanso": 6.0, "dano": 58.0, "mira": "eu", "raio": 0.0, "fases": [0.1, 0.12, 0.65, 0.8], "atos": [{"faz": "leque", "t": 0.2, "v": 21.0, "longe": 13.0, "arco": 52.0, "x": 1.0, "efeito": ["abranda", 2.5, 0.5], "empurra": 2.0}]},
	{"id": "vaga", "nome": "Vaga", "escola": "agua", "icone": "vaga", "frase": "Uma onda varre o caminho e parte guardas.", "vem": ["fogueira", "nau"], "gemas": 1, "descanso": 7.0, "dano": 62.0, "mira": "eu", "raio": 0.0, "fases": [0.15, 0.15, 1.2, 0.6], "atos": [{"faz": "vaga", "t": 0.25, "v": 13.0, "dur": 1.15, "meia": 3.2, "x": 1.0, "empurra": 13.0, "abala": 60.0}]},
	{"id": "veu", "nome": "Véu", "escola": "lua", "icone": "veu", "frase": "Sete segundos: corta o dano e devolve o que te atiram.", "vem": "inicio", "gemas": 1, "descanso": 16.0, "dano": 0.0, "mira": "segue", "raio": 1.9, "fases": [0.15, 0.25, 7.0, 0.8], "atos": [{"faz": "guarda", "t": 0.2, "dur": 7.0, "corta": 0.6, "raio": 1.7, "tiros": "devolve"}]},
	{"id": "roda_de_brasa", "nome": "Roda de Brasa", "escola": "fogo", "icone": "roda", "frase": "Um anel de fogo à tua volta, que fica a arder.", "vem": ["nivel", 4], "gemas": 1, "descanso": 10.0, "dano": 54.0, "mira": "eu", "raio": 4.8, "fases": [0.15, 0.2, 5.6, 0.9], "atos": [{"faz": "fere", "t": 0.3, "raio": 4.8, "x": 1.0, "empurra": 9.0, "efeito": ["queima", 3.0, 6.0]}, {"faz": "zona", "de": 0.8, "ate": 6.0, "raio": 4.6, "cada": 0.8, "x": 0.12, "efeito": ["queima", 1.5, 6.0]}]},
	{"id": "chao_de_vidro", "nome": "Chão de Vidro", "escola": "gelo", "icone": "vidro", "frase": "O chão gela à tua frente e prende quem lá estiver.", "vem": ["fogueira", "torre"], "gemas": 1, "descanso": 10.0, "dano": 40.0, "mira": "frente", "longe": 4.8, "raio": 5.0, "fases": [0.2, 0.25, 5.6, 0.9], "atos": [{"faz": "fere", "t": 0.4, "raio": 5.0, "x": 1.0, "empurra": 1.0, "efeito": ["gela", 2.0, 1.0]}, {"faz": "zona", "de": 2.0, "ate": 6.4, "raio": 4.8, "cada": 0.5, "x": 0.0, "efeito": ["abranda", 0.8, 0.45]}]},
	{"id": "sorvedouro", "nome": "Sorvedouro", "escola": "agua", "icone": "sorvedouro", "frase": "Um remoinho puxa as bestas para o meio e esmaga-as.", "vem": ["nivel", 9], "gemas": 2, "descanso": 13.0, "dano": 22.0, "mira": "alvo", "raio": 5.4, "fases": [0.2, 0.45, 4.2, 1.0], "atos": [{"faz": "zona", "de": 0.5, "ate": 4.7, "raio": 5.4, "cada": 0.5, "x": 0.6, "puxa": 5.0}, {"faz": "fere", "t": 4.8, "raio": 4.4, "x": 3.2, "empurra": 8.0}]},

	# ---------- Dons ----------
	{"id": "passo_de_nevoa", "nome": "Passo de Névoa", "escola": "vento", "icone": "nevoa", "frase": "Desfazes-te em névoa sete metros. Quem atravessares perde o aprumo.", "vem": "inicio", "gemas": 1, "descanso": 4.0, "dano": 24.0, "mira": "eu", "raio": 0.0, "fases": [0.05, 0.05, 0.32, 0.7], "atos": [{"faz": "investida", "t": 0.02, "dur": 0.30, "longe": 7.0, "x": 1.0, "abala": 80.0, "some": true}]},
	{"id": "lanternas", "nome": "Cortejo de Lanternas", "escola": "luz", "icone": "lanterna", "frase": "Sete lanternas dos afogados andam contigo: curam-te e atiram-se a quem se chega.", "vem": ["fogueira", "breu"], "gemas": 2, "descanso": 16.0, "dano": 17.0, "mira": "segue", "raio": 2.2, "fases": [0.2, 0.5, 8.4, 0.9], "sons": [["acende", 0.1, -4.0, 0.9]], "atos": [{"faz": "guarda", "t": 0.5, "dur": 8.5, "corta": 0.15, "raio": 0.0, "tiros": "", "cura": 4.5}, {"faz": "lutadores", "de": 0.7, "ate": 9.0, "quantos": 7, "alcance": 7.5, "cada": 2.5, "x": 1.0, "em": "roda", "abala": 8.0, "efeito": ["queima", 2.0, 5.0]}]},
	{"id": "juramento_dos_reis", "nome": "Juramento dos Reis", "escola": "ouro", "icone": "espadas", "frase": "Três espadas mortas rodam contigo e caem sobre quem se chega.", "vem": ["fogueira", "dentes"], "gemas": 2, "descanso": 15.0, "dano": 25.0, "mira": "segue", "raio": 2.4, "fases": [0.3, 0.4, 9.0, 0.7], "atos": [{"faz": "lutadores", "de": 0.7, "ate": 9.6, "quantos": 3, "alcance": 6.5, "cada": 1.15, "x": 1.0, "em": "roda", "abala": 14.0}]},
	{"id": "sopro_da_serpe", "nome": "Sopro da Serpe", "escola": "sombra", "icone": "sopro", "frase": "Um jorro de fogo violeta que derrete guardas. Podes virar-te.", "vem": ["senhor", "mae"], "gemas": 2, "descanso": 11.0, "dano": 17.0, "mira": "segue", "raio": 0.0, "fases": [0.12, 0.12, 1.5, 0.6], "segura": 1.6, "atos": [{"faz": "cone", "de": 0.2, "ate": 1.65, "longe": 9.0, "arco": 46.0, "cada": 0.16, "x": 1.0, "abala": 14.0, "efeito": ["queima", 2.0, 5.0]}]},
	{"id": "salto_da_fornalha", "nome": "Salto da Fornalha", "escola": "fogo", "icone": "malho", "frase": "Saltas e cais como um malho: o chão racha, arde e atira tudo ao ar.", "vem": ["fogueira", "abadia"], "gemas": 1, "descanso": 8.0, "dano": 84.0, "mira": "alvo", "raio": 5.2, "fases": [0.1, 0.65, 0.6, 2.2], "atos": [{"faz": "salto", "t": 0.05, "dur": 0.72, "alto": 3.2}, {"faz": "fere", "t": 0.78, "raio": 5.2, "x": 1.0, "empurra": 9.0, "abala": 50.0, "efeito": ["queima", 3.0, 6.0]}]},
	{"id": "cavalaria", "nome": "Cavalaria Afogada", "escola": "lua", "icone": "cavalo", "frase": "Cinco cavaleiros do fundo do lago carregam por ti e levam tudo à frente.", "vem": ["senhor", "alcaide"], "gemas": 2, "descanso": 13.0, "dano": 112.0, "mira": "eu", "raio": 0.0, "fases": [0.3, 0.3, 1.4, 0.8], "sons": [["trompa", 0.0, -5.0, 1.0], ["relincho", 0.35, -5.0, 0.85], ["casco_terra", 0.40, -2.0, 0.9], ["casco_terra", 0.58, 0.0, 0.8], ["casco_terra", 0.76, 0.0, 0.95], ["casco_terra", 0.94, -1.0, 0.85], ["casco_terra", 1.12, -3.0, 0.9], ["casco_terra", 1.30, -6.0, 0.8]], "atos": [{"faz": "vaga", "t": 0.5, "v": 15.0, "dur": 1.35, "meia": 4.8, "x": 1.0, "empurra": 12.0, "abala": 70.0, "arrasta": true}]},
	{"id": "outro_de_mim", "nome": "Outro de Mim", "escola": "lua", "icone": "espelho", "frase": "O teu reflexo fica no lugar e chama as bestas. Quando se parte, rebenta.", "vem": ["nivel", 6], "gemas": 1, "descanso": 13.0, "dano": 70.0, "mira": "eu", "raio": 4.4, "fases": [0.1, 0.2, 5.4, 0.8], "atos": [{"faz": "isco", "de": 0.1, "ate": 5.6}, {"faz": "recua", "t": 0.05, "longe": 3.2}, {"faz": "fere", "t": 5.65, "raio": 4.4, "x": 1.0, "empurra": 8.0, "abala": 40.0}]},
	{"id": "pendulo", "nome": "O Pêndulo", "escola": "ouro", "icone": "pendulo", "frase": "O tempo quase para, e a lâmina do relógio passa quatro vezes.", "vem": ["nivel", 12], "gemas": 2, "descanso": 20.0, "dano": 42.0, "mira": "frente", "longe": 5.6, "raio": 4.4, "fases": [0.3, 0.5, 4.2, 0.8], "sons": [["badalada", 0.95, -6.0, 0.8], ["badalada", 1.95, -5.0, 0.8], ["badalada", 2.95, -4.0, 0.8], ["badalada", 3.95, -3.0, 0.7]], "atos": [{"faz": "tempo", "de": 0.45, "ate": 5.0, "lento": 0.2, "raio": 40.0}, {"faz": "fere", "t": 1.0, "raio": 3.6, "x": 0.9, "empurra": 1.0, "abala": 20.0}, {"faz": "fere", "t": 2.0, "raio": 3.6, "x": 0.9, "empurra": 1.0, "abala": 20.0}, {"faz": "fere", "t": 3.0, "raio": 3.6, "x": 0.9, "empurra": 1.0, "abala": 20.0}, {"faz": "fere", "t": 4.0, "raio": 3.8, "x": 1.6, "empurra": 9.0, "abala": 60.0}]},

	# ---------- Cantos ----------
	{"id": "farol", "nome": "Farol dos Afogados", "escola": "luz", "icone": "torre", "frase": "Um farol ergue-se da terra e a luz, a rodar, queima quem ela apanhar.", "vem": ["fogueira", "ermida"], "gemas": 2, "descanso": 14.0, "dano": 34.0, "mira": "alvo", "raio": 3.6, "fases": [0.3, 0.5, 5.0, 1.0], "sons": [["portao", 0.3, -4.0, 0.7], ["sino", 0.9, -5.0, 0.8]], "atos": [{"faz": "fere", "t": 0.8, "raio": 3.8, "x": 1.3, "empurra": 7.0, "abala": 50.0}, {"faz": "feixe", "de": 1.2, "ate": 5.7, "v": 2.6, "longe": 14.0, "largura": 1.0, "x": 1.0, "empurra": 1.0, "abala": 12.0, "efeito": ["queima", 2.5, 7.0]}]},
	{"id": "cadafalso", "nome": "Cadafalso", "escola": "ferro", "icone": "cadafalso", "frase": "Prende o alvo e deixa cair a lâmina. Quem já estiver fraco não se levanta.", "vem": ["nivel", 11], "gemas": 2, "descanso": 14.0, "dano": 165.0, "mira": "alvo", "raio": 2.6, "fases": [0.2, 0.35, 1.5, 0.9], "sons": [["portao", 0.15, -5.0, 1.1], ["executa", 1.32, 0.0, 0.9]], "atos": [{"faz": "fere", "t": 0.45, "raio": 2.6, "x": 0.05, "empurra": 0.0, "efeito": ["prende", 1.3, 1.0]}, {"faz": "fere", "t": 1.35, "raio": 2.6, "x": 1.0, "empurra": 4.0, "abala": 90.0, "executa": 0.25}]},
	{"id": "tres_badaladas", "nome": "Três Badaladas", "escola": "ouro", "icone": "sino", "frase": "Um sino de luz desce sobre ti e toca três vezes, cada vez mais forte.", "vem": ["folha", 5], "gemas": 2, "descanso": 14.0, "dano": 40.0, "mira": "segue", "raio": 4.2, "fases": [0.3, 0.5, 2.4, 0.9], "atos": [{"faz": "fere", "t": 0.75, "raio": 4.6, "x": 0.8, "empurra": 3.0, "efeito": ["atordoa", 0.6, 1.0]}, {"faz": "fere", "t": 1.75, "raio": 6.4, "x": 1.1, "empurra": 4.0, "efeito": ["atordoa", 0.8, 1.0]}, {"faz": "fere", "t": 2.85, "raio": 8.6, "x": 1.9, "empurra": 9.0, "efeito": ["atordoa", 1.4, 1.0]}]},
	{"id": "veu_da_aurora", "nome": "O Véu da Aurora", "escola": "lua", "icone": "aurora", "frase": "Um véu do norte anda contigo: cura, corta o dano e abranda quem entra.", "vem": ["folha", 7], "gemas": 2, "descanso": 20.0, "dano": 6.0, "mira": "segue", "raio": 4.4, "fases": [0.3, 0.4, 8.6, 1.2], "atos": [{"faz": "guarda", "t": 0.5, "dur": 8.6, "corta": 0.35, "raio": 0.0, "tiros": ""}, {"faz": "zona", "de": 0.6, "ate": 9.0, "raio": 4.4, "cada": 0.6, "x": 0.7, "efeito": ["abranda", 0.9, 0.5], "cura": 4.5}]},

	# ---------- Artes ----------
	{"id": "matilha", "nome": "Matilha de Brasa", "escola": "fogo", "icone": "dentes", "frase": "Cinco lobos de brasa abrem em leque. Quem eles mordem sofre mais durante dez segundos.", "vem": ["folha", 3], "gemas": 1, "descanso": 12.0, "dano": 46.0, "mira": "eu", "raio": 0.0, "fases": [0.15, 0.2, 1.2, 0.7], "sons": [["alma", 0.05, -3.0, 1.2]], "atos": [{"faz": "leque", "t": 0.3, "v": 15.0, "longe": 17.0, "arco": 86.0, "x": 1.0, "empurra": 3.0, "abala": 25.0, "efeito": ["marca", 10.0, 1.35]}, {"faz": "leque", "t": 0.42, "v": 15.0, "longe": 17.0, "arco": 86.0, "x": 0.5, "empurra": 1.0, "efeito": ["queima", 4.0, 7.0]}]},
	{"id": "gravidade_invertida", "nome": "Gravidade Invertida", "escola": "vazio", "icone": "prumo", "frase": "Um círculo sem peso: as bestas ficam suspensas e depois caem.", "vem": ["fogueira", "moinho"], "gemas": 2, "descanso": 14.0, "dano": 62.0, "mira": "alvo", "raio": 5.0, "fases": [0.3, 0.5, 4.2, 0.9], "atos": [{"faz": "zona", "de": 0.7, "ate": 4.6, "raio": 5.0, "cada": 0.4, "x": 0.04, "efeito": ["ergue", 0.6, 1.0]}, {"faz": "fere", "t": 5.0, "raio": 5.2, "x": 1.4, "empurra": 2.0, "abala": 60.0}]},
	{"id": "sentenca", "nome": "Sentença da Lâmina Cravada", "escola": "ferro", "icone": "espada", "frase": "Uma lâmina de gigante crava-se no chão e solta um pulso quando se parte.", "vem": ["nivel", 14], "gemas": 2, "descanso": 15.0, "dano": 88.0, "mira": "alvo", "raio": 5.4, "fases": [0.2, 0.5, 5.6, 0.9], "atos": [{"faz": "fere", "t": 0.75, "raio": 5.4, "x": 1.0, "empurra": 9.0, "abala": 60.0}, {"faz": "muro", "de": 0.75, "ate": 6.2, "pecas": [[0.0, 0.0, 1.5, 0.7, 3.4]]}, {"faz": "fere", "t": 6.25, "raio": 5.0, "x": 0.8, "empurra": 7.0}]},
	{"id": "leviata", "nome": "Salto do Leviatã", "escola": "agua", "icone": "serpe", "frase": "A besta do fundo salta de dentro da terra, por cima de todos, e volta a mergulhar.", "vem": ["fogueira", "aldeia"], "gemas": 2, "descanso": 12.0, "dano": 96.0, "mira": "eu", "raio": 0.0, "fases": [0.25, 0.3, 1.3, 1.3], "sons": [["mar", 0.1, -3.0, 0.9], ["mar", 1.5, -4.0, 1.1]], "atos": [{"faz": "vaga", "t": 0.5, "v": 16.0, "dur": 1.0, "meia": 2.8, "x": 0.7, "empurra": 5.0, "abala": 70.0, "efeito": ["ergue", 0.6, 1.0]}, {"faz": "fere", "t": 1.6, "a": 16.5, "raio": 5.0, "x": 0.9, "empurra": 10.0, "abala": 90.0}]},
	{"id": "calice_da_fonte", "nome": "Cálice da Fonte", "escola": "agua", "icone": "calice", "frase": "Uma poça que devolve vida e fôlego e prende os pés às bestas.", "vem": ["folha", 1], "gemas": 1, "descanso": 20.0, "dano": 0.0, "mira": "eu", "raio": 4.2, "fases": [0.2, 0.5, 7.4, 1.0], "atos": [{"faz": "zona", "de": 0.6, "ate": 8.0, "raio": 4.2, "cada": 0.5, "x": 0.0, "efeito": ["abranda", 0.8, 0.25], "cura": 6.0, "folego": 22.0}]},
	{"id": "portao_da_se", "nome": "Portão da Sé", "escola": "luz", "icone": "portao", "frase": "O portão da catedral cai à tua frente e engole os tiros. Quando sobe, sai a luz toda.", "vem": ["fogueira", "cruz"], "gemas": 1, "descanso": 13.0, "dano": 58.0, "mira": "frente", "longe": 3.6, "raio": 3.4, "fases": [0.15, 0.3, 6.6, 1.2], "sons": [["portao", 0.1, -1.0, 0.9], ["portao", 6.2, -2.0, 1.15]], "atos": [{"faz": "fere", "t": 0.45, "raio": 2.8, "x": 0.5, "empurra": 10.0, "abala": 40.0}, {"faz": "guarda", "t": 0.3, "dur": 6.1, "corta": 0.0, "raio": 3.4, "tiros": "engole", "fica": true}, {"faz": "muro", "de": 0.4, "ate": 6.4, "pecas": [[0.0, 0.0, 4.7, 0.7, 4.2]]}, {"faz": "vaga", "t": 6.5, "v": 18.0, "dur": 0.8, "meia": 3.4, "x": 1.0, "empurra": 12.0, "abala": 60.0}]},
	{"id": "muralha_de_inverno", "nome": "Muralha de Inverno", "escola": "gelo", "icone": "muro", "frase": "Três parapeitos de pedra gelada seguram bestas e tiros.", "vem": ["senhor", "abade"], "gemas": 1, "descanso": 14.0, "dano": 36.0, "mira": "frente", "longe": 4.2, "raio": 5.6, "fases": [0.2, 0.35, 6.4, 0.9], "atos": [{"faz": "fere", "t": 0.5, "raio": 5.4, "x": 1.0, "empurra": 8.0, "efeito": ["abranda", 2.5, 0.5]}, {"faz": "muro", "de": 0.5, "ate": 7.0, "pecas": [[0.0, -1.7, 3.0, 0.8, 2.2], [-3.3, -0.5, 2.8, 0.8, 2.0, 0.65], [3.3, -0.5, 2.8, 0.8, 2.0, -0.65]]}, {"faz": "zona", "de": 1.0, "ate": 7.0, "raio": 5.6, "cada": 0.6, "x": 0.0, "efeito": ["abranda", 0.9, 0.5]}]},
	{"id": "salto_do_arquipelago", "nome": "Salto do Arquipélago", "escola": "vento", "icone": "vento", "frase": "Um impulso no ar que atira para longe quem ficou em baixo.", "vem": ["nivel", 7], "gemas": 1, "descanso": 5.0, "dano": 30.0, "mira": "eu", "raio": 3.6, "fases": [0.05, 0.05, 0.9, 0.6], "atos": [{"faz": "impulso", "t": 0.02, "v": 11.5, "frente": 6.0}, {"faz": "fere", "t": 0.06, "raio": 3.8, "x": 1.0, "empurra": 12.0, "abala": 30.0}]},

	# ---------- Artes maiores ----------
	{"id": "engrenagens", "nome": "Engrenagens do Afogado", "escola": "ouro", "icone": "engrenagem", "frase": "Rodas de ouro quase param o tempo. No fim, tudo se paga de uma vez.", "vem": ["senhor", "cantora"], "gemas": 3, "descanso": 28.0, "dano": 60.0, "mira": "eu", "raio": 9.0, "fases": [0.4, 0.5, 5.6, 1.4], "atos": [{"faz": "tempo", "de": 0.6, "ate": 6.4, "lento": 0.10, "raio": 9.5, "guarda": 0.6}, {"faz": "fere", "t": 6.5, "raio": 9.5, "x": 1.5, "empurra": 9.0, "abala": 80.0, "paga": true}]},
	{"id": "asas_da_mare", "nome": "Asas da Maré", "escola": "agua", "icone": "asas", "frase": "Duas asas de água guardam-te, curam-te e fecham-se numa vaga.", "vem": ["nivel", 16], "gemas": 3, "descanso": 26.0, "dano": 130.0, "mira": "segue", "raio": 2.8, "fases": [0.3, 0.4, 7.4, 1.6], "atos": [{"faz": "guarda", "t": 0.5, "dur": 7.4, "corta": 0.7, "raio": 1.8, "tiros": "engole", "cura": 5.0}, {"faz": "vaga", "t": 8.0, "v": 15.0, "dur": 0.95, "meia": 4.6, "x": 1.0, "empurra": 14.0, "abala": 80.0}]},
	{"id": "serpes_do_breu", "nome": "Serpes do Breu", "escola": "sombra", "icone": "serpe", "frase": "Sete serpes de sombra mordem quem se chega e enrolam-se num remoinho.", "vem": ["folha", 10], "gemas": 3, "descanso": 26.0, "dano": 26.0, "mira": "alvo", "raio": 6.6, "fases": [0.4, 0.5, 6.4, 1.4], "atos": [{"faz": "lutadores", "de": 0.9, "ate": 5.8, "quantos": 7, "alcance": 3.6, "cada": 1.3, "x": 1.0, "em": "chao", "raio": 4.8, "abala": 14.0}, {"faz": "zona", "de": 5.8, "ate": 7.2, "raio": 7.0, "cada": 0.4, "x": 0.4, "puxa": 7.0}, {"faz": "fere", "t": 7.3, "raio": 7.0, "x": 4.0, "empurra": 10.0, "abala": 80.0}]},
	{"id": "olho_do_fundo", "nome": "O Olho do Fundo", "escola": "vazio", "icone": "fenda", "frase": "O céu rasga-se e um só fio de luz escolhe onde tudo vai arder.", "vem": ["nivel", 18], "gemas": 3, "descanso": 34.0, "dano": 250.0, "mira": "alvo", "raio": 7.4, "fases": [0.6, 2.8, 0.8, 2.2], "atos": [{"faz": "zona", "de": 2.2, "ate": 3.3, "raio": 7.4, "cada": 0.25, "x": 0.03, "puxa": 3.0, "efeito": ["abranda", 0.6, 0.35]}, {"faz": "fere", "t": 3.4, "raio": 8.4, "x": 1.0, "empurra": 14.0, "abala": 200.0, "efeito": ["queima", 5.0, 12.0]}]},

	# ---------- Etapa 3: feitiços que mexem no corpo dos outros ----------
	{"id": "mao_que_ergue", "nome": "Bolha do Fundo", "escola": "agua", "icone": "bolha", "frase": "Uma bolha do fundo do lago fecha-se sobre as bestas pequenas e ergue-as, à mercê da arma.", "vem": "inicio", "gemas": 1, "descanso": 6.0, "dano": 14.0, "mira": "alvo", "raio": 2.6, "fases": [0.08, 0.16, 2.5, 0.6], "atos": [{"faz": "fere", "t": 0.22, "raio": 2.6, "x": 1.0, "empurra": 0.0, "efeito": ["ergue", 2.6, 1.0]}]},
	{"id": "arpao_de_mare", "nome": "Âncora de Arrasto", "escola": "agua", "icone": "ancora", "frase": "Uma âncora de navio cai atrás da besta e arrasta-a até à ponta da tua arma.", "vem": ["nivel", 4], "gemas": 1, "descanso": 5.0, "dano": 34.0, "mira": "alvo", "raio": 1.7, "fases": [0.08, 0.14, 0.55, 0.5], "atos": [{"faz": "fere", "t": 0.2, "raio": 1.7, "x": 1.0, "empurra": 0.0, "traz": 13.0, "abala": 30.0, "efeito": ["prende", 0.9, 1.0]}]},
	{"id": "coice_de_ar", "nome": "Aríete de Vento", "escola": "vento", "icone": "ariete", "frase": "Um carneiro de vento marra em tudo o que está à frente. Contra uma parede, dói mais.", "vem": "inicio", "gemas": 1, "descanso": 5.0, "dano": 32.0, "mira": "eu", "raio": 0.0, "fases": [0.06, 0.1, 0.4, 0.5], "atos": [{"faz": "leque", "t": 0.14, "v": 26.0, "longe": 7.5, "arco": 74.0, "x": 1.0, "empurra": 15.0, "abala": 30.0}]},

	# ---------- Habilidades de assinatura (sem magia) ----------
	{"id": "ceifa_do_portao", "tipo": "tecnica", "nome": "Ceifa do Portão", "escola": "ferro", "icone": "alabarda", "frase": "A alabarda dá a volta toda e atira para longe quem apertava.", "vem": ["oficio", "brites", 1], "gemas": 1, "descanso": 5.0, "dano": 62.0, "mira": "segue", "raio": 5.0, "fases": [0.04, 0.1, 0.4, 0.5], "atos": [{"faz": "fere", "t": 0.12, "raio": 5.0, "x": 1.0, "empurra": 11.0, "abala": 45.0}]},
	{"id": "muro_de_hastes", "tipo": "tecnica", "nome": "Muro de Hastes", "escola": "ferro", "icone": "lancas", "frase": "Hastes cravadas que seguram a carga e picam.", "vem": ["oficio", "brites", 3], "gemas": 1, "descanso": 12.0, "dano": 40.0, "mira": "frente", "longe": 2.6, "raio": 3.6, "fases": [0.06, 0.14, 5.4, 0.6], "atos": [{"faz": "fere", "t": 0.2, "raio": 3.4, "x": 1.0, "empurra": 5.0, "abala": 40.0, "efeito": ["prende", 1.6, 1.0]}, {"faz": "muro", "de": 0.2, "ate": 5.5, "pecas": [[0.0, 0.0, 5.2, 0.5, 2.0]]}, {"faz": "zona", "de": 0.8, "ate": 5.5, "raio": 2.9, "cada": 0.7, "x": 0.22, "efeito": ["abranda", 0.9, 0.5]}]},
	{"id": "arranque_da_porta_norte", "tipo": "tecnica", "nome": "Arranque da Porta Norte", "escola": "ouro", "icone": "portagem", "frase": "Carrega nove metros e leva a fila toda à frente.", "vem": ["oficio", "brites", 6], "gemas": 1, "descanso": 8.0, "dano": 74.0, "mira": "eu", "raio": 0.0, "fases": [0.04, 0.06, 0.45, 0.6], "atos": [{"faz": "investida", "t": 0.04, "dur": 0.40, "longe": 9.0, "x": 1.0, "empurra": 14.0, "abala": 80.0}]},
	{"id": "ultimo_turno", "tipo": "tecnica", "nome": "Último Turno", "escola": "sangue", "icone": "tempo", "frase": "Nove segundos sem ceder. No fim, solta tudo.", "vem": ["oficio", "brites", 10], "gemas": 2, "descanso": 24.0, "dano": 96.0, "mira": "segue", "raio": 5.4, "fases": [0.2, 0.3, 8.6, 1.0], "atos": [{"faz": "guarda", "t": 0.4, "dur": 8.6, "corta": 0.45, "raio": 0.0, "tiros": "", "cura": 3.0}, {"faz": "alento", "de": 0.4, "ate": 9.0, "folego": 60.0}, {"faz": "fere", "t": 9.05, "raio": 5.4, "x": 1.0, "empurra": 12.0, "abala": 80.0}]},
	{"id": "bigorna", "tipo": "tecnica", "nome": "Bigorna", "escola": "terra", "icone": "bigorna", "frase": "Salta e cai com o malho: a terra parte-se e ninguém fica de pé.", "vem": ["oficio", "fernao", 1], "gemas": 1, "descanso": 7.0, "dano": 78.0, "mira": "alvo", "raio": 4.6, "fases": [0.08, 0.56, 0.6, 1.4], "atos": [{"faz": "salto", "t": 0.03, "dur": 0.62, "alto": 2.6}, {"faz": "fere", "t": 0.66, "raio": 4.6, "x": 1.0, "empurra": 7.0, "abala": 90.0, "efeito": ["atordoa", 1.2, 1.0]}]},
	{"id": "brasa_no_ferro", "tipo": "tecnica", "nome": "Brasa no Ferro", "escola": "fogo", "icone": "brasa", "frase": "O ferro sai da forja: doze segundos em que cada pancada pega fogo.", "vem": ["oficio", "fernao", 3], "gemas": 1, "descanso": 18.0, "dano": 30.0, "mira": "segue", "raio": 3.0, "fases": [0.12, 0.2, 11.8, 0.6], "atos": [{"faz": "fere", "t": 0.3, "raio": 3.0, "x": 1.0, "empurra": 5.0, "efeito": ["queima", 3.0, 6.0]}, {"faz": "encanta", "de": 0.3, "ate": 12.0, "x": 1.25, "efeito": ["queima", 4.0, 8.0]}]},
	{"id": "arremesso_do_malho", "tipo": "tecnica", "nome": "Arremesso do Malho", "escola": "ferro", "icone": "malho", "frase": "O malho voa a direito e derruba a fila. Volta sempre à mão.", "vem": ["oficio", "fernao", 6], "gemas": 1, "descanso": 7.0, "dano": 82.0, "mira": "eu", "raio": 0.0, "fases": [0.03, 0.05, 1.1, 0.4], "atos": [{"faz": "malho", "de": 0.02, "ate": 1.15}, {"faz": "vaga", "t": 0.03, "v": 24.0, "dur": 0.56, "meia": 0.9, "x": 1.0, "empurra": 13.0, "abala": 80.0}]},
	{"id": "couraca_quente", "tipo": "tecnica", "nome": "Couraça Quente", "escola": "fogo", "icone": "couraca", "frase": "A couraça sai em brasa: levas metade e quem encosta arde.", "vem": ["oficio", "fernao", 10], "gemas": 2, "descanso": 22.0, "dano": 12.0, "mira": "segue", "raio": 2.8, "fases": [0.2, 0.25, 8.0, 0.8], "atos": [{"faz": "guarda", "t": 0.4, "dur": 8.0, "corta": 0.5, "raio": 0.0, "tiros": ""}, {"faz": "zona", "de": 0.5, "ate": 8.4, "raio": 2.8, "cada": 0.6, "x": 1.0, "empurra": 2.0, "efeito": ["queima", 2.0, 7.0]}]},

	# ---------- Consumíveis de quem não conjura ----------
	{"id": "punhado_de_sal", "tipo": "item", "nome": "Punhado de Sal", "escola": "osso", "icone": "sal", "frase": "Sal nos olhos: cega e empurra quem está à frente.", "vem": ["item"], "gemas": 0, "descanso": 1.2, "dano": 26.0, "mira": "eu", "raio": 0.0, "fases": [0.04, 0.06, 0.4, 0.5], "atos": [{"faz": "leque", "t": 0.08, "v": 20.0, "longe": 5.5, "arco": 80.0, "x": 1.0, "empurra": 9.0, "abala": 30.0, "efeito": ["atordoa", 1.6, 1.0]}]},
	{"id": "rede_de_chumbos", "tipo": "item", "nome": "Rede de Chumbos", "escola": "terra", "icone": "rede", "frase": "Cai em cima deles e prende-os ao chão.", "vem": ["item"], "gemas": 0, "descanso": 1.2, "dano": 12.0, "mira": "alvo", "raio": 3.0, "fases": [0.1, 0.35, 3.4, 0.6], "atos": [{"faz": "fere", "t": 0.45, "raio": 3.0, "x": 1.0, "empurra": 0.0, "efeito": ["prende", 3.4, 1.0]}]},
	{"id": "vaso_de_azeite", "tipo": "item", "nome": "Vaso de Azeite", "escola": "fogo", "icone": "vaso", "frase": "Parte-se, espalha-se e arde um bom bocado.", "vem": ["item"], "gemas": 0, "descanso": 1.2, "dano": 46.0, "mira": "alvo", "raio": 3.2, "fases": [0.1, 0.35, 4.6, 0.8], "atos": [{"faz": "fere", "t": 0.45, "raio": 3.2, "x": 1.0, "empurra": 3.0, "efeito": ["queima", 4.0, 7.0]}, {"faz": "zona", "de": 0.8, "ate": 5.0, "raio": 3.0, "cada": 0.6, "x": 0.14, "efeito": ["queima", 1.6, 6.0]}]},

	# ---------- Habilidades de assinatura de quem conjura: entram nas mesmas quatro casas ----------
	{"id": "salto_da_garca", "tipo": "tecnica", "nome": "Salto da Garça", "escola": "agua", "icone": "lanca", "frase": "Salta sobre o alvo, cai-lhe em cima com a lança e deixa assinalado quem lá estava.", "vem": ["oficio", "mecia", 2], "gemas": 1, "descanso": 7.0, "dano": 58.0, "mira": "alvo", "raio": 3.4, "fases": [0.08, 0.5, 0.5, 0.9], "atos": [{"faz": "salto", "t": 0.03, "dur": 0.56, "alto": 2.9}, {"faz": "fere", "t": 0.6, "raio": 3.4, "x": 1.0, "empurra": 3.0, "abala": 55.0, "assinala": true, "efeito": ["abranda", 2.0, 0.5]}]},
	{"id": "rio_de_lancas", "tipo": "tecnica", "nome": "Rio de Lanças", "escola": "agua", "icone": "vaga", "frase": "Três marés de lanças, uma atrás da outra, levam a fila inteira.", "vem": ["oficio", "mecia", 7], "gemas": 2, "descanso": 13.0, "dano": 44.0, "mira": "eu", "raio": 0.0, "fases": [0.05, 0.08, 1.3, 0.7], "atos": [{"faz": "vaga", "t": 0.06, "v": 20.0, "dur": 0.62, "meia": 1.5, "x": 1.0, "empurra": 4.0, "abala": 30.0}, {"faz": "vaga", "t": 0.36, "v": 20.0, "dur": 0.62, "meia": 1.8, "x": 1.0, "empurra": 4.0, "abala": 30.0}, {"faz": "vaga", "t": 0.66, "v": 20.0, "dur": 0.62, "meia": 2.1, "x": 1.2, "empurra": 10.0, "abala": 60.0}]},
	{"id": "procissao", "tipo": "tecnica", "nome": "Procissão", "escola": "luz", "icone": "gente", "frase": "Os irmãos que já cá não estão descem em fila, de vela na mão, e queimam o que encontram.", "vem": ["oficio", "gaspar", 2], "gemas": 1, "descanso": 10.0, "dano": 52.0, "mira": "eu", "raio": 0.0, "fases": [0.12, 0.18, 2.4, 0.7], "atos": [{"faz": "vaga", "t": 0.3, "v": 5.6, "dur": 2.3, "meia": 1.9, "x": 1.0, "empurra": 3.0, "abala": 35.0, "efeito": ["queima", 4.0, 8.0]}]},
	{"id": "ultima_vela", "tipo": "tecnica", "nome": "Última Vela", "escola": "luz", "icone": "luz", "frase": "Colunas de lume caem uma a uma, e o chão onde caíram cura-te enquanto arde.", "vem": ["oficio", "gaspar", 7], "gemas": 2, "descanso": 18.0, "dano": 46.0, "mira": "alvo", "raio": 4.6, "fases": [0.3, 0.45, 3.6, 0.9], "atos": [{"faz": "chuva", "de": 0.75, "ate": 1.95, "quantos": 7, "raio": 4.2, "cada_raio": 1.8, "x": 1.0, "abala": 25.0, "efeito": ["queima", 3.0, 7.0]}, {"faz": "zona", "de": 1.2, "ate": 4.3, "raio": 4.4, "cada": 0.7, "x": 0.12, "cura": 5.0}]},
]

## Cor de cada escola: funda (contorno), meia (corpo), clara (miolo). Saturação contida; só o miolo é claro.
const CORES := {
	"fogo": [Color(0.30, 0.03, 0.06), Color(1.0, 0.32, 0.05), Color(1.0, 0.86, 0.38)],
	"gelo": [Color(0.07, 0.18, 0.48), Color(0.28, 0.68, 1.0), Color(0.86, 0.98, 1.0)],
	"agua": [Color(0.02, 0.18, 0.40), Color(0.08, 0.60, 0.72), Color(0.78, 1.0, 0.94)],
	"lua": [Color(0.15, 0.13, 0.48), Color(0.52, 0.58, 1.0), Color(0.95, 0.96, 1.0)],
	"vento": [Color(0.08, 0.28, 0.32), Color(0.42, 0.84, 0.72), Color(0.92, 1.0, 0.92)],
	"terra": [Color(0.06, 0.22, 0.14), Color(0.34, 0.76, 0.24), Color(0.92, 1.0, 0.48)],
	"ouro": [Color(0.40, 0.15, 0.04), Color(1.0, 0.66, 0.15), Color(1.0, 0.95, 0.62)],
	"sombra": [Color(0.15, 0.03, 0.32), Color(0.60, 0.18, 0.95), Color(0.94, 0.72, 1.0)],
	"sangue": [Color(0.28, 0.01, 0.07), Color(0.92, 0.12, 0.12), Color(1.0, 0.66, 0.48)],
	"ferro": [Color(0.13, 0.15, 0.30), Color(0.54, 0.63, 0.86), Color(0.95, 0.98, 1.0)],
	"osso": [Color(0.30, 0.15, 0.08), Color(0.88, 0.66, 0.36), Color(1.0, 0.95, 0.76)],
	"vazio": [Color(0.09, 0.04, 0.34), Color(0.36, 0.30, 1.0), Color(0.80, 0.88, 1.0)],
	"luz": [Color(0.48, 0.19, 0.03), Color(1.0, 0.72, 0.20), Color(1.0, 0.97, 0.74)],
	"raio": [Color(0.06, 0.11, 0.48), Color(0.30, 0.58, 1.0), Color(0.92, 0.98, 1.0)],
}
## O que parte a guarda mágica de cada cor. "guarda" protege e ajuda, não parte nada.
const CATEGORIAS := {
	"selo_de_brasa": "dano", "muralha_de_gelo": "controle", "singularidade": "controle", "tempestade": "dano", "ceifa_da_lua": "dano", "mare_dos_afogados": "forca",
	"lanca_solar": "dano", "naufragio": "forca", "queda_de_estrelas": "dano", "corvo_mor": "dano", "manopla": "forca", "tufao": "forca",
	"centelha": "dano", "estilha": "dano", "vaga": "forca", "veu": "guarda", "roda_de_brasa": "dano", "chao_de_vidro": "controle", "sorvedouro": "controle",
	"passo_de_nevoa": "forca", "lanternas": "guarda", "juramento_dos_reis": "dano", "sopro_da_serpe": "dano", "salto_da_fornalha": "forca", "cavalaria": "forca",
	"outro_de_mim": "controle", "pendulo": "controle", "farol": "dano", "cadafalso": "dano", "tres_badaladas": "controle", "veu_da_aurora": "guarda",
	"matilha": "dano", "gravidade_invertida": "controle", "sentenca": "forca", "leviata": "forca", "calice_da_fonte": "guarda", "portao_da_se": "guarda",
	"muralha_de_inverno": "controle", "salto_do_arquipelago": "forca", "engrenagens": "controle", "asas_da_mare": "guarda", "serpes_do_breu": "dano", "olho_do_fundo": "dano",
	"mao_que_ergue": "controle", "arpao_de_mare": "controle", "coice_de_ar": "forca",
	"ceifa_do_portao": "forca", "muro_de_hastes": "controle", "arranque_da_porta_norte": "forca", "ultimo_turno": "guarda",
	"bigorna": "forca", "brasa_no_ferro": "dano", "arremesso_do_malho": "forca", "couraca_quente": "guarda",
	"punhado_de_sal": "forca", "rede_de_chumbos": "controle", "vaso_de_azeite": "dano",
	"salto_da_garca": "controle", "rio_de_lancas": "forca", "procissao": "dano", "ultima_vela": "dano",
}
## Parte do dano de feitiços, habilidades e consumíveis que um chefe sente: com quatro casas sempre a voltar, cairia depressa demais.
const NO_CHEFE := 0.55
## Quanto cresce a recarga conforme as gemas que o feitiço custava antes de viver só dela.
const RECARGA: Array[float] = [1.0, 1.5, 1.6, 1.0]
const FAZERES: Array[String] = ["fere", "zona", "vaga", "leque", "cone", "tiros", "guarda", "investida", "recua", "salto", "impulso", "isco", "tempo", "lutadores", "chuva", "muro", "alento", "encanta", "malho", "feixe"]
const EFEITOS: Array[String] = ["queima", "veneno", "gela", "prende", "atordoa", "abranda", "marca", "ergue"]


## Imagens que não são poder de ninguém (o barril que rebenta). Lançam-se por ESTOIRO e não entram em listas nem menus.
const ESTOIRO := 1000
const SOLTAS: Array[Dictionary] = [
	{"id": "estoiro_de_breu", "nome": "", "escola": "fogo", "mira": "alvo", "raio": 4.2, "fases": [0.01, 0.01, 0.9, 1.2]},
]


static func de(i: int) -> Dictionary:
	if i >= ESTOIRO:
		return SOLTAS[mini(i - ESTOIRO, SOLTAS.size() - 1)]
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


## Quem o pode usar: os feitiços são de quem conjura, as técnicas de um só ofício, os itens de quem não conjura.
static func serve(i: int, quem: String) -> bool:
	match tipo(i):
		"tecnica":
			return de(i).vem[1] == quem
		"item":
			return not CharacterClassData.de(quem).can_use_magic
	return CharacterClassData.de(quem).can_use_magic


## "feitico", "tecnica" ou "item".
static func tipo(i: int) -> String:
	return de(i).get("tipo", "feitico")


## O que faz ao corpo de quem leva: "controle", "forca", "dano" ou "guarda". É por aqui que se partem as guardas mágicas.
static func categoria(i: int) -> String:
	return CATEGORIAS[de(i).id]


## Gemas de fulgor que gasta. Os feitiços vivem da recarga; só as artes maiores e as técnicas gastam fulgor.
static func custo(i: int) -> int:
	return int(de(i).gemas) if tipo(i) == "tecnica" or int(de(i).gemas) >= 3 else 0


## Segundos de recarga. Quem não paga em fulgor espera mais.
static func recarga(i: int) -> float:
	return float(de(i).descanso) * (RECARGA[clampi(int(de(i).gemas), 0, 3)] if tipo(i) == "feitico" else 1.0)


## As técnicas deste ofício até este nível.
static func tecnicas(quem: String, nivel: int) -> Array[int]:
	var l: Array[int] = []
	for i in LISTA.size():
		if tipo(i) == "tecnica" and LISTA[i].vem[1] == quem and nivel >= int(LISTA[i].vem[2]):
			l.append(i)
	return l


## Por extenso, para os menus: "Força. Recarga 8 s".
static func resumo(i: int) -> String:
	var c: String = {"controle": "Controle", "forca": "Força", "dano": "Dano", "guarda": "Guarda"}[categoria(i)]
	var n := custo(i)
	return "%s. Recarga %d s%s" % [c, roundi(recarga(i)), "" if n == 0 else ", %d gema%s" % [n, "" if n == 1 else "s"]]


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
		elif v[0] == "oficio" or v[0] == "item":
			continue # vêm com a classe: ver Partida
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
		"oficio":
			return "Nível %d" % int(v[2])
		"item":
			return "Repõe-se na fogueira"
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
		if not CATEGORIAS.has(n):
			e.append(n + ": sem categoria")
		if tipo(i) == "tecnica" and (CharacterClassData.de(p.vem[1]).habilidade(n) == null or CharacterClassData.de(p.vem[1]).habilidade(n).nivel != int(p.vem[2])):
			e.append(n + ": a classe não a conhece por este nível")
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
		if i >= 12 or i in REFEITOS:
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
