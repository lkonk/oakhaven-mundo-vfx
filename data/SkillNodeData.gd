class_name SkillNodeData
extends Resource
## Uma habilidade de assinatura: que técnica é (id em PowersRegistry), quando se aprende e como o corpo a faz.
## O que ela faz à luta (golpes, tempos, recarga) está na ficha da técnica em PowersRegistry.

## Id da técnica em PowersRegistry.LISTA.
@export var tecnica: StringName
## Nível em que se aprende.
@export_range(1, 30) var nivel := 1
## Animação do corpo inteiro e a que ritmo.
@export var animacao: StringName = &"golpe_forte"
@export var ritmo := 1.0
## Segundos até sair, e até o corpo ficar livre.
@export var instante := 0.3
@export var dura := 0.8
## Voltas que o corpo dá sobre si à volta do instante em que sai.
@export var voltas := 0.0
