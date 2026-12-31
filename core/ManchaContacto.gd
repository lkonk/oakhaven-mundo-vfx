class_name ManchaContacto
extends MeshInstance3D
## Mancha escura debaixo dos pés, para o perfil sem sombras: sem ela os corpos parecem a flutuar.

const GRUPO := &"mancha_contacto"
static var ligadas := false
## func(x, z) -> Vector3. Deita a mancha na encosta.
static var normal := Callable()

var _figura: Node3D
var _chao := Callable()


static func junta(f: Node3D, raio: float, piso := Callable()) -> void:
	var m := ManchaContacto.new()
	m._figura = f
	m._chao = piso
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * raio * 3.4
	m.mesh = q
	m.material_override = preload("res://shaders/mancha.tres")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	m.add_to_group(GRUPO)
	f.add_child(m)
	m.liga(ligadas)


static func muda(arvore: SceneTree, sim: bool) -> void:
	ligadas = sim
	arvore.call_group(GRUPO, "liga", sim)


func liga(sim: bool) -> void:
	visible = sim
	set_process(sim)


func _process(_delta: float) -> void:
	var p := _figura.global_position
	var chao := _chao
	if _figura is Figura:
		chao = _figura.chao if _figura.chao.is_valid() else _figura.pes.chao
	var y: float = chao.call(p.x, p.z) if chao.is_valid() else p.y
	var alto := clampf((p.y - y) / 2.5, 0.0, 1.0)
	var n: Vector3 = normal.call(p.x, p.z) if normal.is_valid() else Vector3.UP
	var x := Vector3.RIGHT.slide(n).normalized()
	global_transform = Transform3D(Basis(x, n, x.cross(n)).scaled(Vector3.ONE * (1.0 + alto)), Vector3(p.x, y, p.z) + n * 0.035)
	transparency = alto * 0.8
