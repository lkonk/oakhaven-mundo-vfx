class_name SkillBranchData
extends Resource
## Um ramo da árvore, de baixo para cima. Os de res://data/arvore são de todos; o do ofício está na classe de cada herói.

@export var id: StringName
@export var nome := ""
@export var diz := ""
@export var icone := "estrela"
## Fechado a quem não conjura: nenhum nó daqui se acende, nem com lumes de sobra.
@export var precisa_magia := false
@export var nos: Array[SkillNodeData] = []
