extends SceneTree
## Tira a grade do portão das construções fundidas e guarda-a à parte (world/obras/grade.res), para poder subir e descer.
## Uso: godot --headless --path . -s ferramentas/web/tira_grade.gd   (depois de assa.gd)

const CAIXA := AABB(Vector3(-2.62, -0.25, -0.72), Vector3(5.24, 4.5, 0.36))


func _init() -> void:
	var d: DadosMundo = load("res://world/dados/mundo.res")
	for q: Dictionary in d.pecas:
		if not String(q.nome).begins_with("f"):
			continue
		var c: AABB = q.caixa
		c.position += q.o
		if not c.intersects(CAIXA):
			continue
		for s: String in ["p", "m", "l"]:
			var f := "res://world/obras/%s_%s.res" % [q.nome, s]
			if ResourceLoader.exists(f):
				_corta(f, q.o, s == "p")
	# a caixa de colisão que ficava no vão: quem trava agora é a grade que se mexe
	var cx := d.caixas
	for i in range(0, cx.size(), 7):
		if cx[i] < -2.0 and cx[i + 1] > 2.0 and cx[i + 1] < 3.0 and absf(cx[i + 4] + 0.8) < 0.02 and absf(cx[i + 5] + 0.3) < 0.02:
			cx[i + 2] = -60.0
			cx[i + 3] = -59.0
			print("caixa fora ", i / 7)
	d.caixas = cx
	ResourceSaver.save(d, "res://world/dados/mundo.res", ResourceSaver.FLAG_COMPRESS)
	quit()


func _corta(f: String, o: Vector3, guarda: bool) -> void:
	var m: ArrayMesh = load(f)
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var fica := PackedInt32Array()
	var sai := PackedInt32Array()
	for t in range(0, i.size(), 3):
		var tudo := true
		for k in 3:
			tudo = tudo and CAIXA.has_point(v[i[t + k]] + o)
		var l := sai if tudo else fica
		l.append_array(i.slice(t, t + 3))
		if tudo:
			sai = l
		else:
			fica = l
	print(f, " tira ", sai.size() / 3, " de ", i.size() / 3)
	if sai.is_empty():
		return
	var fmt := m.surface_get_format(0)
	if guarda:
		var g := a.duplicate(true)
		var vv := v.duplicate()
		for k in vv.size():
			vv[k] += o + Vector3(0, 0, 0.55)
		g[Mesh.ARRAY_VERTEX] = vv
		g[Mesh.ARRAY_INDEX] = sai
		ResourceSaver.save(_limpa(g, fmt), "res://world/obras/grade.res", ResourceSaver.FLAG_COMPRESS)
	a[Mesh.ARRAY_INDEX] = fica
	var n := ArrayMesh.new()
	n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fmt)
	n.custom_aabb = m.custom_aabb
	ResourceSaver.save(n, f, ResourceSaver.FLAG_COMPRESS)


## Só os vértices usados.
func _limpa(a: Array, fmt: int) -> ArrayMesh:
	var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var novo := {}
	var ordem := PackedInt32Array()
	for k in i.size():
		if not novo.has(i[k]):
			novo[i[k]] = ordem.size()
			ordem.append(i[k])
		i[k] = novo[i[k]]
	a[Mesh.ARRAY_INDEX] = i
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	for c in Mesh.ARRAY_MAX:
		if a[c] == null or c == Mesh.ARRAY_INDEX:
			continue
		var velho: Variant = a[c]
		var passo: int = velho.size() / n
		var l: Variant = velho.duplicate()
		l.resize(ordem.size() * passo)
		for k in ordem.size():
			for p in passo:
				l[k * passo + p] = velho[ordem[k] * passo + p]
		a[c] = l
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fmt)
	return m
