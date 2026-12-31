class_name DadosCalcada
extends RefCounted
## Todos os números e textos do jogo. Para equilibrar, mude aqui; as regras não têm números soltos.

## O dia do mundo: [hora, segundos]. É ambiente: nenhuma regra espera por ele.
const HORAS: Array[Array] = [["dia", 480.0], ["tarde", 110.0], ["noite", 260.0]]
## De quantas em quantas noites a lua nasce vermelha.
const LUA_DE_SANGUE := 7
const GENTE_INICIO := 20

const DIFICULDADES: Array[Dictionary] = [
	{"nome": "Peregrino", "frase": "Para seguir a história.", "vida": 0.75, "dano": 0.6, "xp": 1.0},
	{"nome": "Sentinela", "frase": "Como foi pensado.", "vida": 1.0, "dano": 1.0, "xp": 1.0},
	{"nome": "Mártir", "frase": "Batem mais e aguentam mais.", "vida": 1.35, "dano": 1.45, "xp": 1.25},
]

## Saque de quem cai: probabilidade de deixar alguma coisa, e ao fim de quantos sem nada é certo.
const SAQUE := {"acaso": 0.26, "piedade": 5}

# ---------- Heróis ----------
## Os atributos, o equipamento e o que é só de cada um estão em data/classes/*.tres (CharacterClassData).
## Golpes: bate e fim em segundos do clipe; passo em metros; arco em graus.
const HEROIS := {
	"brites": {
		"nome": "Brites", "arma": "Alabarda", "frase": "Guardou a porta norte onze anos.", "manha": "O terceiro golpe varre em meia-lua e apanha todos à volta.",
		"passo": 1.0, "rasto": Color(0.72, 0.82, 1.0), "ponta": [0.55, 1.4], "chega": 5.5,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.43, "volta": "golpe_1_volta", "ritmo": 0.92, "passo": 1.0, "dano": 18.0, "raio": 2.9, "arco": 130.0},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.53, "volta": "golpe_2_volta", "ritmo": 0.92, "passo": 1.1, "dano": 20.0, "raio": 2.9, "arco": 150.0},
			{"a": "golpe_3", "bate": 0.64, "fim": 1.02, "passo": 1.3, "dano": 36.0, "raio": 3.6, "arco": 300.0, "forte": true, "lua": true}],
		"pesado": {"a": "golpe_forte", "bate": 0.48, "bate2": 1.15, "fim": 1.5, "ritmo": 1.1, "passo": 1.9, "dano": 27.0, "raio": 3.1, "arco": 190.0, "forte": true},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.95, "ritmo": 0.95, "passo": 4.2, "dano": 38.0, "raio": 2.9, "arco": 90.0, "forte": true}},
	"fernao": {
		"nome": "Fernão", "arma": "Martelo", "frase": "Forjou a grade que hoje está aberta.", "manha": "Cada golpe aquece o martelo. Com cinco brasas, o Pesado rebenta o chão.",
		"passo": 0.92, "rasto": Color(1.0, 0.55, 0.22), "ponta": [0.5, 1.2], "chega": 5.0,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.43, "volta": "golpe_1_volta", "ritmo": 0.66, "passo": 1.0, "dano": 29.0, "raio": 2.5, "arco": 130.0, "firme": true},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.53, "volta": "golpe_2_volta", "ritmo": 0.68, "passo": 1.0, "dano": 31.0, "raio": 2.5, "arco": 140.0, "firme": true},
			{"a": "golpe_3", "bate": 0.64, "fim": 1.02, "ritmo": 0.9, "passo": 1.6, "dano": 52.0, "raio": 2.8, "arco": 120.0, "forte": true, "firme": true, "chao": 1.2}],
		"pesado": {"a": "golpe_3", "bate": 0.64, "fim": 1.05, "ritmo": 0.78, "passo": 1.8, "dano": 58.0, "raio": 3.0, "arco": 140.0, "forte": true, "firme": true, "chao": 1.6, "calor": true},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.95, "ritmo": 0.82, "passo": 4.0, "dano": 54.0, "raio": 2.7, "arco": 100.0, "forte": true, "firme": true, "chao": 1.2}},
	"mecia": {
		"nome": "Mécia", "arma": "Lança", "frase": "Cresceu no paul e conhece-lhe os passos.", "manha": "Dobro do dano pelas costas. O Pesado atira a lança.",
		"passo": 1.1, "rasto": Color(0.65, 1.0, 0.82), "ponta": [0.7, 1.34], "chega": 6.0, "rola": 11.0,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.40, "volta": "golpe_1_volta", "ritmo": 1.22, "passo": 1.2, "dano": 14.0, "raio": 3.1, "arco": 80.0},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.48, "volta": "golpe_2_volta", "ritmo": 1.25, "passo": 1.2, "dano": 15.0, "raio": 3.1, "arco": 90.0},
			{"a": "investida", "bate": 0.31, "fim": 0.70, "ritmo": 1.25, "passo": 2.6, "dano": 27.0, "raio": 3.2, "arco": 60.0, "forte": true}],
		"pesado": {"a": "arremesso", "bate": 0.42, "fim": 0.85, "ritmo": 1.15, "passo": 0.0, "dano": 44.0, "raio": 0.0, "arco": 0.0, "forte": true, "tiro": "lanca"},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.85, "ritmo": 1.1, "passo": 5.4, "dano": 40.0, "raio": 3.0, "arco": 80.0, "forte": true}},
	"gaspar": {
		"nome": "Frei Gaspar", "arma": "Cajado", "frase": "Leva o lume da Sé numa vara torta.", "manha": "Chamas que procuram o alvo. O Pesado abre um círculo que cura.",
		"passo": 0.97, "rasto": Color(1.0, 0.5, 0.18), "ponta": [0.3, 0.95], "chega": 18.0,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.43, "volta": "golpe_1_volta", "ritmo": 0.95, "passo": 0.0, "dano": 15.0, "raio": 0.0, "arco": 0.0, "tiro": "chama"},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.53, "volta": "golpe_2_volta", "ritmo": 0.95, "passo": 0.0, "dano": 16.0, "raio": 0.0, "arco": 0.0, "tiro": "chama"},
			{"a": "golpe_3", "bate": 0.64, "fim": 1.0, "ritmo": 1.05, "passo": 0.4, "dano": 34.0, "raio": 3.4, "arco": 360.0, "forte": true, "chao": 1.1}],
		"pesado": {"a": "magia_solta", "bate": 0.2, "fim": 0.6, "ritmo": 1.0, "passo": 0.0, "dano": 0.0, "raio": 0.0, "arco": 0.0, "circulo": true},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.95, "passo": 3.4, "dano": 26.0, "raio": 2.6, "arco": 100.0, "forte": true}},
}

