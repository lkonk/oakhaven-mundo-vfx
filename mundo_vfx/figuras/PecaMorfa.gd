class_name PecaMorfa
extends RefCounted
## Malha de uma arma com uma forma a mais (blend shape): o cabo estica e a cabeça cresce.
## Faz-se uma vez por arma, a partir da peça que existe e dos números de WeaponFormData.

static var _feitas := {}


static func de(malha: Mesh, d: WeaponFormData) -> ArrayMesh:
	if _feitas.has(malha):
		return _feitas[malha]
	var n := ArrayMesh.new()
	n.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	n.add_blend_shape(&"forma")
	for s in malha.get_surface_count():
		var a := malha.surface_get_arrays(s)
		var f := []
		f.resize(Mesh.ARRAY_MAX)
		var v: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		for i in v.size():
			v[i] = muda(v[i], d)
		f[Mesh.ARRAY_VERTEX] = v
		f[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
		if a[Mesh.ARRAY_TANGENT] != null:
			f[Mesh.ARRAY_TANGENT] = a[Mesh.ARRAY_TANGENT]
		n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [f])
		n.surface_set_material(s, malha.surface_get_material(s))
	n.set_meta(&"ponta", malha.get_aabb().end.y)
	n.custom_aabb = AABB(Vector3(-1.2, -2.4, -1.2), Vector3(2.4, 5.4, 2.4))
	_feitas[malha] = n
	return n


static func muda(p: Vector3, d: WeaponFormData) -> Vector3:
	var y := p.y * d.cauda if p.y < 0.0 else minf(p.y, d.pescoco) * d.haste + maxf(p.y - d.pescoco, 0.0) * d.cabeca
	var l := lerpf(1.0, d.largura, smoothstep(d.pescoco - 0.12, d.pescoco + 0.05, p.y))
	return Vector3(p.x * l, y, p.z * lerpf(1.0, l, 0.6))


static func ponta(malha: Mesh, d: WeaponFormData, k: float) -> float:
	var p: float = malha.get_meta(&"ponta", 1.2)
	return lerpf(p, muda(Vector3(0, p, 0), d).y, k)
