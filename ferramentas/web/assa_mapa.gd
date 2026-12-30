extends SceneTree
## assa_mapa.gd: passa os blocos de converte_mapa.py e converte.py para recursos do Godot.
## Uso: godot --headless -s ferramentas/web/assa_mapa.gd -- PRE SAI [so: mapa|cores|rios|flora]

const ONDE := "res://world/dados/"
var _f: FileAccess
var _m: Dictionary


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var so: String = a[2] if a.size() > 2 else ""
	for d in ["dados", "obras", "flora"]:
		DirAccess.make_dir_recursive_absolute("res://world/" + d)
	_m = JSON.parse_string(FileAccess.get_file_as_string(a[0] + "/mapa.json"))
	_f = FileAccess.open(a[0] + "/mapa.bin", FileAccess.READ)
	if so in ["", "rios", "mapa"]:
		_mapa(a[0], so != "mapa")
	if so in ["", "cores"]:
		_cores(a[0])
	if so in ["", "flora"]:
		_flora(a[1])
	quit()


func _bloco(n: String) -> PackedByteArray:
	var b: Dictionary = _m.blocos[n]
	_f.seek(int(b.em))
	return _f.get_buffer(int(b.n))


func _mapa(pre: String, rios: bool) -> void:
	var d := DadosMundo.new()
	d.alt = _bloco("alt").to_float32_array()
	d.via = _bloco("via")
	d.bio = _bloco("bio")
	d.flora = _bloco("flora")
	d.flora_em = _bloco("flora_em").to_int32_array()
	d.caixas = _bloco("caixas").to_float32_array()
	d.caixas_em = _bloco("caixas_em").to_int32_array()
	d.mundo = JSON.parse_string(FileAccess.get_file_as_string(pre + "/mundo.json"))
	var l: Array = JSON.parse_string(FileAccess.get_file_as_string(pre + "/malhas.json")).pecas
	for p: Dictionary in l:
		var c := load("res://world/obras/%s_p.res" % p.nome) as ArrayMesh
		d.pecas.append({"nome": p.nome, "o": Vector3(p.o[0], 0, p.o[2]), "ate": float(p.longe_m), "caixa": c.get_aabb(), "meio": p.has("meio"), "longe": p.has("longe"), "liso": p.get("liso", false)})
	for i in _m.rios.size():
		var r: Dictionary = _m.rios[i]
		if rios:
			var v: Array = []
			for k in range(0, r.em.size(), 2):
				_f.seek(int(r.em[k]))
				v.append(bytes_to_var(_f.get_buffer(int(r.em[k + 1]))))
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = v[0]
			a[Mesh.ARRAY_NORMAL] = v[1]
			a[Mesh.ARRAY_COLOR] = v[2]
			a[Mesh.ARRAY_TEX_UV] = v[3]
			a[Mesh.ARRAY_TEX_UV2] = v[4]
			a[Mesh.ARRAY_INDEX] = v[5]
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			ResourceSaver.save(m, "res://world/obras/r%03d.res" % i, ResourceSaver.FLAG_COMPRESS)
		d.rios.append({"nome": "r%03d" % i, "o": Vector3(r.o[0], 0, r.o[2]), "raio": float(r.raio), "tipo": r.tipo})
	print("mundo ", ResourceSaver.save(d, ONDE + "mundo.res", ResourceSaver.FLAG_COMPRESS))


func _cores(pre: String) -> void:
	for n in ["relva", "chao", "rocha", "flor", "nor", "masc"]:
		var b: Dictionary = _m.blocos[n]
		var i := Image.create_from_data(int(b.w), int(b.h), false, Image.FORMAT_RGBA8 if b.f == "RGBA8" else Image.FORMAT_L8, _bloco(n))
		i.generate_mipmaps()
		ResourceSaver.save(ImageTexture.create_from_image(i), ONDE + n + ".res", ResourceSaver.FLAG_COMPRESS)
	var mp := Image.load_from_file(pre + "/mapa.png")
	mp.save_webp("res://ui/mapa_mundo.webp", true, 0.9)


func _flora(sai: String) -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sai + "/flora.json"))
	for t: String in j.tipos:
		for q in 2:
			var g: Dictionary = j.G[t][q]
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var c := PackedColorArray()
			var u := PackedVector2Array()
			for i in range(0, g.p.size(), 3):
				v.append(Vector3(g.p[i], g.p[i + 1], g.p[i + 2]))
				n.append(Vector3(g.n[i], g.n[i + 1], g.n[i + 2]).normalized())
				var k: float = g.k[i / 3] if g.k else 0.0
				c.append(Color(pow(g.c[i], 1 / 2.2), pow(g.c[i + 1], 1 / 2.2), pow(g.c[i + 2], 1 / 2.2), k))
				u.append(Vector2(g.u[i / 3 * 2], g.u[i / 3 * 2 + 1]) if g.u else Vector2.ZERO)
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_NORMAL] = n
			a[Mesh.ARRAY_COLOR] = c
			a[Mesh.ARRAY_TEX_UV] = u
			var x := PackedInt32Array()
			if g.i:
				x = PackedInt32Array(g.i)
			else:
				x = PackedInt32Array(range(v.size()))
			for i in range(0, x.size(), 3):
				var s := x[i]
				x[i] = x[i + 2]
				x[i + 2] = s
			a[Mesh.ARRAY_INDEX] = x
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			ResourceSaver.save(m, "res://world/flora/%s_%s.res" % [t, "pm"[q]], ResourceSaver.FLAG_COMPRESS)