const ATRIBUTOS: Array[Dictionary] = [
	{"id": "vigor", "icone": "sangue", "nome": "Vigor", "frase": "+9 de vida"},
	{"id": "folego", "icone": "vento", "nome": "Fôlego", "frase": "+7 de fôlego"},
	{"id": "resistencia", "icone": "defesa", "nome": "Resistência", "frase": "+5 de aprumo e 1% de defesa"},
	{"id": "forca", "icone": "golpe", "nome": "Força", "frase": "+5% de dano da arma"},
	{"id": "fe", "icone": "luz", "nome": "Fé", "frase": "+8% de dano dos poderes"},
]

## Como cada atributo vira número: o que se tem com zero, e quanto dá cada ponto (base do ofício mais os gastos).
## vigor em vida, folego em fôlego, resistencia em aprumo, forca e fe em multiplicador de dano.
const CONTA := {"vigor": [20.0, 9.0], "folego": [40.0, 7.0], "resistencia": [15.0, 5.0], "forca": [0.5, 0.05], "fe": [0.2, 0.08]}

const AMULETOS := {
	"dente": {"nome": "Dente do Círculo", "frase": "Aparar devolve 12 de vida."},
	"sal": {"nome": "Bolsa de Sal", "frase": "Menos 20% de dano dos afogados."},
	"brasa": {"nome": "Brasa Dormente", "frase": "O terceiro golpe queima à volta."},
	"corda": {"nome": "Corda de Enforcado", "frase": "Uma vez por descanso, cair não é o fim."},
	"penas": {"nome": "Penas de Gralha", "frase": "A esquiva custa metade."},
	"lagrima": {"nome": "Lágrima de Vidro", "frase": "O fulgor enche 40% mais depressa."},
	"moeda": {"nome": "Moeda do Barqueiro", "frase": "Moedas a dobrar."},
	"lia": {"nome": "Fita da Lia", "frase": "Regenera vida mesmo em luta."},
}

