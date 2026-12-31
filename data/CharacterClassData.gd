class_name CharacterClassData
extends Resource
## O arquétipo de um herói: com que atributos e equipamento sai de casa, se conjura, e o que só ele sabe fazer.
## Um ficheiro por herói em res://data/classes. Os golpes da arma estão em DadosCalcada.HEROIS; o que se aprende
## pelo caminho é de CharacterProgression.

const PASTA := "res://data/classes/%s.tres"

@export var id: StringName
@export var nome := ""
## O nome do ofício e a maneira de jogar, em poucas palavras.
@export var oficio := ""
@export var identidade := ""
## Só quem o tem verdadeiro abre o ataque mágico, as casas de feitiços e o ramo do Verbo.
@export var can_use_magic := false

@export_group("Atributos base")
## Todos os ofícios somam 50. As contas que os transformam em números estão em DadosCalcada.CONTA.
@export_range(1, 40) var vigor := 10
@export_range(1, 40) var folego := 10
@export_range(1, 40) var resistencia := 10
@export_range(1, 40) var forca := 10
@export_range(1, 40) var fe := 10

@export_group("Equipamento inicial")
## Casa da peça -> [tipo em regras.json, nome]. Casas: arma, seg, elmo, peito.
@export var equipamento: Dictionary = {}
## Consumíveis: id em PowersRegistry -> quantos leva, repostos na fogueira.
@export var itens: Dictionary = {}

@export_group("Só dele")
## Habilidades que mais ninguém tem. Vêm com o nível.
@export var unique_signature_skills: Array[SkillNodeData] = []
## O traço: uma medida própria que se enche a jogar como o ofício pede e que o Pesado gasta. Ver ClassTraitComponent.
@export var traco_nome := ""
@export var traco_enche := ""
@export var traco_gasta := ""
@export var traco_icone := "brasa"
@export var traco_cor := Color(0.93, 0.50, 0.20)
@export_range(1, 6) var traco_max := 3
## Melhorias do ofício, na árvore.
@export var melhorias: Array[SkillNodeData] = []

@export_group("Magia")
## Os quatro feitiços com que começa, pela ordem das casas.
@export var mao_inicial: Array[StringName] = []
## Ataque mágico básico: escola (dá a cor), dano de cada lume e quantos tem a série.
@export var basico_escola: StringName = &"luz"
@export var basico_dano := 11.0
@export_range(2, 6) var basico_serie := 4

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


func atributos() -> Dictionary:
	return {"vigor": vigor, "folego": folego, "resistencia": resistencia, "forca": forca, "fe": fe}
