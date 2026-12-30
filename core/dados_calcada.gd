class_name DadosCalcada
extends RefCounted
## Todos os números e textos do jogo. Para equilibrar, mude aqui; as regras não têm números soltos.

const DIAS := 7
const DIA_SEG := 420.0
const TARDE_SEG := 70.0
const GENTE_INICIO := 20
const GENTE_VITORIA := 22

const DIFICULDADES: Array[Dictionary] = [
	{"nome": "Peregrino", "frase": "Para seguir a história.", "vida": 0.75, "dano": 0.6, "xp": 1.0},
	{"nome": "Sentinela", "frase": "Como foi pensado.", "vida": 1.0, "dano": 1.0, "xp": 1.0},
	{"nome": "Mártir", "frase": "Batem mais e aguentam mais.", "vida": 1.35, "dano": 1.45, "xp": 1.25},
]

## Saque de quem cai: probabilidade de deixar alguma coisa, e ao fim de quantos sem nada é certo.
const SAQUE := {"acaso": 0.26, "piedade": 5}

# ---------- Heróis ----------
## Golpes: bate e fim em segundos do clipe; passo em metros; arco em graus.
const HEROIS := {
	"brites": {
		"nome": "Brites", "arma": "Alabarda", "frase": "Guardou a porta norte onze anos.", "manha": "O terceiro golpe varre em meia-lua e apanha todos à volta.",
		"vida": 110.0, "folego": 110.0, "passo": 1.0, "rasto": Color(0.72, 0.82, 1.0), "ponta": [0.55, 1.4], "chega": 5.5,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.43, "volta": "golpe_1_volta", "ritmo": 0.92, "passo": 1.0, "dano": 18.0, "raio": 2.9, "arco": 130.0},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.53, "volta": "golpe_2_volta", "ritmo": 0.92, "passo": 1.1, "dano": 20.0, "raio": 2.9, "arco": 150.0},
			{"a": "golpe_3", "bate": 0.64, "fim": 1.02, "passo": 1.3, "dano": 36.0, "raio": 3.6, "arco": 300.0, "forte": true, "lua": true}],
		"pesado": {"a": "golpe_forte", "bate": 0.48, "bate2": 1.15, "fim": 1.5, "ritmo": 1.1, "passo": 1.9, "dano": 27.0, "raio": 3.1, "arco": 190.0, "forte": true},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.95, "ritmo": 0.95, "passo": 4.2, "dano": 38.0, "raio": 2.9, "arco": 90.0, "forte": true}},
	"fernao": {
		"nome": "Fernão", "arma": "Martelo", "frase": "Forjou a grade que agora defende.", "manha": "Cada golpe aquece o martelo. Com cinco brasas, o Pesado rebenta o chão.",
		"vida": 140.0, "folego": 100.0, "passo": 0.92, "rasto": Color(1.0, 0.55, 0.22), "ponta": [0.5, 1.2], "chega": 5.0,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.43, "volta": "golpe_1_volta", "ritmo": 0.66, "passo": 1.0, "dano": 29.0, "raio": 2.5, "arco": 130.0, "firme": true},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.53, "volta": "golpe_2_volta", "ritmo": 0.68, "passo": 1.0, "dano": 31.0, "raio": 2.5, "arco": 140.0, "firme": true},
			{"a": "golpe_3", "bate": 0.64, "fim": 1.02, "ritmo": 0.9, "passo": 1.6, "dano": 52.0, "raio": 2.8, "arco": 120.0, "forte": true, "firme": true, "chao": 1.2}],
		"pesado": {"a": "golpe_3", "bate": 0.64, "fim": 1.05, "ritmo": 0.78, "passo": 1.8, "dano": 58.0, "raio": 3.0, "arco": 140.0, "forte": true, "firme": true, "chao": 1.6, "calor": true},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.95, "ritmo": 0.82, "passo": 4.0, "dano": 54.0, "raio": 2.7, "arco": 100.0, "forte": true, "firme": true, "chao": 1.2}},
	"mecia": {
		"nome": "Mécia", "arma": "Lança", "frase": "Cresceu no paul e conhece-lhe os passos.", "manha": "Dobro do dano pelas costas. O Pesado atira a lança.",
		"vida": 88.0, "folego": 130.0, "passo": 1.1, "rasto": Color(0.65, 1.0, 0.82), "ponta": [0.7, 1.34], "chega": 6.0, "rola": 11.0,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.40, "volta": "golpe_1_volta", "ritmo": 1.22, "passo": 1.2, "dano": 14.0, "raio": 3.1, "arco": 80.0},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.48, "volta": "golpe_2_volta", "ritmo": 1.25, "passo": 1.2, "dano": 15.0, "raio": 3.1, "arco": 90.0},
			{"a": "investida", "bate": 0.31, "fim": 0.70, "ritmo": 1.25, "passo": 2.6, "dano": 27.0, "raio": 3.2, "arco": 60.0, "forte": true}],
		"pesado": {"a": "arremesso", "bate": 0.42, "fim": 0.85, "ritmo": 1.15, "passo": 0.0, "dano": 44.0, "raio": 0.0, "arco": 0.0, "forte": true, "tiro": "lanca"},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.85, "ritmo": 1.1, "passo": 5.4, "dano": 40.0, "raio": 3.0, "arco": 80.0, "forte": true}},
	"gaspar": {
		"nome": "Frei Gaspar", "arma": "Cajado", "frase": "Leva o lume da Sé numa vara torta.", "manha": "Chamas que procuram o alvo. O Pesado abre um círculo que cura.",
		"vida": 92.0, "folego": 105.0, "passo": 0.97, "rasto": Color(1.0, 0.5, 0.18), "ponta": [0.3, 0.95], "chega": 18.0,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.43, "volta": "golpe_1_volta", "ritmo": 0.95, "passo": 0.0, "dano": 15.0, "raio": 0.0, "arco": 0.0, "tiro": "chama"},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.53, "volta": "golpe_2_volta", "ritmo": 0.95, "passo": 0.0, "dano": 16.0, "raio": 0.0, "arco": 0.0, "tiro": "chama"},
			{"a": "golpe_3", "bate": 0.64, "fim": 1.0, "ritmo": 1.05, "passo": 0.4, "dano": 34.0, "raio": 3.4, "arco": 360.0, "forte": true, "chao": 1.1}],
		"pesado": {"a": "magia_solta", "bate": 0.2, "fim": 0.6, "ritmo": 1.0, "passo": 0.0, "dano": 0.0, "raio": 0.0, "arco": 0.0, "circulo": true},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.95, "passo": 3.4, "dano": 26.0, "raio": 2.6, "arco": 100.0, "forte": true}},
}

