extends SceneTree
## Escreve no alfa da cor das crinas e do rabo quanto o vento leva cada ponto: 1 na raiz, 0 na ponta.
## Correr depois de assa_bichos: godot --headless --path . -s ferramentas/crinas_ao_vento.gd

func _init() -> void:
	for q: String in ["cavalo"]:
		var onde := "res://entities/bichos/%s.res" % q
		var d := load(onde)
		for k in d.malhas.size():
			d.malhas[k] = _penteia(d.malhas[k])
		print(q, " ", ResourceSaver.save(d, onde, ResourceSaver.FLAG_COMPRESS))
	quit()


func _penteia(m: ArrayMesh) -> ArrayMesh:
	var novo := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		if s == 1:
			a[Mesh.ARRAY_COLOR] = _pesos(a)
		novo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_format(s) & ~0x3ffff)
		novo.surface_set_material(s, m.surface_get_material(s))
	return novo


## Cada madeixa é uma ilha da malha. A raiz é o ponto mais alto.
func _pesos(a: Array) -> PackedColorArray:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var pai := PackedInt32Array()
	for i in v.size():
		pai.append(i)
	for t in ix.size():
		if t % 3:
			var x := _raiz(pai, ix[t])
			pai[x] = _raiz(pai, ix[t - t % 3])
	var topo := {}
	for i in v.size():
		var r := _raiz(pai, i)
		if not topo.has(r) or v[i].y > topo[r].y:
			topo[r] = v[i]
	for i in v.size():
		c[i].a = 1.0 - clampf(topo[_raiz(pai, i)].distance_to(v[i]) / 0.55, 0.0, 1.0)
	return c


func _raiz(pai: PackedInt32Array, i: int) -> int:
	while pai[i] != i:
		pai[i] = pai[pai[i]]
		i = pai[i]
	return i
