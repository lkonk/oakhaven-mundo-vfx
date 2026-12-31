class_name SoldadoCalcada
extends Node3D
## Um legionário de sombra, chamado para a luta com Ausenda por quem rendeu a legião. Não morre: fere quem chega ao seu posto.

const DANO := 15.0
const ALCANCE := 3.6

var jogo: JogoCalcada
var posto := Vector3.ZERO
var figura: Figura
var _t := 0.0
var _bate := -1.0


func prepara(j: JogoCalcada, onde: Vector3) -> void:
	jogo = j
	posto = onde
	figura = Figura.new()
	figura.quem = "soldado"
	add_child(figura)
	figura.pes.chao = jogo.mundo.altura
	ManchaContacto.junta(figura, 0.40)
	global_position = onde
	rotation.y = PI


func _physics_process(delta: float) -> void:
	var longe := global_position.distance_to(jogo.heroi.global_position)
	if longe > 90.0:
		return
	_t += delta
	var a := jogo.mestre.mais_perto(global_position, -global_basis.z, ALCANCE + 1.6)
	var quer := PI
	if a:
		var d := a.global_position - global_position
		quer = atan2(-d.x, -d.z)
		if _t > 1.7 and d.length() < ALCANCE:
			_t = 0.0
			_bate = 0.36
			figura.faz(["golpe_1", "golpe_2"].pick_random(), {"ritmo": 0.7, "sai": 0.35})
	if _bate > 0.0:
		_bate -= delta
		if _bate <= 0.0 and a:
			a.leva(DANO, global_position, 2.0)
			AudioBusManager.toca("corta", global_position, -4.0)
	rotation.y = lerp_angle(rotation.y, quer, 1.0 - exp(-7.0 * delta))
	figura.pes.active = longe < 18.0
	if longe < 45.0:
		figura.anima(delta)
