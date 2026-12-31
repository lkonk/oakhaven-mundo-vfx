class_name IconesTinta
extends RefCounted
## ONDE é escrito por ferramentas/ui_tinta.py: não mexer nele à mão. A casa de cada ícone em assets/ui/icones.png.

const FOLHA := preload("res://assets/ui/icones.png")
const CASA := 128
const COLUNAS := 8
const ONDE := {
	"golpe": 0, "pesado": 1, "esquiva": 2, "salto": 3, "defesa": 4, "poder": 5, "frasco": 6, "troca": 7,
	"mira": 8, "menu": 9, "usar": 10, "mapa": 11, "correr": 12, "gente": 13, "moedas": 14, "ferro": 15,
	"turfa": 16, "portao": 17, "xp": 18, "fogo": 19, "folha": 20, "sino": 21, "amuleto": 22, "arca": 23,
	"obra": 24, "senhor": 25, "brasa": 26, "gelo": 27, "raio": 28, "agua": 29, "vento": 30, "sombra": 31,
	"terra": 32, "luz": 33, "sangue": 34, "vazio": 35, "som": 36, "raiz": 37, "nevoa": 38, "lamina": 39,
	"morte": 40, "tempo": 41, "portagem": 42, "calcada": 43, "cruz": 44, "moinho": 45, "lancas": 46, "abadia": 47,
	"torre": 48, "breu": 49, "dentes": 50, "nau": 51, "ermida": 52, "ponte": 53, "aldeia": 54, "centelha": 55,
	"estilha": 56, "vaga": 57, "veu": 58, "roda": 59, "vidro": 60, "sorvedouro": 61, "cogumelo": 62, "espada": 63,
	"espadas": 64, "sopro": 65, "malho": 66, "trompa": 67, "espelho": 68, "maos": 69, "aurora": 70, "prumo": 71,
	"costelas": 72, "calice": 73, "cortina": 74, "muro": 75, "engrenagem": 76, "asas": 77, "serpe": 78, "fenda": 79,
	"olho": 80, "abrir": 81, "recusar": 82, "fala": 83, "fechar": 84, "visto": 85, "cadeado": 86, "seta": 87,
	"dia": 88, "tarde": 89, "noite": 90, "som_alto": 91, "imagem": 92, "controle": 93, "sair": 94, "alabarda": 95,
	"lanca": 96, "cajado": 97, "estrela": 98, "corvo": 99, "corrente": 100, "tufao": 101, "cavalo": 102, "machado": 103,
	"foice": 104, "adagas": 105, "arco": 106, "vara": 107, "elmo": 108, "couraca": 109, "bolsa": 110, "livro": 111,
	"gruta": 112, "sal": 113, "rede": 114, "vaso": 115, "bigorna": 116, "manopla": 117, "lanterna": 118, "pendulo": 119,
	"cadafalso": 120, "bolha": 121, "ariete": 122, "andorinha": 123, "ancora": 124,
}


## Os lugares do mundo sem desenho próprio levam o do que lá está.
const LUGAR := {"se": "abadia", "areal": "brasa", "valas": "morte", "carvao": "fogo", "estalagem": "aldeia", "farol": "torre", "lumes": "cogumelo", "mina": "gruta", "colosso": "costelas",
	"convento": "abadia", "corvos": "corvo", "gigante": "costelas", "brasal": "brasa", "fornalha": "fogo", "reis": "senhor", "urzes": "aldeia", "castelo": "muro", "covil": "serpe",
	"legiao": "lancas", "cerco": "lancas", "cabana": "aldeia", "nome": "estrela", "velas": "moinho", "lobos": "dentes", "folhas": "folha", "carvalho": "raiz", "escada": "cruz",
	"milolhos": "olho", "sorvo": "sorvedouro", "monolito": "fenda", "ossada": "costelas", "deitado": "senhor", "trespassada": "serpe", "montante": "espada", "prometida": "ponte",
	"guardioes": "defesa", "vertedora": "agua", "santo": "luz", "dragoes": "serpe", "anjo": "asas", "vermelha": "aldeia", "crista": "muro", "barbas": "senhor", "escarpa": "ermida",
	"bandeiras": "torre", "esporao": "aldeia", "lago": "torre", "pendentes": "torre", "arcosmar": "ponte", "abobada": "ponte", "porta": "portao", "boca": "gruta", "muralhas": "gelo",
	"agulha": "gelo", "suspensas": "vento", "saloes": "gruta", "poco": "olho", "ninfeu": "vaga", "cais": "nau", "penhalta": "portagem", "rubral": "portagem", "vidral": "portagem",
	"altalua": "portagem", "carvalhosa": "portagem"}


static func casa(nome: String) -> Rect2:
	var i: int = ONDE.get(nome, ONDE.get(LUGAR.get(nome, ""), 0))
	return Rect2(i % COLUNAS * CASA, i / COLUNAS * CASA, CASA, CASA)
