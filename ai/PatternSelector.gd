class_name PatternSelector
extends RefCounted
## Escolhe o golpe seguinte: tira os que não servem agora e sorteia entre os outros, cada um com o seu peso.
## Um por inimigo, porque guarda o que ele já fez.

const CURA := &"cura"
const FALHA := &"falha"
## O que serve para castigar cada distração do herói.
const CASTIGO := {
	CURA: {EnemyPattern.Kind.GAP_CLOSER: 4.0, EnemyPattern.Kind.PROJECTILE: 3.0, EnemyPattern.Kind.BLINK: 2.5, EnemyPattern.Kind.RETREAT: 0.0, EnemyPattern.Kind.SUMMON: 0.2},
	FALHA: {EnemyPattern.Kind.MELEE: 2.5, EnemyPattern.Kind.COMBO: 3.0, EnemyPattern.Kind.SIGNATURE: 1.6, EnemyPattern.Kind.RETREAT: 0.1, EnemyPattern.Kind.SUMMON: 0.1},
}

var _descansa := {} # id -> instante em que volta a poder
var _feitos: Array[StringName] = []


func esquece() -> void:
	_descansa.clear()
	_feitos.clear()


## Peso deste golpe agora; 0 = não pode.
func peso(arq: EnemyArchetype, p: EnemyPattern, d: float, vida: float, agora: float, distracao := &"") -> float:
	if d < p.min_range or d > p.max_range or arq.fase(vida) < p.phase_min or vida > p.hp_ratio_max or float(_descansa.get(p.id, 0.0)) > agora:
		return 0.0
	var w := p.base_weight
	# no meio do seu alcance é onde o golpe rende mais
	var meio := (p.min_range + p.max_range) * 0.5
	w *= lerpf(1.0, 0.6, clampf(absf(d - meio) / maxf((p.max_range - p.min_range) * 0.5, 0.1), 0.0, 1.0))
	if not _feitos.is_empty() and _feitos[-1] == p.id:
		w *= arq.repeat_penalty
	elif _feitos.size() > 1 and _feitos[-2] == p.id:
		w *= sqrt(arq.repeat_penalty)
	if CASTIGO.has(distracao):
		w *= float(CASTIGO[distracao].get(p.kind, 1.0))
	return w


func escolhe(arq: EnemyArchetype, d: float, vida: float, agora: float, sorte: float, distracao := &"") -> EnemyPattern:
	var pesos := PackedFloat32Array()
	var soma := 0.0
	for p in arq.patterns:
		var w := peso(arq, p, d, vida, agora, distracao)
		pesos.append(w)
		soma += w
	if soma <= 0.0:
		return null
	var q := sorte * soma
	for i in pesos.size():
		q -= pesos[i]
		if q <= 0.0 and pesos[i] > 0.0:
			return arq.patterns[i]
	return null


func usou(p: EnemyPattern, agora: float) -> void:
	_feitos.append(p.id)
	if _feitos.size() > 3:
		_feitos.pop_front()
	if p.cooldown_sec > 0.0:
		_descansa[p.id] = agora + p.cooldown_sec
