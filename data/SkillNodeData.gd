class_name SkillNodeData
extends Resource
## Um nó da árvore de um herói. Ou é uma habilidade de assinatura (`tecnica` preenchida: vem com o nível, de graça),
## ou uma melhoria que se acende com um lume. O que uma habilidade faz à luta está na ficha dela em PowersRegistry;
## o que uma melhoria muda está em `soma` (números) ou no sítio que pergunta `partida.sabe(id)` (regras).

@export_group("Na árvore")
## Nome curto e único. As partidas guardam-no: não mudar o de um nó que já saiu.
@export var id: StringName
@export var nome := ""
@export var frase := ""
@export var icone := "estrela"
## Nível em que se aprende (habilidades) ou a partir do qual se pode acender (melhorias).
@export_range(1, 30) var nivel := 1
## Lumes que custa. As habilidades de assinatura não custam nenhum.
@export_range(0, 5) var custo := 1
## O nó que tem de estar aceso antes deste. Vazio: é o primeiro do ramo.
@export var depois_de: StringName
## Só quem conjura o pode acender.
@export var precisa_magia := false
## O que soma aos números da partida: vida, folego, aprumo, defesa, critico, cura, mal…
@export var soma: Dictionary = {}

@export_group("Habilidade de assinatura")
## Id da técnica em PowersRegistry.LISTA. Vazio nas melhorias.
@export var tecnica: StringName
## Animação do corpo inteiro e a que ritmo.
@export var animacao: StringName = &"golpe_forte"
@export var ritmo := 1.0
## Segundos até sair, e até o corpo ficar livre.
@export var instante := 0.3
@export var dura := 0.8
## Voltas que o corpo dá sobre si à volta do instante em que sai.
@export var voltas := 0.0


func e_tecnica() -> bool:
	return tecnica != &""


func chave() -> String:
	return String(tecnica if e_tecnica() else id)


func titulo() -> String:
	return String(PowersRegistry.de(PowersRegistry.indice(tecnica)).nome) if e_tecnica() else nome


func texto() -> String:
	if not e_tecnica():
		return frase
	var i := PowersRegistry.indice(tecnica)
	return "%s %s." % [PowersRegistry.de(i).frase, PowersRegistry.resumo(i)]


func desenho() -> String:
	return String(PowersRegistry.de(PowersRegistry.indice(tecnica)).icone) if e_tecnica() else icone
