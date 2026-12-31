class_name CarvalhoRei
extends Node3D
## O Carvalho-Rei: um tronco de vinte metros de largo com um castelo na forquilha e a copa por cima de tudo.
## O castelo é uma construção do mundo; aqui cresce a árvore que o segura. A copa são bordos do próprio bosque.

const ONDE := Vector2(1348.0, 2242.0)
const CASTELO := 102.33 ## altura a que assentam as torres
const CASCA := Color(0.46, 0.35, 0.28)
const LONGE := 2400.0
const PERTO := 210.0
const SOBE := 48.73 ## quanto a colina levanta tudo o resto
## Pernadas: ângulo, distância e altura da ponta, grossura no arranque.
const PERNADAS := [[0.35, 25.0, 74.0, 2.7], [1.15, 29.0, 66.0, 2.9], [1.95, 24.0, 78.0, 2.5], [2.75, 28.0, 68.0, 2.8], [3.55, 25.0, 76.0, 2.6], [4.3, 30.0, 65.0, 3.0], [5.05, 24.0, 79.0, 2.5], [5.8, 28.0, 69.0, 2.8]]

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _ix := PackedInt32Array()
var _copas: Array[Transform3D] = []


func ergue(mapa: MapaMundo, flora: FloraMundo) -> void:
	name = "CarvalhoRei"
	var s := RandomNumberGenerator.new()
	s.seed = 41
	var y := mapa.chao(ONDE.x, ONDE.y)
	var o := Vector3(ONDE.x, 0, ONDE.y)
	# tronco: raiz larga, cintura, e a forquilha a abrir-se por baixo do castelo
	_ramo([o + Vector3(0, y - 5, 0), o + Vector3(0.3, y + 3, 0), o + Vector3(0, y + 12, 0.4), o + Vector3(-0.4, y + 20, 0), o + Vector3(0, CASTELO - 3.0, 0), o + Vector3(0, CASTELO + 1.2, 0)], [12.6, 10.4, 7.8, 7.6, 9.4, 11.2], 28, 0.10)
	_tampa(o + Vector3(0, CASTELO + 1.0, 0), 10.6)
	for i in 11:
		var a := i * TAU / 11.0 + s.randf_range(-0.16, 0.16)
		if absf(angle_difference(a, -PI * 0.5)) < 0.34: # a porta fica virada a nascente, livre de raízes
			continue
		var d := Vector3(sin(a), 0, cos(a))
		var l := s.randf_range(15.0, 23.0)
		var p: Array[Vector3] = []
		for q: Array in [[6.0, 6.5], [10.5, 2.6], [(10.5 + l) * 0.5, 0.9], [l, -1.8]]:
			var w: Vector3 = o + d.rotated(Vector3.UP, (float(q[0]) - 6.0) * 0.012 * (1 if i % 2 else -1)) * float(q[0])
			p.append(Vector3(w.x, mapa.chao(w.x, w.z) + float(q[1]) if float(q[0]) > 7.0 else y + float(q[1]), w.z))
		_ramo(p, [3.2, 2.2, 1.3, 0.5], 9, 0.08)
	for q: Array in PERNADAS:
		var d := Vector3(sin(q[0]), 0, cos(q[0]))
		var lado := d.cross(Vector3.UP) * s.randf_range(-3.0, 3.0)
		var ponta: Vector3 = o + d * float(q[1]) + Vector3(0, SOBE + float(q[2]), 0)
		var p: Array[Vector3] = [o + d * 6.0 + Vector3(0, CASTELO - 9.0, 0), o + d * 13.5 + Vector3(0, CASTELO - 1.0, 0), o + d * 19.0 + lado + Vector3(0, lerpf(CASTELO, SOBE + float(q[2]), 0.42), 0), ponta]
		_ramo(p, [q[3] * 1.25, q[3], q[3] * 0.72, q[3] * 0.4], 12, 0.07)
		_copa(ponta - Vector3(0, 3.0, 0), d, s.randf_range(2.2, 2.6), s)
		_copa(p[2] - Vector3(0, 1.0, 0) + d * 2.0, d, s.randf_range(1.6, 1.9), s)
		# um galho para fora e outro por cima do castelo
		var fora := p[2] + d.rotated(Vector3.UP, 0.5) * 13.0 + Vector3(0, 2.5, 0)
		_ramo([p[2], p[2].lerp(fora, 0.5) + Vector3(0, 1.6, 0), fora], [q[3] * 0.6, q[3] * 0.42, q[3] * 0.24], 8, 0.05)
		_copa(fora - Vector3(0, 2.0, 0), d, s.randf_range(1.7, 2.0), s)
		var dentro := ponta.lerp(o + Vector3(0, SOBE + float(q[2]) + 12.0, 0), 0.5)
		_ramo([ponta - d * 1.0 - Vector3(0, 2.0, 0), dentro], [q[3] * 0.45, q[3] * 0.25], 7, 0.04)
		_copa(dentro - Vector3(0, 2.0, 0), d * 0.3, s.randf_range(1.8, 2.2), s)
	_poe(flora)


