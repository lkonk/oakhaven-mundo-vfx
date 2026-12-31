class_name CharacterClassData
extends Resource
## O ofício de um herói, no que toca à magia: se conjura, com que mão começa e que habilidades são só dele.
## Um ficheiro por herói em res://data/classes. A Etapa 5 acrescenta aqui atributos e progressão.

const PASTA := "res://data/classes/%s.tres"

@export var id: StringName
@export var nome := ""
## Só quem o tem verdadeiro abre o ataque mágico e as quatro casas de feitiços.
@export var can_use_magic := false
## Habilidades que mais ninguém tem.
@export var unique_signature_skills: Array[SkillNodeData] = []

@export_group("Magia")
## Os quatro feitiços com que começa, pela ordem das casas.
@export var mao_inicial: Array[StringName] = []
## Ataque mágico básico: escola (dá a cor), dano de cada lume e quantos tem a série.
@export var basico_escola: StringName = &"luz"
@export var basico_dano := 11.0
@export_range(2, 6) var basico_serie := 4

@export_group("Consumíveis")
## id em PowersRegistry -> quantos leva, repostos na fogueira.
@export var itens: Dictionary = {}

static var _lidas := {}


static func de(quem: String) -> CharacterClassData:
	if not _lidas.has(quem):
		_lidas[quem] = load(PASTA % quem)
	return _lidas[quem]


## O nó de habilidade desta técnica, ou null se não for desta classe.
func habilidade(tecnica: String) -> SkillNodeData:
	for s in unique_signature_skills:
		if s.tecnica == tecnica:
			return s
	return null