const ESPECIES := {"afogado": 8, "rastejo": 4, "lanceiro": 3, "casco": 2, "vulto": 2, "sineiro": 1}

# ---------- Encontros ao acaso ----------
## Longe dos lugares, de `cada` em `cada` segundos, a hipótese de alguém sair do nevoeiro. De noite, mais.
const ENCONTROS := {"cada": 28.0, "dia": 0.40, "tarde": 0.50, "noite": 0.70, "lua": 0.95}
## Quem só anda de noite junta-se aos da terra.
const SO_DE_NOITE: Array[String] = ["vulto", "enforcado", "sineiro"]

# ---------- Viajantes ----------
## Batem à porta da Portagem, que é ruína e abrigo. falso: sobem do mar com cara de gente, e mostram-na se os deixares entrar.
const CARAVANAS: Array[Dictionary] = [
	{"quem": ["taberneira", "moca"], "nome": "Duas mulheres do Vale", "fala": "Trazemos farinha e um forno às costas. Só pedimos parede.", "pista": "Têm as botas brancas de farinha seca.", "falso": false, "gente": 3, "ganha": {"turfa": 3}},
	{"quem": ["anciao"], "nome": "Um pescador sozinho", "fala": "O meu barco virou. A minha família vem já a seguir.", "pista": "Não chove há três dias, e ele pinga.", "falso": true, "gente": 0, "vem": [["afogado", 3]]},
	{"quem": ["ferreiro", "moca"], "nome": "Pai e filha", "fala": "Sei bater ferro. Ela sabe ler. Abram.", "pista": "A menina lê em voz alta o letreiro da porta, sem se enganar.", "falso": false, "gente": 2, "ganha": {"ferro": 4}},
	{"quem": ["guarda", "guarda"], "nome": "Dois soldados do Alcaide", "fala": "Procuramos a guarda da Sé. Temos ordem escrita.", "pista": "A ordem tem a data de amanhã, e a tinta escorre.", "falso": true, "gente": 0, "vem": [["lanceiro", 2], ["afogado", 1]]},
	{"quem": ["moca", "anciao"], "nome": "Os de Santa Cinza", "fala": "Fugimos do abade. Ele já não tem rosto para nos chamar.", "pista": "Tremem com o frio. Os mortos não tremem.", "falso": false, "gente": 4, "ganha": {"moedas": 40}},
	{"quem": ["taberneira"], "nome": "Uma mãe com um embrulho", "fala": "O menino dorme. Não o acordem, por favor.", "pista": "O embrulho está vazio. Ela sabe, e chora como gente viva.", "falso": false, "gente": 1, "ganha": {"amuleto": "sal"}},
	{"quem": ["moca"], "nome": "Uma menina de fita azul", "fala": "Chamo-me Lia. A minha mãe canta tão alto.", "pista": "Não tem sombra. Mas também não tem maldade nenhuma.", "falso": false, "gente": 1, "ganha": {"amuleto": "lia"}},
]

# ---------- Obras da Portagem ----------
## O que o Rui levanta na ruína, a troco de ferro e moedas. `gente`: quantos braços pede. As obras de cerco saíram (WorldModeConfig).
const OBRAS: Array[Dictionary] = [
	{"id": "frasco", "icone": "frasco", "nome": "Boticária", "frase": "Mais um gole no frasco.", "max": 3, "ferro": [3, 7, 12], "moedas": [40, 110, 220], "gente": [20, 24, 30]},
	{"id": "turfeira", "icone": "turfa", "nome": "Turfeira", "frase": "Três turfas a cada nascer do sol.", "max": 2, "ferro": [2, 6], "moedas": [30, 90], "gente": [20, 26]},
	{"id": "ferraria", "icone": "ferro", "nome": "Forja maior", "frase": "A arma sobe de nível pela metade do preço.", "max": 1, "ferro": [10], "moedas": [150], "gente": [25]},
]

