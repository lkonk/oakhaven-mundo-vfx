class_name CapaTecido
extends MeshInstance3D
## Capa de pano verdadeira: grelha de pontos com inércia, vento e choque contra o corpo.

const NX := 8
const NY := 10
@export var cor := Color(0.1, 0.1, 0.12)
@export var comprimento := 1.12
@export var vento := Vector3(0.9, 0.0, 0.42)

var _dono: Figura
var _p := PackedVector3Array()
var _a := PackedVector3Array()
var _uv := PackedVector2Array()
var _ind := PackedInt32Array()
var _malha := ArrayMesh.new()
var _ombro := [0, 0, 0]
var _t := 0.0
var _seg_x := 0.0
var _seg_y := 0.0
var _antes := Vector3.ZERO # onde estava o meio dos ombros no quadro anterior

## Folga máxima do pano entre dois pontos. A capa nunca fica mais comprida do que isto.
const ESTICA := 1.03
## Salto dos ombros num só quadro, em metros, a partir do qual a capa se pendura de novo.
const SALTO := 2.0
## Parte do andamento que a capa acompanha logo; o resto é o ar a puxá-la para trás.
const LEVA := 0.86


func prende(f: Figura) -> void:
	_dono = f
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _malha
	var m := ShaderMaterial.new()
	m.shader = preload("res://mundo_vfx/shaders/capa.gdshader")
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("ruido", preload("res://mundo_vfx/texturas/ruido.png"))
	m.set_shader_parameter("noise_texture", TracoFigura.RUIDO)
	material_override = m
	var s := f.esqueleto
	_ombro = [s.find_bone("upperarm_l"), s.find_bone("upperarm_r"), s.find_bone("spine_03"), s.find_bone("pelvis"), s.find_bone("calf_l"), s.find_bone("calf_r")]
	for j in NY + 1:
		for i in NX + 1:
			_uv.append(Vector2(float(i) / NX, float(j) / NY))
	for j in NY:
		for i in NX:
			var q := j * (NX + 1) + i
			_ind.append_array([q, q + 1, q + NX + 1, q + 1, q + NX + 2, q + NX + 1])
	_p.resize(_uv.size())
	_a.resize(_uv.size())


## Volta a pendurar a capa (depois de um teleporte).
func arruma() -> void:
	_t = 0.0


func _ancora(i: int) -> Vector3:
	var s := _dono.esqueleto
	var g := s.global_transform
	var e := g * s.get_bone_global_pose(_ombro[0]).origin
	var d := g * s.get_bone_global_pose(_ombro[1]).origin
	var peito := (g.basis * s.get_bone_global_pose(_ombro[2]).basis).orthonormalized()
	var tras := -(e - d).cross(peito.y).normalized()
	if tras.dot(_dono.global_basis.z) < 0.0:
		tras = -tras
	var k := (float(i) / NX - 0.5)
	var esc := _dono.scale.x
	var meio := (e + d) * 0.5
	return meio + (e - d) * k * 0.95 + (tras * (0.115 + 0.055 * (1.0 - 4.0 * k * k)) + Vector3.UP * (0.055 + 0.03 * (1.0 - 4.0 * k * k))) * esc


func _process(delta: float) -> void:
	if _dono == null or not visible or not _dono.is_visible_in_tree():
		return
	var h := minf(delta, 0.033)
	var esc := _dono.scale.x
	var frente := -_dono.global_basis.z.normalized()
	var ombros := (_ancora(0) + _ancora(NX)) * 0.5
	var andou := ombros - _antes
	_antes = ombros
	if andou.length() > SALTO:
		_t = 0.0
	if _t == 0.0:
		andou = Vector3.ZERO
		for j in NY + 1:
			for i in NX + 1:
				var q := _ancora(i) - frente * j * 0.03 + Vector3.DOWN * j * comprimento * esc / NY
				_p[j * (NX + 1) + i] = q
				_a[j * (NX + 1) + i] = q
		_seg_x = _ancora(0).distance_to(_ancora(NX)) / NX * 1.12
		_seg_y = comprimento * esc / NY
	_t += h
	var rajada := vento * (0.7 + 0.6 * sin(_t * 1.7) + 0.35 * sin(_t * 4.3 + 1.0))
	var w := NX + 1
	var amort := exp(-2.6 * h)
	# a galope os ombros andam meio metro por quadro: o pano vai com eles e só o resto fica para trás
	var leva := andou * LEVA
	for k in range(w, _p.size()):
		_p[k] += leva
		_a[k] += leva
		var v := (_p[k] - _a[k]) * amort
		_a[k] = _p[k]
		_p[k] += v + (Vector3(0, -9.0, 0) + rajada * (1.0 + 0.6 * sin(_t * 6.0 + k * 0.7))) * h * h
	for i in w:
		_p[i] = _ancora(i)
	# corpo: cápsula do tronco e pernas
	var s := _dono.esqueleto
	var g := s.global_transform
	var alto := g * s.get_bone_global_pose(_ombro[2]).origin
	var baixo := (g * s.get_bone_global_pose(_ombro[4]).origin + g * s.get_bone_global_pose(_ombro[5]).origin) * 0.5
	var eixo := baixo - alto
	var comp := eixo.length_squared()
	var r := 0.19 * esc
	for it in 3:
		for j in range(1, NY + 1):
			for i in w:
				var k := j * w + i
				var d := _p[k] - _p[k - w]
				var l := d.length()
				var c := d * ((l - _seg_y) / maxf(l, 0.001))
				if j == 1:
					_p[k] -= c
				else:
					_p[k] -= c * 0.5
					_p[k - w] += c * 0.5
				if i > 0:
					d = _p[k] - _p[k - 1]
					l = d.length()
					c = d * ((l - _seg_x * (1.0 + j * 0.045)) / maxf(l, 0.001)) * 0.5
					_p[k] -= c
					_p[k - 1] += c
	for k in range(w, _p.size()):
		var q := _p[k] - alto
		var f := clampf(q.dot(eixo) / maxf(comp, 0.01), 0.0, 1.0)
		var fora := q - eixo * f
		var l := fora.length()
		if l < r:
			_p[k] += fora * ((r - l) / maxf(l, 0.001))
		# nunca passa para a frente do corpo
		var n := (_p[k] - alto - eixo * f).dot(frente)
		if n > -0.04:
			_p[k] -= frente * (n + 0.04) * 0.5
	if _dono.chao.is_valid():
		for i in w:
			var k := NY * w + i
			_p[k].y = maxf(_p[k].y, float(_dono.chao.call(_p[k].x, _p[k].z)) + 0.04)
	# por fim o pano não estica: de cima para baixo, cada ponto fica preso ao de cima
	var teto := _seg_y * ESTICA
	for k in range(w, _p.size()):
		var d := _p[k] - _p[k - w]
		var l := d.length()
		if l > teto:
			_p[k] = _p[k - w] + d * (teto / l)
	_desenha()


func _desenha() -> void:
	var n := PackedVector3Array()
	n.resize(_p.size())
	var w := NX + 1
	for j in NY + 1:
		for i in w:
			var a := _p[j * w + mini(i + 1, NX)] - _p[j * w + maxi(i - 1, 0)]
			var b := _p[mini(j + 1, NY) * w + i] - _p[maxi(j - 1, 0) * w + i]
			n[j * w + i] = b.cross(a).normalized()
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = _p
	d[Mesh.ARRAY_NORMAL] = n
	d[Mesh.ARRAY_TEX_UV] = _uv
	d[Mesh.ARRAY_INDEX] = _ind
	_malha.clear_surfaces()
	_malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
