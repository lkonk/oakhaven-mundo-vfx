class_name EnemyArchetype
extends Resource
## O jeito de lutar de uma espécie: a que distância gosta de estar, como anda à volta, o que o faz saltar e os seus golpes.
## Um por inimigo, em res://data/movesets/. A vida, o dano e o corpo continuam em FichaInimigo.

@export var enemy_id: StringName
## duelista, colosso, conjurador, guarda, flanco, matilha, atirador, comum, comando ou fera.
@export var role_tag: StringName = &"comum"
@export_group("Entre golpes")
@export var preferred_distance := 2.2
@export var strafe_speed_mult := 1.0
## Metros que avança e recua à volta da distância preferida, a medir o herói.
@export var footsies_m := 0.0
## 0 a 1: quanto procura as costas do herói em vez de rodar ao acaso.
@export_range(0.0, 1.0) var flank_bias := 0.0
## Mais perto do que isto, recua. 0 = nunca foge.
@export var kite_distance := 0.0
## Parte do dano de arma que a guarda erguida tira, de frente. 0 = não se defende.
@export_range(0.0, 1.0) var guard_ratio := 0.0
## Segundos entre o fim de um golpe e o seguinte, do menor ao maior.
@export var pause_sec := Vector2(0.9, 2.0)
## Rapidez com que se vira para o herói enquanto avisa.
@export var turn_rate := 4.0
## Cor dos avisos que põe no chão.
@export var warning_color := Color(0.95, 0.42, 0.12)
@export_group("Escolha")
## Peso de um golpe acabado de usar (0 = nunca repete, 1 = tanto faz).
@export_range(0.0, 1.0) var repeat_penalty := 0.35
## Frações de vida em que muda de fase, da maior para a menor.
@export var phase_hp_thresholds := PackedFloat32Array()
## Lugares que ocupa na luta (ArenaDirector). Um colosso vale por dois.
@export var aggro_slot_cost := 1
## Hipótese de castigar logo quem bebe o frasco ou falha um golpe ao pé dele.
@export_range(0.0, 1.0) var react_to_heal_or_whiff := 0.0
@export var patterns: Array[EnemyPattern] = []


func fase(vida: float) -> int:
	var f := 1
	for q in phase_hp_thresholds:
		if vida <= q:
			f += 1
	return f


func alcance_max() -> float:
	var m := 0.0
	for p in patterns:
		m = maxf(m, p.max_range)
	return m


func padrao(id: StringName) -> EnemyPattern:
	for p in patterns:
		if p.id == id:
			return p
	return null
