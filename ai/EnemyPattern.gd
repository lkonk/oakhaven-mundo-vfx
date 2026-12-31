class_name EnemyPattern
extends Resource
## Um golpe do repertório de um inimigo: quando se pode usar, como avisa, o que faz e quanto fica aberto depois.
## Só dados. Quem escolhe é PatternSelector; quem conta o tempo é EnemyBrainFSM; quem mexe o corpo é o inimigo.

enum Kind { MELEE, COMBO, GAP_CLOSER, SLAM, SHOCKWAVE, PROJECTILE, AREA, SUMMON, RETREAT, BLINK, SIGNATURE }

@export var id: StringName
@export var kind: Kind = Kind.MELEE
@export_group("Quando")
## Distância ao herói, em metros.
@export var min_range := 0.0
@export var max_range := 3.0
@export var base_weight := 1.0
@export var cooldown_sec := 0.0
## Fase mínima (1 = desde o início) e fração de vida abaixo da qual aparece (1 = sempre).
@export var phase_min := 1
@export_range(0.0, 1.0) var hp_ratio_max := 1.0
@export_group("Aviso")
## Do primeiro gesto à primeira pancada. Nunca se lê menos do que EnemyBrainFSM.LEITURA.
@export var telegraph_sec := 0.6
## Demora a mais, sorteada: quem esquiva de cor, esquiva cedo.
@export var telegraph_jitter_sec := 0.0
## Verdadeiro: escolhe a direção no começo e já não a corrige. Dá a volta quem anda para o lado.
@export var lock_rotation_during_telegraph := false
## Enquanto durar, no começo do aviso, pode desistir se o herói já saiu do alcance.
@export var cancel_window_sec := 0.0
@export_group("Golpe")
## Parte do abalo que não sente enquanto avisa e bate (0 a 1).
@export_range(0.0, 1.0) var poise_damage_reduction := 0.0
## Os passos, por ordem. Cada um: a (gesto), ritmo, bate (instantes do gesto, em segundos), fim, alc, arco (graus),
## passo (metros que anda; negativo recua), forca (vezes o dano). Podem ter ainda:
##   chao (racha o chão), onda (raio), projetil + tiros + leque (graus), chama + quantos,
##   area {raio, demora, quantos, onde: "heroi" | "frente" | "eu"}, some ("costas" | "longe"), arco_y (altura do salto),
##   depois (segundos até bater, contados do passo anterior; mais do que o mínimo = uma pausa que engana),
##   vira (corrige a direção até bater), sempre (faz-se mesmo que o herói já esteja longe).
@export var combo_steps: Array[Dictionary] = []
@export_group("Depois")
## Quanto tempo fica parado e aberto quando acaba.
@export var punishable_recovery_sec := 0.6


## Faz mal a alguém, ou é só um passo atrás, um sumiço, um chamado?
func fere() -> bool:
	for g in combo_steps:
		if float(g.get("forca", 0.0)) > 0.0:
			return true
	return false


func dura_ate_bater() -> float:
	return maxf(telegraph_sec, EnemyBrainFSM.LEITURA)


## Até onde a primeira pancada chega, contando o que anda.
func chega() -> float:
	if combo_steps.is_empty():
		return 0.0
	return float(combo_steps[0].get("alc", 0.0)) + maxf(float(combo_steps[0].get("passo", 0.0)), 0.0)
