class_name MoradorCalcada
extends StaticBody3D
## Gente da Portagem e das caravanas: segue uma rotina, vira-se para quem chega e conversa.

var ficha := {}
var jogo: JogoCalcada
var figura: Figura
var a_falar := false

var _i := 0
var _t := 0.0
var _anda := false
var _v := 0.0
var _y := 0.0


func prepara(j: JogoCalcada) -> void:
	jogo = j
	collision_layer = 2
	collision_mask = 0
	var c := CapsuleShape3D.new()
	c.radius = 0.34
	c.height = 1.75
	var s := CollisionShape3D.new()
	s.shape = c
	s.position.y = 0.88
	add_child(s)
	figura = Figura.new()
	figura.quem = ficha.quem
	add_child(figura)
	figura.pes.chao = _piso
	ManchaContacto.junta(figura, 0.36)
	var p: Array = ficha.rotina[0]
	global_position = Vector3(p[0], _piso(p[0], p[1]), p[1])
	rotation.y = deg_to_rad(p[4])
	_chega()


## O chão debaixo dos pés: o do mundo, ou o do soalho onde a ficha diz que está.
func _piso(x: float, z: float) -> float:
	return ficha.y if ficha.has("y") else jogo.mundo.altura(x, z)


func _chega() -> void:
	_anda = false
	_t = 0.0
	var p: Array = ficha.rotina[_i]
	figura.faz(p[2], {"entra": 0.4})
	figura.pes.peso = 0.0 if p[2] in ["ajoelhado", "sentado"] else 1.0


func fala(sim: bool) -> void:
	a_falar = sim
	if sim:
		figura.pes.peso = 1.0
		figura.faz("falar", {"entra": 0.35})
	elif _anda:
		figura.solta_acao(0.3)
	else:
		_chega()


func _physics_process(delta: float) -> void:
	var longe := global_position.distance_to(jogo.heroi.global_position)
	if longe > 70.0:
		return
	_t += delta
	var p: Array = ficha.rotina[_i]
	var olha := deg_to_rad(p[4])
	var quer := 0.0
	if a_falar:
		var d := jogo.heroi.global_position - global_position
		olha = atan2(-d.x, -d.z)
	elif _anda:
		var d := Vector3(p[0], 0, p[1]) - global_position * Vector3(1, 0, 1)
		olha = atan2(-d.x, -d.z)
		if d.length() < 0.15:
			_chega()
		elif ((jogo.heroi.global_position - global_position) * Vector3(1, 0, 1)).length() > 0.95 or d.dot(jogo.heroi.global_position - global_position) < 0.0:
			quer = 1.25
	elif _t > float(p[3]) and ficha.rotina.size() > 1:
		_i = (_i + 1) % ficha.rotina.size()
		_anda = true
		figura.solta_acao(0.4)
		figura.pes.peso = 1.0
	rotation.y = lerp_angle(rotation.y, olha, 1.0 - exp(-4.0 * delta))
	_v = lerpf(_v, quer, 1.0 - exp(-5.0 * delta))
	if _v > 0.02:
		var n := global_position - global_basis.z * _v * delta
		n.y = lerpf(global_position.y, _piso(n.x, n.z), 1.0 - exp(-14.0 * delta))
		global_position = n
	_y += delta
	if longe > 45.0 or (longe > 22.0 and _y < 0.05):
		return
	figura.pes.active = longe < 16.0
	figura.anda(_v)
	figura.anima(_y)
	_y = 0.0
