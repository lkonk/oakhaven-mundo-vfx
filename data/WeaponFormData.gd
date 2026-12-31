class_name WeaponFormData
extends Resource
## A segunda forma de uma arma: como a peça muda no ar e como passa a bater.
## Uma por arma em `data/formas/NOME.tres`. A forma de base é a rápida; esta é a pesada ou estendida.

@export var nome := ""
@export var frase := ""

@export_group("Peça")
## Onde acaba o cabo e começa a cabeça, em metros a partir da mão.
@export var pescoco := 0.5
## Quanto o cabo estica acima e abaixo da mão.
@export var haste := 1.0
@export var cauda := 1.0
## Quanto a cabeça cresce em comprimento e em largura.
@export var cabeca := 1.0
@export var largura := 1.0
## As duas peças de um par juntam-se numa só, de duas pontas.
@export var junta := false
@export var rasto := Color(0, 0, 0, 0)

@export_group("Golpe")
@export var ritmo := 0.84
@export var dano := 1.38
@export var alcance := 0.7
@export var arco := 1.15
@export var folego := 1.35
## Dano a mais na postura do inimigo.
@export var abala := 0.5
## Não para a meio quando leva.
@export var firme := true
## Séries próprias, se as houver: substituem combo, pesado ou investe da arma. Com séries próprias os multiplicadores acima só contam no fôlego e na postura.
@export var golpes := {}

@export_group("Transformar")
## O golpe que se dá ao mudar a meio da série: a abrir (rápida para pesada) e a fechar.
@export var abre := {"a": "golpe_3", "bate": 0.64, "fim": 1.0, "ritmo": 1.12, "passo": 1.5, "dano": 1.7, "raio": 0.4, "arco": 200.0, "forte": true, "lua": true}
@export var fecha := {"a": "investida", "bate": 0.31, "fim": 0.72, "ritmo": 1.2, "passo": 2.4, "dano": 1.35, "raio": 0.0, "arco": 90.0}


static var _lidas := {}


static func de(arma: String) -> WeaponFormData:
	if not _lidas.has(arma):
		var c := "res://data/formas/%s.tres" % arma
		_lidas[arma] = load(c) if ResourceLoader.exists(c) else null
	return _lidas[arma]
