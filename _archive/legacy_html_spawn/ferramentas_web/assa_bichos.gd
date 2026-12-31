extends SceneTree
## Converte bicho_*.json (de bichos.js) em entities/bichos/*.res. Uso: godot --headless --path . -s ferramentas/web/assa_bichos.gd -- /pasta

const TETO := {"cavalo": 26000, "loba": 22000, "lobo": 11000, "tecedeira": 11000, "draco": 15000, "serpe": 34000}


func _init() -> void:
	var de: String = OS.get_cmdline_user_args()[0]
	for nome: String in TETO:
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/bicho_%s.json" % [de, nome]))
		var d := DadosBicho.new()
		for o: Dictionary in j.ossos:
			d.nomes.append(o.nome)
			d.pais.append(int(o.pai))
			d.posicoes.append(Vector3(o.pos[0], o.pos[1], o.pos[2]))
		var n := d.nomes.size()
		for c: String in j.clipes:
			var q: Dictionary = j.clipes[c]
			var pos := PackedVector3Array()
			var rot := PackedVector4Array()
			for f: Dictionary in q.l:
				pos.append(Vector3(f.p[0], f.p[1], f.p[2]))
				for i in n:
					rot.append(Vector4(f.r[i * 4], f.r[i * 4 + 1], f.r[i * 4 + 2], f.r[i * 4 + 3]).normalized())
			d.clipes[c] = {"dur": float(q.dur), "gira": bool(q.gira), "n": pos.size(), "v": float(q.get("v", 0.0)), "pos": pos, "rot": rot}
		for v: String in j.peles:
			d.malhas.append(_malha(j.peles[v], TETO[nome]))
		if j.has("assento"):
			d.assento = Vector3(j.assento[0], j.assento[1], j.assento[2])
		d.cabeca = int(j.cab)
		d.olhos = [j.olho] if j.olho != null else j.get("olhosFera", [])
		if j.has("brilho"):
			d.cor_olho = Color.hex((int(j.brilho) << 8) | 0xff)
		ResourceSaver.save(d, "res://entities/bichos/%s.res" % nome, ResourceSaver.FLAG_COMPRESS)
		print("T ", nome, " ", n, " ossos ", d.malhas.map(func(m: ArrayMesh) -> int: return m.surface_get_array_index_len(0) / 3 + (m.surface_get_array_index_len(1) / 3 if m.get_surface_count() > 1 else 0)))
	quit()


func _malha(l: Array, teto: int) -> ArrayMesh:
	var im := ImporterMesh.new()
	for q: Dictionary in l:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var np: int = q.P.size() / 3
		var p := PackedVector3Array()
		var nn := PackedVector3Array()
		var c := PackedColorArray()
		var uv := PackedVector2Array()
		for i in np:
			p.append(Vector3(q.P[i * 3], q.P[i * 3 + 1], q.P[i * 3 + 2]))
			nn.append(Vector3(q.N[i * 3], q.N[i * 3 + 1], q.N[i * 3 + 2]).normalized())
			c.append(Color(q.C[i * 3], q.C[i * 3 + 1], q.C[i * 3 + 2]).linear_to_srgb())
			uv.append(Vector2(q.K[i * 2], q.K[i * 2 + 1]))
		var w := PackedFloat32Array(q.W)
		for i in np:
			var s := w[i * 4] + w[i * 4 + 1] + w[i * 4 + 2] + w[i * 4 + 3]
			for e in 4:
				w[i * 4 + e] = w[i * 4 + e] / s if s > 0.0 else float(e == 0)
		var idx := PackedInt32Array(q.I)
		for t in range(0, idx.size(), 3): # o Godot olha as faces ao contrário
			var g := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = g
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_NORMAL] = nn
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_BONES] = PackedInt32Array(q.J)
		a[Mesh.ARRAY_WEIGHTS] = w
		a[Mesh.ARRAY_INDEX] = idx
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(35.0, 60.0, [])
	# a malha de perto já é a versão aliviada; as seguintes ficam para longe
	var r := ArrayMesh.new()
	for s in im.get_surface_count():
		var a := im.get_surface_arrays(s)
		var lim := teto if s == 0 else int(teto * 0.42)
		var lods := {}
		var base: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var achou := base.size() / 3 <= lim
		for k in im.get_surface_lod_count(s):
			var ix := im.get_surface_lod_indices(s, k)
			if not achou:
				base = ix
				achou = ix.size() / 3 <= lim
			else:
				lods[im.get_surface_lod_size(s, k)] = ix
		a = _aperta(a, base, lods)
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
	return r


## Deita fora os vértices que ninguém usa.
func _aperta(a: Array, base: PackedInt32Array, lods: Dictionary) -> Array:
	var novo := {}
	var ordem := PackedInt32Array()
	for t: PackedInt32Array in [base] + lods.values():
		for i in t:
			if not novo.has(i):
				novo[i] = ordem.size()
				ordem.append(i)
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		var de: Variant = a[k]
		var para: Variant = de.duplicate()
		var por := 4 if k in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS] else 1
		para.resize(ordem.size() * por)
		for i in ordem.size():
			for e in por:
				para[i * por + e] = de[ordem[i] * por + e]
		r[k] = para
	var muda := func(t: PackedInt32Array) -> PackedInt32Array:
		var s := PackedInt32Array()
		s.resize(t.size())
		for i in t.size():
			s[i] = novo[t[i]]
		return s
	r[Mesh.ARRAY_INDEX] = muda.call(base)
	for k: float in lods:
		lods[k] = muda.call(lods[k])
	return r
