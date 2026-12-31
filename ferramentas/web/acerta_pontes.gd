extends SceneTree
## Pontes inclinadas: baixa para debaixo do tabuleiro o enchimento dos arcos que furava o piso, e tira as caixas que travavam.
## Uso: godot --headless --path . -s ferramentas/web/acerta_pontes.gd   (depois de assa.gd e de junta_cidades.gd)

var _pontes: Array = []


func _init() -> void:
	var d: DadosMundo = load("res://world/dados/mundo.res")
	for p: Dictionary in d.mundo.pontes:
		var v := PackedVector3Array()
		var c := AABB(Vector3(p.v[0][0], p.v[0][2], p.v[0][1]), Vector3.ZERO)
		for q: Array in p.v:
			v.append(Vector3(q[0], q[2], q[1]))
			c = c.expand(v[-1])
		_pontes.append({"v": v, "l": float(p.l), "c": c.grow(4.0)})
	var fora := 0
	var cx := d.caixas
	for i in range(0, cx.size(), 7):
		var b := AABB(Vector3(cx[i], cx[i + 2], cx[i + 4]), Vector3(cx[i + 1] - cx[i], cx[i + 3] - cx[i + 2], cx[i + 5] - cx[i + 4]))
		if b.size.y < 5.0 and _trava(b):
			cx[i + 2] = -60.0
			cx[i + 3] = -59.0
			fora += 1
	d.caixas = cx
	print("caixas fora ", fora)
	if fora:
		ResourceSaver.save(d, "res://world/dados/mundo.res", ResourceSaver.FLAG_COMPRESS)
	for q: Dictionary in d.pecas:
		var c: AABB = q.caixa
		c.position += q.o
		if not _pontes.any(func(p: Dictionary) -> bool: return (p.c as AABB).intersects(c)):
			continue
		for s: String in ["p", "m", "l"]:
			var f := "res://world/obras/%s_%s.res" % [q.nome, s]
			if ResourceLoader.exists(f):
				_baixa(f, q.o)
	quit()


## Altura do piso e distância ao eixo no ponto mais perto da ponte.
func _piso(p: Dictionary, x: float, z: float) -> Vector2:
	var r := Vector2(INF, INF)
	var v: PackedVector3Array = p.v
	for i in range(1, v.size()):
		var e := Vector2(v[i].x - v[i - 1].x, v[i].z - v[i - 1].z)
		var q := Vector2(x - v[i - 1].x, z - v[i - 1].z)
		var t := clampf(q.dot(e) / maxf(e.length_squared(), 0.01), 0.0, 1.0)
		var l := (q - e * t).length()
		if l < r.y:
			r = Vector2(lerpf(v[i - 1].y, v[i].y, t), l)
	return r


func _trava(b: AABB) -> bool:
	for p: Dictionary in _pontes:
		if not (p.c as AABB).intersects(b):
			continue
		var v: PackedVector3Array = p.v
		for i in range(1, v.size()):
			for k in 17:
				var q := v[i - 1].lerp(v[i], k / 16.0)
				var d := Vector2(maxf(maxf(b.position.x - q.x, q.x - b.end.x), 0.0), maxf(maxf(b.position.z - q.z, q.z - b.end.z), 0.0)).length()
				if d < float(p.l) - 0.5 and b.position.y < q.y + 2.2 and b.end.y > q.y + 0.05:
					return true
	return false


func _baixa(f: String, o: Vector3) -> void:
	var m: ArrayMesh = load(f)
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n := 0
	for i in v.size():
		var w := v[i] + o
		for p: Dictionary in _pontes:
			if not (p.c as AABB).has_point(w):
				continue
			var q := _piso(p, w.x, w.z)
			# o enchimento acaba 18 cm para fora da faixa; tabuleiro, guardas e pilares acabam noutras medidas
			if absf(q.y - float(p.l) - 0.18) < 0.09 and w.y > q.x - 0.40 and w.y < q.x + 6.0:
				v[i].y = q.x - 0.40 - o.y
				n += 1
				break
	if n == 0:
		return
	print(f, " baixa ", n, " de ", v.size())
	a[Mesh.ARRAY_VERTEX] = v
	var novo := ArrayMesh.new()
	novo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_format(0))
	novo.custom_aabb = m.custom_aabb
	ResourceSaver.save(novo, f, ResourceSaver.FLAG_COMPRESS)
