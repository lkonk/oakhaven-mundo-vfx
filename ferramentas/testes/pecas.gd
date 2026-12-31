extends SceneTree
## As peças feitas por código têm as faces viradas para fora? Uma peça do avesso vê-se por dentro.
##   godot --headless --path . -s ferramentas/testes/pecas.gd
func _init() -> void: _vai.call_deferred()
func _vai() -> void:
	var P = load("res://world/pecas.gd"); var Q = load("res://quest/objetos_quest.gd"); var mal := 0; var n := 0
	var lista := {}
	for m in P.get_script_method_list():
		if m.name.begins_with("_") and m.args.is_empty() and m.return.class_name == "ArrayMesh": lista[m.name] = P.call(m.name)
	var re := RegEx.create_from_string('(?m)^\\t\\t"(\\w+)"(?:, "(\\w+)")*:')
	for m in re.search_all(Q.source_code): lista["quest " + m.get_string(1)] = Q.da(m.get_string(1))
	for nome in lista:
		var q := _avesso(lista[nome]); n += 1
		if q > 0: mal += 1; print("DO AVESSO ", nome, " ", q)
	print("PECAS ", n, " do avesso ", mal)
	quit(1 if mal else 0)
## Volume com sinal de cada pedaço solto.
func _avesso(a: ArrayMesh) -> int:
	var mau := 0
	for k in a.get_surface_count():
		var r := a.surface_get_arrays(k); var v: PackedVector3Array = r[Mesh.ARRAY_VERTEX]
		if r[Mesh.ARRAY_INDEX]:
			var w := PackedVector3Array()
			for i in r[Mesh.ARRAY_INDEX]: w.append(v[i])
			v = w
		var il: PackedInt32Array = load("res://world/alvenaria_calcada.gd").ilhas(v); var c := {}; var nt := {}; var vol := {}; var area := {}
		for t in il.size():
			c[il[t]] = c.get(il[t], Vector3.ZERO) + (v[t * 3] + v[t * 3 + 1] + v[t * 3 + 2]) / 3.0; nt[il[t]] = nt.get(il[t], 0) + 1
		for t in il.size():
			var g := (v[t * 3 + 2] - v[t * 3]).cross(v[t * 3 + 1] - v[t * 3])
			vol[il[t]] = vol.get(il[t], 0.0) + g.dot(v[t * 3] - c[il[t]] / nt[il[t]]); area[il[t]] = area.get(il[t], 0.0) + g.length()
		for q in vol:
			if vol[q] < -0.02 * pow(area[q], 1.5): mau += 1
	return mau
