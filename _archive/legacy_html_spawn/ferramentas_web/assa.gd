extends SceneTree
## assa.gd: transforma os blocos de converte.py em malhas do Godot.
## Uso: godot --headless -s ferramentas/web/assa.gd -- PRE [parte] [de]   (parte/de: para correr em paralelo)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var pre := a[0]
	var parte := int(a[1]) if a.size() > 1 else 0
	var de := int(a[2]) if a.size() > 2 else 1
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pre + "/malhas.json"))
	var f := FileAccess.open(pre + "/malhas.bin", FileAccess.READ)
	DirAccess.make_dir_recursive_absolute("res://world/obras")
	var l: Array = d.pecas
	for i in l.size():
		if i % de != parte:
			continue
		var p: Dictionary = l[i]
		for q in ["perto", "meio", "longe"]:
			if p.has(q):
				ResourceSaver.save(_malha(f, p[q]), "res://world/obras/%s_%s.res" % [p.nome, q[0]], ResourceSaver.FLAG_COMPRESS)
	quit()


func _malha(f: FileAccess, l: Array) -> ArrayMesh:
	var v: Array = []
	for i in range(0, l.size(), 2):
		f.seek(int(l[i]))
		v.append(bytes_to_var(f.get_buffer(int(l[i + 1]))))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v[0]
	a[Mesh.ARRAY_NORMAL] = v[1]
	a[Mesh.ARRAY_COLOR] = v[2]
	a[Mesh.ARRAY_TEX_UV] = v[3]
	a[Mesh.ARRAY_INDEX] = v[4]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return m
