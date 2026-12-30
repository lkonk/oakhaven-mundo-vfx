class_name IconesTinta
extends RefCounted
## Escrito por ferramentas/ui_tinta.py: não mexer à mão. A casa de cada ícone em assets/ui/icones.png.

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
	"torre": 48, "breu": 49, "dentes": 50, "nau": 51, "ermida": 52, "ponte": 53, "aldeia": 54, "olho": 55,
	"abrir": 56, "recusar": 57, "fala": 58, "fechar": 59, "visto": 60, "cadeado": 61, "seta": 62, "dia": 63,
	"tarde": 64, "noite": 65, "som_alto": 66, "imagem": 67, "controle": 68, "sair": 69, "alabarda": 70, "lanca": 71,
	"cajado": 72, "estrela": 73, "corvo": 74, "corrente": 75, "tufao": 76,
}


static func casa(nome: String) -> Rect2:
	var i: int = ONDE.get(nome, 0)
	return Rect2(i % COLUNAS * CASA, i / COLUNAS * CASA, CASA, CASA)
