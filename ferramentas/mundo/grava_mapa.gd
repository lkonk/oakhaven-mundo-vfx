extends SceneTree
## Grava no jogo o mundo que os programas de ferramentas/mapa/ calcularam: relevo, cartas, rios, plantas, caixas e textos.
## Uso: godot --headless --path . -s ferramentas/mundo/grava_mapa.gd -- PASTA
## Depois: alicerces.gd, beira.gd e uma importação.

const FORA := ["lugares", "regras", "suspensos"]

var de := ""


func _init() -> void:
	de = OS.get_cmdline_user_args()[0]
	if not de.ends_with("/"):
		de += "/"
	_cartas()
	_rios()
	_mundo()
	for n: String in FORA:
		var f := FileAccess.open("res://data/%s.json" % n, FileAccess.WRITE)
		f.store_string(FileAccess.get_file_as_string(de + n + ".json"))
	quit()


func _cartas() -> void:
	for n: String in ["chao", "relva", "rocha", "flor", "masc", "nor"]:
		var i := Image.load_from_file(de + n + ".png")
		i.convert(Image.FORMAT_L8 if n == "masc" else Image.FORMAT_RGBA8)
		i.generate_mipmaps()
		_guarda(ImageTexture.create_from_image(i), "res://world/dados/%s.res" % n)


func _rios() -> void:
	var v := FileAccess.get_file_as_bytes(de + "rios.bin").to_float32_array()
	var o := 0
	for r: Dictionary in _json("rios"):
		var linhas := int(r.n)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var pos := PackedVector3Array()
		var nor := PackedVector3Array()
		var tan := PackedFloat32Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var cor := PackedColorArray()
		for i in linhas * 9:
			pos.append(Vector3(v[o], v[o + 1], v[o + 2]))
			uv.append(Vector2(v[o + 3], v[o + 4]))
			uv2.append(Vector2(v[o + 5], v[o + 6]))
			cor.append(Color(v[o + 7], v[o + 8], v[o + 9], v[o + 10]))
			nor.append(Vector3.UP)
			tan.append_array([1.0, 0.0, 0.0, 1.0])
			o += 11
		var ix := PackedInt32Array()
		for l in linhas - 1:
			for c in 8:
				var q := l * 9 + c
				ix.append_array([q, q + 9, q + 1, q + 1, q + 9, q + 10])
		a[Mesh.ARRAY_VERTEX] = pos
		a[Mesh.ARRAY_NORMAL] = nor
		a[Mesh.ARRAY_TANGENT] = tan
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_COLOR] = cor
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_guarda(m, ObrasMundo.PASTA + str(r.nome) + ".res")


func _mundo() -> void:
	var d := DadosMundo.new()
	d.alt = _bytes("alt").to_float32_array()
	d.via = _bytes("via")
	d.bio = _bytes("bio")
	d.flora = _bytes("flora")
	d.flora_em = _bytes("flora_em").to_int32_array()
	d.caixas = _bytes("caixas").to_float32_array()
	d.caixas_em = _bytes("caixas_em").to_int32_array()
	d.mundo = _json("mundo")
	var p: Dictionary = _json("pecas")
	d.mundo.luzes.tochas.append_array(p.luzes)
	for q: Dictionary in p.pecas:
		var c: Array = q.c
		d.pecas.append({"nome": q.nome, "o": Vector3(q.o[0], q.o[1], q.o[2]), "ate": float(q.ate), "g": int(q.g), "meio": bool(q.meio), "longe": bool(q.longe),
			"caixa": AABB(Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5]))})
	for r: Dictionary in p.rios:
		d.rios.append({"nome": r.nome, "o": Vector3(r.o[0], r.o[1], r.o[2]), "raio": float(r.raio), "tipo": r.tipo})
	_guarda(d, "res://world/dados/mundo.res")
	print("mundo: ", d.pecas.size(), " construções, ", d.flora.size() / 12, " plantas, ", d.caixas.size() / 7, " caixas, ", d.rios.size(), " águas")


func _bytes(n: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(de + n + ".bin")


func _json(n: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(de + n + ".json"))


func _guarda(r: Resource, c: String) -> void:
	var e := ResourceSaver.save(r, c, ResourceSaver.FLAG_COMPRESS)
	if e != OK:
		printerr(c, " ", error_string(e))
