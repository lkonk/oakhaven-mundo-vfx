class_name RastoLamina
extends MeshInstance3D
## Fita de luz que a lâmina deixa no ar, feita das posições verdadeiras da espada.

const N := 16
@export var cor := Color(0.75, 0.82, 1.0)
var _figura: Figura
var _a := PackedVector3Array()
var _b := PackedVector3Array()
var _i := PackedFloat32Array()
var _ligado := false
var _malha := ArrayMesh.new()
var _mat: ShaderMaterial


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _malha
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://mundo_vfx/shaders/rasto.gdshader")
	_mat.set_shader_parameter("ruido", preload("res://mundo_vfx/texturas/ruido.png"))
	material_override = _mat


func comeca(f: Figura) -> void:
	_figura = f
	_ligado = true
	_a.clear()
	_b.clear()
	_i.clear()
	_mat.set_shader_parameter("cor", cor)


func para() -> void:
	_ligado = false


func quadro(delta: float) -> void:
	for k in _i.size():
		_i[k] += delta
	while not _i.is_empty() and _i[0] > 0.17:
		_i.remove_at(0)
		_a.remove_at(0)
		_b.remove_at(0)
	if _ligado and _figura and _figura.arma:
		var t := _lamina()
		var ponta := _figura.arma.mesh.get_aabb().end.y
		_a.append(t * Vector3(0, ponta * 0.42, 0))
		_b.append(t * Vector3(0, ponta * 0.99, 0))
		_i.append(0.0)
	_malha.clear_surfaces()
	if _a.size() < 3:
		return
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ind := PackedInt32Array()
	var m := (_a.size() - 1) * 3
	for q in m + 1:
		var f := float(q) / 3.0
		var k := mini(int(f), _a.size() - 2)
		var w := f - k
		var p0 := maxi(k - 1, 0)
		var p3 := mini(k + 2, _a.size() - 1)
		v.append(_a[k].cubic_interpolate(_a[k + 1], _a[p0], _a[p3], w))
		v.append(_b[k].cubic_interpolate(_b[k + 1], _b[p0], _b[p3], w))
		var idade := lerpf(_i[k], _i[k + 1], w) / 0.17
		uv.append(Vector2(idade, 0))
		uv.append(Vector2(idade, 1))
		if q > 0:
			var b := q * 2
			ind.append_array([b - 2, b - 1, b, b, b - 1, b + 1])
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = v
	d[Mesh.ARRAY_TEX_UV] = uv
	d[Mesh.ARRAY_INDEX] = ind
	_malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)


func _lamina() -> Transform3D:
	return _figura.arma.global_transform
