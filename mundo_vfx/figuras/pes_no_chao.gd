class_name PesNoChao
extends SkeletonModifier3D
## Assenta cada pé no relevo: baixa a anca para o pé mais fundo e dobra os joelhos (IK de dois ossos).

## func(x, z) -> float
var chao := Callable()
## 0 = desligado, 1 = cheio. Desça no ar, a rolar ou morto.
var peso := 1.0
var ossos: Array = []
var _anca := -1
var _desce := 0.0
var _pe: Array[float] = [0.0, 0.0]
var _ult := 0


func _enter_tree() -> void:
	var s := get_skeleton()
	if s == null or not ossos.is_empty():
		return
	_anca = s.find_bone("pelvis")
	for l: String in ["l", "r"]:
		ossos.append([s.find_bone("thigh_" + l), s.find_bone("calf_" + l), s.find_bone("foot_" + l)])


func _process_modification() -> void:
	var s := get_skeleton()
	if s == null or not chao.is_valid() or peso < 0.01:
		return
	var agora := Time.get_ticks_msec()
	var k := 1.0 - exp(-14.0 * clampf((agora - _ult) * 0.001, 0.0, 0.1))
	_ult = agora
	var g := s.global_transform
	var esc := g.basis.get_scale().y
	var base := g.origin.y
	var fundo := 0.0
	for i in 2:
		var p := g * s.get_bone_global_pose(ossos[i][2]).origin
		var d := clampf((float(chao.call(p.x, p.z)) - base) / esc, -0.38, 0.42) * peso
		_pe[i] = lerpf(_pe[i], d, k)
		fundo = minf(fundo, _pe[i])
	_desce = lerpf(_desce, fundo, k)
	var a := s.get_bone_global_pose(_anca)
	a.origin.y += _desce
	s.set_bone_global_pose(_anca, a)
	for i in 2:
		var sobe := _pe[i] - _desce
		if absf(sobe) > 0.004:
			_dobra(s, ossos[i], sobe)


func _dobra(s: Skeleton3D, o: Array, sobe: float) -> void:
	var a := s.get_bone_global_pose(o[0])
	var b := s.get_bone_global_pose(o[1])
	var c := s.get_bone_global_pose(o[2])
	var alvo := c.origin + Vector3(0, sobe, 0)
	var l1 := a.origin.distance_to(b.origin)
	var l2 := b.origin.distance_to(c.origin)
	var v := alvo - a.origin
	var d := clampf(v.length(), 0.12, l1 + l2 - 0.002)
	var dir := v.normalized()
	# o joelho fica no plano em que já estava
	var j := (b.origin - a.origin)
	var lado := j - dir * j.dot(dir)
	if lado.length() < 0.002:
		lado = Vector3(0, 0, 1) - dir * dir.z
	lado = lado.normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var joelho := a.origin + dir * x + lado * sqrt(maxf(l1 * l1 - x * x, 0.0))
	a.basis = Basis(Quaternion((b.origin - a.origin).normalized(), (joelho - a.origin).normalized())) * a.basis
	s.set_bone_global_pose(o[0], a)
	var fim := a.origin + dir * d
	b.basis = Basis(Quaternion((c.origin - b.origin).normalized(), (fim - joelho).normalized())) * b.basis
	b.origin = joelho
	s.set_bone_global_pose(o[1], b)
	c.origin = fim
	s.set_bone_global_pose(o[2], c)
