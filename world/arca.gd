class_name ArcaCalcada
extends StaticBody3D
## Arca com prémio. Abre-se uma vez por campanha; o que lá está decide-se no jogo.

var id := ""
var premio := {}
var aberta := false
var _tampa: MeshInstance3D
var _brilho: MeshInstance3D


func _init(qual: String, o_que: Dictionary) -> void:
	id = qual
	premio = o_que
	collision_layer = 1
	collision_mask = 0
	ProxyContract.marca(self, ProxyContract.CHAO)
	var c := MeshInstance3D.new()
	c.mesh = PecasCalcada.da("arca")
	add_child(c)
	_tampa = MeshInstance3D.new()
	_tampa.mesh = PecasCalcada.da("tampa")
	_tampa.position = Vector3(0, 0.58, 0.3)
	add_child(_tampa)
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.0, 0.8, 0.6)
	s.shape = b
	s.position.y = 0.4
	add_child(s)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.1
	_brilho = VfxForja.peca(self, q, VfxForja.mat("clarao", {"cor": Color(0.75, 0.5, 0.2)}), Vector3(0, 0.75, 0))
	_brilho.visibility_range_end = 45.0


func abre(depressa := false) -> void:
	aberta = true
	_brilho.visible = false
	if depressa:
		_tampa.rotation.x = 1.75
		return
	var t := create_tween()
	t.tween_property(_tampa, "rotation:x", 1.75, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Ao mudar de partida: a que ainda não se abriu volta a estar fechada.
func fecha() -> void:
	aberta = false
	_brilho.visible = true
	_tampa.rotation.x = 0.0