const ATRIBUTOS: Array[Dictionary] = [
	{"id": "vigor", "icone": "sangue", "nome": "Vigor", "frase": "+9 de vida"},
	{"id": "folego", "icone": "vento", "nome": "Fôlego", "frase": "+7 de fôlego e +5 de aprumo"},
	{"id": "forca", "icone": "golpe", "nome": "Força", "frase": "+5% de dano da arma"},
	{"id": "fe", "icone": "luz", "nome": "Fé", "frase": "+8% de dano dos poderes"},
]

## Dano de cada batida, descanso (s) e gemas de fulgor, pela ordem do lançador de VFX.
const PODERES: Array[Dictionary] = [
	{"icone": "brasa", "dano": 80.0, "descanso": 4.0, "gemas": 1, "nivel": 1}, {"icone": "gelo", "dano": 78.0, "descanso": 5.0, "gemas": 1, "nivel": 3},
	{"icone": "vazio", "dano": 48.0, "descanso": 7.0, "gemas": 2}, {"icone": "raio", "dano": 34.0, "descanso": 6.0, "gemas": 2, "nivel": 8},
	{"icone": "noite", "dano": 66.0, "descanso": 4.0, "gemas": 1, "nivel": 5}, {"icone": "agua", "dano": 42.0, "descanso": 6.0, "gemas": 2},
	{"icone": "luz", "dano": 26.0, "descanso": 5.0, "gemas": 1, "nivel": 7}, {"icone": "raiz", "dano": 48.0, "descanso": 6.0, "gemas": 2},
	{"icone": "estrela", "dano": 42.0, "descanso": 9.0, "gemas": 3}, {"icone": "corvo", "dano": 9.0, "descanso": 5.0, "gemas": 1, "nivel": 10},
	{"icone": "corrente", "dano": 45.0, "descanso": 6.0, "gemas": 2}, {"icone": "tufao", "dano": 14.0, "descanso": 8.0, "gemas": 3},
]