# ---------- Gente da cidade ----------
## rotina: [x, z, clipe, segundos, olha (graus)]
const GENTE: Array[Dictionary] = [
	{"id": "bento", "quem": "ferreiro", "nome": "Bento, o ferreiro", "servico": "forja", "rotina": [[-270.5, 290.0, "lenha", 14.0, 90.0], [-269.0, 287.5, "bracos_cruzados", 7.0, -110.0]],
		"falas": ["Traz-me ferro da serra e eu dou-te fio.", "Três golpes seguidos: o terceiro parte ossos.", "Quando um deles brilhar na cara, rola. Não apares por orgulho."]},
	{"id": "anselmo", "quem": "anciao", "nome": "Anselmo, o deão", "servico": "livro", "rotina": [[-254.5, 307.0, "ajoelhado", 30.0, 0.0]],
		"falas": ["A Sé perdeu os três badalos. Sem sino, eles não se lembram que morreram.", "Um está com o abade, outro com o alcaide. O terceiro, no breu.", "Ausenda não é má. É mãe. É pior."]},
	{"id": "dulce", "quem": "taberneira", "nome": "Dulce, a taberneira", "servico": "loja", "rotina": [[-250.0, 294.0, "falar", 10.0, -120.0], [-251.5, 287.0, "bracos_cruzados", 8.0, 140.0]],
		"falas": ["Ainda há sopa. Ninguém pergunta de quê.", "Vendo turfa. Uma fogueira acesa vale mais do que uma espada."]},
	{"id": "ines", "quem": "moca", "nome": "Inês", "servico": "recado", "rotina": [[-264.0, 286.0, "colher", 9.0, 40.0], [-263.0, 277.0, "parado", 4.0, -140.0], [-251.0, 276.0, "regar", 9.0, 120.0], [-263.0, 277.0, "parado", 3.0, -30.0]],
		"falas": ["O poço devolve vozes à noite. Finjo que não ouço.", "Preciso de um favor. Pago com o que tenho."]},
	{"id": "rui", "quem": "guarda", "nome": "Rui, mestre de obras", "servico": "obras", "rotina": [[-263.5, 234.5, "parado", 9.0, 0.0], [-263.0, 238.0, "parado", 7.0, -180.0]],
		"falas": ["Este portão já não fecha, e ainda bem. Uma porta aberta traz mais gente do que uma muralha.", "Vês os cinco fogos da calçada? São marcos de quem vinha a pé pelo mar. Acende-os e ficam acesos.", "Traz-me ferro e braços, que eu levanto o que caiu.", "Diz-se que Ausenda responde a quem levar um badalo até ao fim da calçada. Eu não ia sem os três."]},
]

const RECADOS: Array[Dictionary] = [
	{"texto": "Calar 5 afogados", "tipo": "mata", "alvo": "afogado", "n": 5, "moedas": 30, "xp": 60},
	{"texto": "Trazer 4 pedaços de ferro", "tipo": "ferro", "alvo": "", "n": 4, "moedas": 35, "xp": 50},
	{"texto": "Acender uma fogueira nova", "tipo": "fogueira", "alvo": "", "n": 1, "moedas": 25, "xp": 60},
	{"texto": "Calar 3 rastejos", "tipo": "mata", "alvo": "rastejo", "n": 3, "moedas": 40, "xp": 70},
	{"texto": "Encontrar uma folha do Livro Afogado", "tipo": "folha", "alvo": "", "n": 1, "moedas": 30, "xp": 70},
	{"texto": "Desarmar 3 lanceiros", "tipo": "mata", "alvo": "lanceiro", "n": 3, "moedas": 50, "xp": 90},
	{"texto": "Abrir uma arca longe da Portagem", "tipo": "arca", "alvo": "", "n": 1, "moedas": 30, "xp": 80},
]

# ---------- Fins ----------
## O encontro com Ausenda, com menos de três badalos ou com todos. Depois de qualquer um o mundo continua.
const FINAIS := {
	"bom": ["Ausenda calou-se", "Voltou ao mar sem a filha, e há de cantar outra vez. Falta-te a Sé inteira: com os três badalos, a Lia talvez a ouça."],
	"verdadeiro": ["Os três badalos", "Os sinos da Sé tocaram e a Lia ouviu. %d pessoas viram uma menina correr pela calçada até à mãe. O mar fechou-se atrás das duas."],
}


static func nivel(xp: int) -> int:
	var n := 1
	while xp >= xp_de(n + 1):
		n += 1
	return n


static func xp_de(n: int) -> int:
	return int(45.0 * pow(n - 1.0, 1.65))