## Um tubo ao longo destes pontos, com sulcos de casca.
func _ramo(p: Array, r: Array, lados: int, sulco: float) -> void:
	var passos := 5
	var aneis := (p.size() - 1) * passos + 1
	var de := _v.size()
	var x := Vector3.RIGHT
	for a in aneis:
		var t := float(a) / passos
		var i := mini(int(t), p.size() - 2)
		var f := t - i
		var p0: Vector3 = p[maxi(i - 1, 0)]
		var p1: Vector3 = p[i]
		var p2: Vector3 = p[i + 1]
		var p3: Vector3 = p[mini(i + 2, p.size() - 1)]
		var c := p1.cubic_interpolate(p2, p0, p3, f)
		var d := (p1.cubic_interpolate(p2, p0, p3, minf(f + 0.02, 1.0)) - p1.cubic_interpolate(p2, p0, p3, maxf(f - 0.02, 0.0))).normalized()
		x = (x - d * x.dot(d)).normalized()
		var z := d.cross(x)
		var raio := lerpf(r[i], r[i + 1], f)
		for k in lados + 1:
			var g := TAU * k / lados
			var u := x * cos(g) + z * sin(g)
			var rego := sin(g * floorf(lados / 3.0) + t * 0.9) * 0.6 + sin(g * floorf(lados / 2.0) - t * 1.7) * 0.4
			_v.append(c + u * raio * (1.0 + sulco * rego))
			_n.append((u + (x * -sin(g) + z * cos(g)) * -cos(g * floorf(lados / 3.0) + t * 0.9) * sulco * 3.0).normalized())
			var tom := 0.86 + 0.24 * rego
			_c.append(Color(CASCA.r * tom, CASCA.g * tom, CASCA.b * tom, 0.0))
	for a in aneis - 1:
		for k in lados:
			var o := de + a * (lados + 1) + k
			_ix.append_array([o, o + 1, o + lados + 1, o + 1, o + lados + 2, o + lados + 1])


func _tampa(c: Vector3, r: float) -> void:
	var o := _v.size()
	_v.append(c)
	_n.append(Vector3.UP)
	_c.append(Color(CASCA.r * 0.8, CASCA.g * 0.9, CASCA.b * 0.6, 0.0))
	for k in 25:
		_v.append(c + Vector3(cos(TAU * k / 24.0), 0, sin(TAU * k / 24.0)) * r)
		_n.append(Vector3.UP)
		_c.append(_c[o])
	for k in 24:
		_ix.append_array([o, o + k + 1, o + k + 2])


func _copa(p: Vector3, d: Vector3, e: float, s: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, s.randf() * TAU)
	var eixo := Vector3.UP.cross(d)
	if eixo.length_squared() > 0.01:
		b = Basis(eixo.normalized(), s.randf_range(0.18, 0.42)) * b
	_copas.append(Transform3D(b.scaled(Vector3(e, e * s.randf_range(0.8, 0.95), e)), p))


func _poe(flora: FloraMundo) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	var uv := PackedVector2Array()
	uv.resize(_v.size())
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = _ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var n := MeshInstance3D.new()
	n.name = "Tronco"
	n.mesh = m
	n.material_override = flora.material_a_parte("rei_tronco", 0.0, LONGE, 0.0)
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(n)
	for q in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = load("res://world/flora/bordo_%s.res" % "pm"[q])
		mm.instance_count = _copas.size()
		for i in _copas.size():
			mm.set_instance_transform(i, _copas[i])
		var c := MultiMeshInstance3D.new()
		c.name = ["CopaPerto", "CopaLonge"][q]
		c.multimesh = mm
		c.material_override = flora.material_a_parte("rei_copa%d" % q, [0.0, PERTO][q], [PERTO, LONGE][q], 0.0015)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if q == 0:
			c.visibility_range_end = PERTO + 60.0
		add_child(c)