const AMULETOS := {
	"dente": {"nome": "Dente do Círculo", "frase": "Aparar devolve 12 de vida."},
	"sal": {"nome": "Bolsa de Sal", "frase": "Menos 20% de dano dos afogados."},
	"brasa": {"nome": "Brasa Dormente", "frase": "O terceiro golpe queima à volta."},
	"corda": {"nome": "Corda de Enforcado", "frase": "Uma vez por dia, cair não é o fim."},
	"penas": {"nome": "Penas de Gralha", "frase": "A esquiva custa metade."},
	"lagrima": {"nome": "Lágrima de Vidro", "frase": "O fulgor enche 40% mais depressa."},
	"moeda": {"nome": "Moeda do Barqueiro", "frase": "Moedas a dobrar."},
	"lia": {"nome": "Fita da Lia", "frase": "Regenera vida mesmo em luta."},
}

const ESPECIES := {"afogado": 8, "rastejo": 4, "lanceiro": 3, "casco": 2, "vulto": 3, "sineiro": 1, "abade": 1, "alcaide": 1, "mae": 1, "cantora": 1}

# ---------- Noites ----------
## vagas: [segundos desde o início, espécie, quantos]
const NOITES: Array[Dictionary] = [
	{"nome": "Maré baixa", "frase": "Vêm devagar. Ainda se lembram do caminho.", "chuva": 0.0, "vagas": [[2, "afogado", 3], [26, "afogado", 3], [52, "rastejo", 2]]},
	{"nome": "Chuva", "frase": "A água cai dos dois lados.", "chuva": 1.0, "vagas": [[2, "afogado", 4], [24, "rastejo", 3], [48, "lanceiro", 1], [62, "afogado", 4]]},
	{"nome": "O Sineiro", "frase": "Ouve-se um sino onde não há torre.", "chuva": 0.0, "vagas": [[2, "afogado", 4], [20, "sineiro", 1], [40, "vulto", 2], [66, "afogado", 5]]},
	{"nome": "Maré alta", "frase": "Hoje sobem os pesados.", "chuva": 1.0, "vagas": [[2, "afogado", 5], [22, "casco", 1], [46, "lanceiro", 2], [70, "rastejo", 4]]},
	{"nome": "A companhia", "frase": "Marcham como quem recebeu ordens.", "chuva": 0.0, "vagas": [[2, "lanceiro", 3], [24, "afogado", 5], [46, "sineiro", 1], [58, "casco", 1], [80, "lanceiro", 2]]},
	{"nome": "Sem estrelas", "frase": "O paul inteiro está de pé.", "chuva": 1.0, "vagas": [[2, "rastejo", 4], [20, "vulto", 3], [40, "casco", 2], [64, "sineiro", 1], [70, "afogado", 7]]},
	{"nome": "A que canta", "frase": "Ausenda vem buscar a filha.", "chuva": 0.0, "lua": true, "vagas": [[2, "afogado", 6], [26, "casco", 1], [48, "vulto", 2], [66, "cantora", 1]]},
]

