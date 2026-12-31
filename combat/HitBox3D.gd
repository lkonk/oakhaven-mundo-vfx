class_name HitBox3D
extends Area3D
## O volume que fere, aberto só durante a pancada: um cilindro cortado em leque (raio e arco).
## `abre` vê logo quem lá está e continua a ver até o tempo acabar; cada corpo só é tocado uma vez por golpe.
## Quem a usa liga-se a `tocou` e trata do dano.

signal tocou(alvo: HurtBox3D)
signal fechou(tocados: int)

const ALTO := 7.0
const MAXIMO := 32

## Que HurtBoxes procura.
@export_flags_3d_physics var procura := HurtBox3D.DO_INIMIGO

var aberta := false
var raio := 0.0
var arco := 360.0
var dir := Vector3.FORWARD

var _falta := 0.0
var _ja: Array[HurtBox3D] = []
var _cilindro := CylinderShape3D.new()
var _forma: CollisionShape3D


func _init() -> void:
	monitoring = false
	monitorable = false
	collision_layer = 0
	top_level = true


func _ready() -> void:
	collision_mask = procura
	_cilindro.height = ALTO
	_forma = CollisionShape3D.new()
	_forma.shape = _cilindro
	_forma.disabled = true
	add_child(_forma)
	set_physics_process(false)


## Abre o golpe em `onde`. Com `segundos` a 0 vê uma só vez. Devolve quantos tocou já.
func abre(onde: Vector3, r: float, para: Vector3, leque := 360.0, segundos := 0.0) -> int:
	raio = r
	arco = leque
	dir = (para * Vector3(1, 0, 1)).normalized()
	_ja.clear()
	_cilindro.radius = maxf(r, 0.05)
	global_transform = Transform3D(Basis.IDENTITY, onde)
	_falta = segundos
	aberta = true
	_forma.disabled = false
	set_physics_process(true)
	return _ve()


func fecha() -> void:
	if not aberta:
		return
	aberta = false
	_forma.disabled = true
	set_physics_process(false)
	fechou.emit(_ja.size())


## Leva o volume atrás de quem bate, enquanto está aberto.
func segue(onde: Vector3) -> void:
	if aberta:
		global_position = onde


func tocados() -> int:
	return _ja.size()


func _physics_process(delta: float) -> void:
	_falta -= delta
	if _falta <= 0.0:
		fecha()
	else:
		_ve()


func _ve() -> int:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _cilindro
	q.transform = global_transform
	q.collision_mask = procura
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var n := 0
	for t: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, MAXIMO):
		var h := t.collider as HurtBox3D
		if h == null or h in _ja or not _no_leque(h.dono.global_position):
			continue
		_ja.append(h)
		n += 1
		h.atingida.emit(self)
		tocou.emit(h)
		if not aberta: # quem levou pode ter acabado com o golpe
			break
	return n


func _no_leque(p: Vector3) -> bool:
	if arco >= 360.0:
		return true
	var d := (p - global_position) * Vector3(1, 0, 1)
	return d.length() <= 0.6 or rad_to_deg(d.angle_to(dir)) <= arco * 0.5