# ---------- Caravanas ----------
## falso: sobem do mar com cara de gente. O interrogatório dá a pista.
const CARAVANAS: Array[Dictionary] = [
	{"quem": ["taberneira", "moca"], "nome": "Duas mulheres do Vale", "fala": "Trazemos farinha e um forno às costas. Só pedimos parede.", "pista": "Têm as botas brancas de farinha seca.", "falso": false, "gente": 3, "ganha": {"turfa": 3}},
	{"quem": ["anciao"], "nome": "Um pescador sozinho", "fala": "O meu barco virou. A minha família vem já a seguir.", "pista": "Não chove há três dias, e ele pinga.", "falso": true, "gente": 1, "perde": 3},
	{"quem": ["ferreiro", "moca"], "nome": "Pai e filha", "fala": "Sei bater ferro. Ela sabe ler. Abram.", "pista": "A menina lê em voz alta o letreiro da porta, sem se enganar.", "falso": false, "gente": 2, "ganha": {"ferro": 4}},
	{"quem": ["guarda", "guarda"], "nome": "Dois soldados do Alcaide", "fala": "Vimos render a guarda. Temos ordem escrita.", "pista": "A ordem tem a data de amanhã, e a tinta escorre.", "falso": true, "gente": 2, "perde": 4},
	{"quem": ["moca", "anciao"], "nome": "Os de Santa Cinza", "fala": "Fugimos do abade. Ele já não tem rosto para nos chamar.", "pista": "Tremem com o frio. Os mortos não tremem.", "falso": false, "gente": 4, "ganha": {"moedas": 40}},
	{"quem": ["taberneira"], "nome": "Uma mãe com um embrulho", "fala": "O menino dorme. Não o acordem, por favor.", "pista": "O embrulho está vazio. Ela sabe, e chora como gente viva.", "falso": false, "gente": 1, "ganha": {"amuleto": "sal"}},
	{"quem": ["moca"], "nome": "Uma menina de fita azul", "fala": "Chamo-me Lia. A minha mãe canta tão alto.", "pista": "Não tem sombra. Mas também não tem maldade nenhuma.", "falso": false, "gente": 1, "ganha": {"amuleto": "lia"}},
]

# ---------- Melhorias da cidade ----------
const OBRAS: Array[Dictionary] = [
	{"id": "grade", "icone": "portao", "nome": "Grade dobrada", "frase": "O portão aguenta mais 120.", "max": 3},
	{"id": "estacas", "icone": "lancas", "nome": "Estacas na calçada", "frase": "Ferem e atrasam quem se aproxima do portão.", "max": 2},
	{"id": "soldado", "icone": "gente", "nome": "Mais um soldado", "frase": "Luta à porta contigo, todas as noites.", "max": 3},
	{"id": "azeite", "icone": "fogo", "nome": "Azeite nos fogos", "frase": "Os fogos queimam mais e resistem ao Sineiro.", "max": 2},
	{"id": "balista", "icone": "mira", "nome": "Balista na torre", "frase": "Dispara sozinha sobre a calçada.", "max": 2},
	{"id": "frasco", "icone": "frasco", "nome": "Boticária", "frase": "Mais um gole no frasco.", "max": 3},
	{"id": "turfeira", "icone": "turfa", "nome": "Turfeira", "frase": "Três turfas a cada manhã.", "max": 2},
	{"id": "ferraria", "icone": "ferro", "nome": "Forja maior", "frase": "A arma sobe de nível pela metade do preço.", "max": 1},
]

# ---------- Gente da cidade ----------
## rotina: [x, z, clipe, segundos, olha (graus)]
const GENTE: Array[Dictionary] = [
	{"id": "bento", "quem": "ferreiro", "nome": "Bento, o ferreiro", "servico": "forja", "rotina": [[17.5, 73.5, "lenha", 14.0, -90.0], [16.5, 77.5, "bracos_cruzados", 7.0, 70.0]],
		"falas": ["Traz-me ferro da serra e eu dou-te fio.", "Três golpes seguidos: o terceiro parte ossos.", "Quando um deles brilhar na cara, rola. Não apares por orgulho."]},
	{"id": "anselmo", "quem": "anciao", "nome": "Anselmo, o deão", "servico": "livro", "rotina": [[-13.5, 57.0, "ajoelhado", 30.0, 90.0]],
		"falas": ["A Sé perdeu os três badalos. Sem sino, eles não se lembram que morreram.", "Um está com o abade, outro com o alcaide. O terceiro, no breu.", "Ausenda não é má. É mãe. É pior."]},
	{"id": "dulce", "quem": "taberneira", "nome": "Dulce, a taberneira", "servico": "loja", "rotina": [[12.0, 48.5, "falar", 10.0, 60.0], [9.5, 57.0, "bracos_cruzados", 8.0, -40.0]],
		"falas": ["Ainda há sopa. Ninguém pergunta de quê.", "Vendo turfa. Um fogo aceso vale mais do que uma espada."]},
	{"id": "ines", "quem": "moca", "nome": "Inês", "servico": "recado", "rotina": [[5.8, 56.2, "colher", 9.0, -140.0], [3.0, 71.0, "parado", 4.0, 40.0], [-9.5, 76.0, "regar", 9.0, -60.0], [3.0, 71.0, "parado", 3.0, 150.0]],
		"falas": ["O poço devolve vozes à noite. Finjo que não ouço.", "Preciso de um favor. Pago com o que tenho."]},
	{"id": "rui", "quem": "guarda", "nome": "Rui, da ronda", "servico": "portao", "rotina": [[4.6, 114.5, "parado", 9.0, 180.0], [4.0, 98.0, "parado", 7.0, 0.0]],
		"falas": ["Alto. Ah, és tu. Passa.", "Acende os cinco fogos ao entardecer. No escuro, eles sobem em cima de nós.", "Com ferro, remendo a grade."]},
]

const RECADOS: Array[Dictionary] = [
	{"texto": "Caçar 5 afogados fora das muralhas", "tipo": "mata", "alvo": "afogado", "n": 5, "moedas": 30, "xp": 60},
	{"texto": "Trazer 4 pedaços de ferro", "tipo": "ferro", "alvo": "", "n": 4, "moedas": 35, "xp": 50},
	{"texto": "Acender uma fogueira de vigia nova", "tipo": "fogueira", "alvo": "", "n": 1, "moedas": 25, "xp": 60},
	{"texto": "Calar 3 rastejos", "tipo": "mata", "alvo": "rastejo", "n": 3, "moedas": 40, "xp": 70},
	{"texto": "Encontrar uma folha do Livro Afogado", "tipo": "folha", "alvo": "", "n": 1, "moedas": 30, "xp": 70},
	{"texto": "Desarmar 3 lanceiros", "tipo": "mata", "alvo": "lanceiro", "n": 3, "moedas": 50, "xp": 90},
	{"texto": "Abrir uma arca longe da cidade", "tipo": "arca", "alvo": "", "n": 1, "moedas": 30, "xp": 80},
]

# ---------- Mundo ----------
## Turfa e minério: [o quê, x, z]. Voltam a cada manhã.
const COLHEITAS: Array[Array] = [
	["turfa", 26, 138], ["turfa", -30, 142], ["turfa", -90, 250], ["turfa", -200, 291], ["turfa", 130, 304], ["turfa", 196, 296], ["turfa", 100, 20], ["turfa", -90, 40], ["turfa", 228, 10], ["turfa", -286, 84], ["turfa", 26, -196], ["turfa", 60, -30], ["turfa", -60, -20], ["turfa", 18, -120],
	["minerio", 152, -124], ["minerio", -10, -318], ["minerio", -60, -330], ["minerio", 266, -270], ["minerio", -326, -46], ["minerio", -200, -96], ["minerio", 300, 40], ["minerio", -340, 100], ["minerio", 60, -160], ["minerio", 210, -150],
]

const FINAIS := {
	"triste": ["A calçada cala-se", "Restam %d pessoas. Demasiado poucas para manter cinco fogos. No inverno, a Portagem fecha as portas por dentro."],
	"bom": ["Sete noites", "%d pessoas viram nascer o sol. Ausenda voltou ao mar sem a filha, e há de cantar outra vez. Mas não este ano."],
	"verdadeiro": ["Os três badalos", "Os sinos da Sé tocaram e a Lia ouviu. %d pessoas viram uma menina correr pela calçada até à mãe. O mar fechou-se atrás das duas."],
	"caiu": ["O portão cedeu", "Ninguém acendeu os fogos na manhã seguinte."],
}


static func nivel(xp: int) -> int:
	var n := 1
	while xp >= xp_de(n + 1):
		n += 1
	return n


static func xp_de(n: int) -> int:
	return int(45.0 * pow(n - 1.0, 1.65))
