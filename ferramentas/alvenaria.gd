extends SceneTree
## Coze as construções: cada .glb de várias matérias vira uma malha só em data/malhas/<nome>.res,
## com a sombra das dobras já calculada, as janelas medidas e as faces que ninguém vê deitadas fora.
##   godot --headless --path . -s ferramentas/alvenaria.gd [-- nome nome ...]
## Correr outra vez só quando mudar um modelo ou a tabela de matérias. O jogo não precisa disto.

const A := preload("res://world/alvenaria_calcada.gd")
const FONTE := "res://mundo_vfx/modelos/%s.glb"
const NOMES: Array[String] = ["muralha", "torre_vigia", "portao_fortaleza", "capela", "casa_enxaimel", "castelao", "forja", "poco_vila", "altar_cinzas"]
## nome do material no modelo: [camada, tom]
const MATERIAS := {
	"OK_pedra": [A.PEDRA, Color(0.60, 0.60, 0.61)],
	"OK_pedra_escura": [A.PEDRA_ESCURA, Color(0.66, 0.65, 0.64)],
	"OK_reboco": [A.REBOCO, Color(0.45, 0.44, 0.43)],
	"OK_viga": [A.VIGA, Color(0.44, 0.42, 0.40)],
	"OK_telha_madeira": [A.TELHA, Color(0.48, 0.47, 0.46)],
	"OK_tabuas": [A.TABUAS, Color(0.46, 0.44, 0.42)],
	"OK_ardosia": [A.ARDOSIA, Color(0.52, 0.52, 0.52)],
	"OK_casca": [A.CASCA, Color(0.52, 0.50, 0.48)],
	"OK_ferro": [A.FERRO, Color(0.50, 0.49, 0.48)],
	"OK_tecido": [A.TECIDO, Color(0.30, 0.035, 0.03)],
	"OK_corda": [A.TECIDO, Color(0.36, 0.28, 0.17)],
	"OK_vazio": [A.REBOCO, Color(0.015, 0.015, 0.018)],
	"OK_vidro": [A.VIDRO, Color.WHITE],
	"OK_chama": [A.BRASA, Color(1.0, 0.70, 0.30)],
	"OK_brasa": [A.BRASA, Color(0.95, 0.42, 0.12)],
	"OK_runa": [A.BRASA, Color(0.35, 0.72, 0.85)],
	"OK_agua": [A.AGUA, Color.WHITE],
	"OK_cera": [A.REBOCO, Color(0.62, 0.57, 0.46)],
	"OK_cinza_po": [A.REBOCO, Color(0.30, 0.30, 0.32)],
}
## Pormenores de longe: [erro que já não se nota (m), ilhas mais pequenas do que isto desaparecem (m), pano maior (m)].
const LONGE: Array[Array] = [[0.055, 0.45, 5.0], [0.22, 2.2, 40.0]]
const RAIOS := 40
const ALCANCE := 3.2

var _dirs := PackedVector3Array()
var _espaco: PhysicsDirectSpaceState3D
var _raio := PhysicsRayQueryParameters3D.new()


func _initialize() -> void:
	_coze.call_deferred()


func _coze() -> void:
	for i in RAIOS:
		var r := sqrt((i + 0.5) / RAIOS)
		var a := i * 2.399963
		_dirs.append(Vector3(cos(a) * r, sqrt(maxf(1.0 - r * r, 0.0)), sin(a) * r))
	var quais := OS.get_cmdline_user_args()
	for nome in NOMES:
		if quais.is_empty() or nome in quais:
			await _uma(nome)
	quit()


func _uma(nome: String) -> void:
	var antes := Time.get_ticks_msec()
	var c := (load(FONTE % nome) as PackedScene).instantiate()
	var fonte: Mesh = (c.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	c.free()
	var o := A.Obra.new()
	var entrada := 0
	for s in fonte.get_surface_count():
		var q: Array = MATERIAS.get(fonte.surface_get_material(s).resource_name, [A.PEDRA, Color(1, 0, 1)])
		var m := A.Materia.new(q[0], q[1])
		var d := fonte.surface_get_arrays(s)
		var ind: PackedInt32Array = d[Mesh.ARRAY_INDEX]
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var u := PackedVector2Array()
		for i in ind:
			v.append(d[Mesh.ARRAY_VERTEX][i])
			n.append(d[Mesh.ARRAY_NORMAL][i])
			u.append(d[Mesh.ARRAY_TEX_UV][i])
		entrada += v.size() / 3
		if m.camada == A.VIDRO:
			_vidro(o, v, n)
		elif m.camada in A.VEIO:
			A.junta(o, v, n, m)
		else:
			_tal_qual(o, v, n, u, m)
	# cada triângulo do modelo leva o seu número, para se saber depois quais ficaram à vista
	for i in o.v.size():
		o.u2[i] = Vector2(i / 3, 1)
	var cru := A.Obra.new()
	cru.v = o.v.duplicate(); cru.n = o.n.duplicate(); cru.u = o.u.duplicate(); cru.u2 = o.u2.duplicate(); cru.c = o.c.duplicate()
	var tamanho := _tamanhos(o.v)
	_parte(o, 2.6 if nome == "castelao" else 1.7)
	# mundo de prova para os raios
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var pedra := ConcavePolygonShape3D.new()
	pedra.backface_collision = true
	pedra.set_faces(o.v)
	forma.shape = pedra
	corpo.add_child(forma)
	root.add_child(corpo)
	await physics_frame
	await physics_frame
	_espaco = root.world_3d.direct_space_state
	var r := _sombreia(o)
	var visto := {}
	for i in range(0, r.u2.size(), 3):
		visto[int(r.u2[i].x)] = true
	# de longe: menos peças, panos menos partidos, e a sombra medida no meio de cada pano,
	# porque um pano grande com os cantos escuros ficava todo escuro
	var contas: Array[int] = [r.v.size()]
	for l: Array in LONGE:
		var g := A.Obra.new()
		for i in cru.v.size():
			if visto.has(i / 3) and tamanho[i / 3] >= float(l[1]):
				_copia(cru, g, i)
		_parte(g, l[2])
		for t in range(0, g.v.size(), 3):
			var plana := (g.v[t + 2] - g.v[t]).cross(g.v[t + 1] - g.v[t]).normalized()
			var meio := (g.v[t] + g.v[t + 1] + g.v[t + 2]) / 3.0
			for i in 3:
				g.u2[t + i].y = _abre(g.v[t + i].lerp(meio, 0.35), plana).x
		for i in g.v.size():
			_copia(g, r, i)
		contas.append(g.v.size())
	corpo.queue_free()
	await physics_frame
	for i in r.u2.size():
		r.u2[i].x = 0.0
	var d := r.listas()
	var tudo: PackedInt32Array = d[Mesh.ARRAY_INDEX]
	d[Mesh.ARRAY_INDEX] = tudo.slice(0, contas[0])
	var niveis := {
		LONGE[0][0]: tudo.slice(contas[0], contas[0] + contas[1]),
		LONGE[1][0]: tudo.slice(contas[0] + contas[1]),
	}
	var final := ArrayMesh.new()
	final.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d, [], niveis)
	final.surface_set_material(0, A.MAT)
	# para as sombras basta o modelo por partir, sem as miudezas
	# (com os mesmos níveis da malha: se faltar um, o Godot vai abaixo na passagem das sombras)
	var sitio := {}
	var pele := PackedVector3Array()
	var peles: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for t: int in visto:
		for i in 3:
			var p := cru.v[t * 3 + i]
			if not sitio.has(p):
				sitio[p] = pele.size()
				pele.append(p)
			for l in 3:
				if tamanho[t] >= [0.3, 0.5, 2.2][l]:
					peles[l].append(sitio[p])
	var so := []
	so.resize(Mesh.ARRAY_MAX)
	so[Mesh.ARRAY_VERTEX] = pele
	so[Mesh.ARRAY_INDEX] = peles[0]
	var silhueta := ArrayMesh.new()
	silhueta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, so, [], {LONGE[0][0]: peles[1], LONGE[1][0]: peles[2]})
	final.shadow_mesh = silhueta
	ResourceSaver.save(final, "res://data/malhas/%s.res" % nome, ResourceSaver.FLAG_COMPRESS)
	print("%-18s %5d -> %5d triângulos, %5d vértices; longe %s; sombra %d; %.1f s" % [nome, entrada, contas[0] / 3, (d[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), niveis.values().map(func(q: PackedInt32Array) -> int: return q.size() / 3), peles[0].size() / 3, (Time.get_ticks_msec() - antes) / 1000.0])


## Diagonal da peça a que pertence cada triângulo, em metros.
func _tamanhos(v: PackedVector3Array) -> PackedFloat32Array:
	var dono := A.ilhas(v)
	var caixas := {}
	for t in dono.size():
		var c: AABB = caixas.get(dono[t], AABB(v[t * 3], Vector3.ZERO))
		caixas[dono[t]] = c.expand(v[t * 3]).expand(v[t * 3 + 1]).expand(v[t * 3 + 2])
	var r := PackedFloat32Array()
	for t in dono.size():
		r.append((caixas[dono[t]] as AABB).size.length())
	return r


## Mantém o desenho do modelo e só acerta a medida (e o sentido) da textura.
func _tal_qual(o: A.Obra, v: PackedVector3Array, n: PackedVector3Array, u: PackedVector2Array, m: A.Materia) -> void:
	var aw := 0.0
	var au := 0.0
	var sobe := 0.0
	for t in range(0, v.size(), 3):
		var a := v[t + 1] - v[t]
		var b := v[t + 2] - v[t]
		var p := u[t + 1] - u[t]
		var q := u[t + 2] - u[t]
		var det := p.x * q.y - p.y * q.x
		aw += a.cross(b).length()
		au += absf(det)
		if absf(det) > 1e-9:
			sobe += ((b * p.x - a * q.x) / det).normalized().y * absf(det)
	var k: float = A.MEDIDA[m.camada] / sqrt(maxf(au, 1e-6) / maxf(aw, 1e-6))
	var cor := m.cor()
	for i in v.size():
		o.v.append(v[i])
		o.n.append(n[i])
		o.u.append(Vector2(u[i].x, -u[i].y if sobe > 0.0 else u[i].y) * k)
		o.u2.append(Vector2(0, 1))
		o.c.append(cor)


## Vidros: as folhas da mesma janela juntam-se, e cada ponto sabe onde está dentro dela.
func _vidro(o: A.Obra, v: PackedVector3Array, n: PackedVector3Array) -> void:
	var dono := A.ilhas(v)
	var folhas := {}
	for t in dono.size():
		(folhas.get_or_add(dono[t], []) as Array).append(t)
	var janelas: Array[Dictionary] = []
	for k: int in folhas:
		var pesa := {}
		for t: int in folhas[k]:
			var a := (v[t * 3 + 2] - v[t * 3]).cross(v[t * 3 + 1] - v[t * 3])
			var q := a.normalized()
			if q.x + q.z * 0.31 < 0.0:
				q = -q
			q = q.snapped(Vector3.ONE * 0.02)
			pesa[q] = float(pesa.get(q, 0.0)) + a.length()
		var frente := Vector3.BACK
		var melhor := 0.0
		for q: Vector3 in pesa:
			if absf(q.y) < 0.5 and pesa[q] > melhor:
				melhor = pesa[q]
				frente = q
		frente = Vector3(frente.x, 0, frente.z).normalized()
		var s := Vector3.UP.cross(frente)
		var r := Rect2(v[int(folhas[k][0]) * 3].dot(s), v[int(folhas[k][0]) * 3].y, 0, 0)
		var fundo := 0.0
		for t: int in folhas[k]:
			for i in 3:
				var p := v[t * 3 + i]
				r = r.expand(Vector2(p.dot(s), p.y))
				fundo += p.dot(frente) / (folhas[k].size() * 3)
		janelas.append({"f": frente, "s": s, "r": r, "d": fundo, "t": folhas[k]})
	var mudou := true
	while mudou:
		mudou = false
		for a in janelas.size():
			for b in range(janelas.size() - 1, a, -1):
				var p := janelas[a]
				var q := janelas[b]
				if (p.f as Vector3).dot(q.f) > 0.97 and absf(float(p.d) - float(q.d)) < 0.2 and (p.r as Rect2).grow(0.14).intersects((q.r as Rect2).grow(0.14)):
					p.r = (p.r as Rect2).merge(q.r)
					p.t = (p.t as Array) + (q.t as Array)
					janelas.remove_at(b)
					mudou = true
	for j in janelas:
		var r: Rect2 = j.r
		var cor := Color(fposmod(sin(r.position.x * 12.3 + r.position.y * 7.7 + float(j.d) * 3.1) * 43.7, 1.0), minf(r.size.x / 8.0, 1.0), minf(r.size.y / 8.0, 1.0), A.VIDRO * 16.0 / 255.0)
		for t: int in j.t:
			var plana := (v[t * 3 + 2] - v[t * 3]).cross(v[t * 3 + 1] - v[t * 3]).normalized()
			if absf(plana.dot(j.f)) < 0.8:
				continue # a espessura do vidro não se vê
			for i in 3:
				var p := v[t * 3 + i]
				var x := (p.dot(j.s) - r.position.x) / r.size.x
				o.v.append(p)
				o.n.append(plana)
				o.u.append(Vector2(x if plana.dot(j.f) > 0.0 else 1.0 - x, 1.0 - (p.y - r.position.y) / r.size.y))
				o.u2.append(Vector2(0, 1))
				o.c.append(cor)


## Parte os panos grandes, para a sombra das dobras ter onde assentar. A decisão é por aresta: não abre frestas.
func _parte(o: A.Obra, limite: float) -> void:
	for volta in 6:
		var r := A.Obra.new()
		var partiu := false
		for t in range(0, o.v.size(), 3):
			var grande: Array[int] = []
			if int(o.c[t].a * 15.9375 + 0.5) < A.CASCA:
				for i in 3:
					if o.v[t + i].distance_to(o.v[t + (i + 1) % 3]) > limite:
						grande.append(i)
			if grande.is_empty():
				for i in 3:
					_copia(o, r, t + i)
				continue
			partiu = true
			match grande.size():
				3:
					for i in 3:
						_copia(o, r, t + i)
						_meio(o, r, t + i, t + (i + 1) % 3)
						_meio(o, r, t + i, t + (i + 2) % 3)
					for i in 3:
						_meio(o, r, t + i, t + (i + 1) % 3)
				2:
					# canto entre as duas arestas partidas
					var q := (grande[0] + 1) % 3 if (grande[0] + 1) % 3 == grande[1] else grande[0]
					var a := t + (q + 2) % 3
					var b := t + q
					var c := t + (q + 1) % 3
					_meio(o, r, a, b); _copia(o, r, b); _meio(o, r, b, c)
					_copia(o, r, a); _meio(o, r, a, b); _meio(o, r, b, c)
					_copia(o, r, a); _meio(o, r, b, c); _copia(o, r, c)
				1:
					var a := t + grande[0]
					var b := t + (grande[0] + 1) % 3
					var c := t + (grande[0] + 2) % 3
					_copia(o, r, a); _meio(o, r, a, b); _copia(o, r, c)
					_meio(o, r, a, b); _copia(o, r, b); _copia(o, r, c)
		o.v = r.v; o.n = r.n; o.u = r.u; o.u2 = r.u2; o.c = r.c
		if not partiu:
			return


func _copia(o: A.Obra, r: A.Obra, i: int) -> void:
	r.v.append(o.v[i]); r.n.append(o.n[i]); r.u.append(o.u[i]); r.u2.append(o.u2[i]); r.c.append(o.c[i])


func _meio(o: A.Obra, r: A.Obra, i: int, j: int) -> void:
	r.v.append((o.v[i] + o.v[j]) * 0.5); r.n.append((o.n[i] + o.n[j]).normalized()); r.u.append((o.u[i] + o.u[j]) * 0.5)
	r.u2.append(o.u2[i]); r.c.append(o.c[i])


## Sombra das dobras em cada vértice, e fora com os triângulos de onde não se vê a rua.
func _sombreia(o: A.Obra) -> A.Obra:
	var feito := {}
	var r := A.Obra.new()
	var luz := PackedFloat32Array()
	var rua := {} # triângulos do modelo que se veem de fora: ficam inteiros
	for t in range(0, o.v.size(), 3):
		var plana := (o.v[t + 2] - o.v[t]).cross(o.v[t + 1] - o.v[t]).normalized()
		var meio := (o.v[t] + o.v[t + 1] + o.v[t + 2]) / 3.0
		var vista := rua.has(int(o.u2[t].x))
		for i in 3:
			# um nada para dentro da face, para não nascer dentro da parede do lado
			var p := o.v[t + i].lerp(meio, 0.04)
			var k := [p.snapped(Vector3.ONE * 0.03), plana.snapped(Vector3.ONE * 0.1)]
			if not feito.has(k):
				feito[k] = _abre(p, plana)
			luz.append(feito[k].x)
			vista = vista or feito[k].y > 0.0
		if vista or _abre(meio, plana).y > 0.0:
			rua[int(o.u2[t].x)] = true
	for i in o.v.size():
		if rua.has(int(o.u2[i].x)):
			_copia(o, r, i)
			r.u2[-1] = Vector2(r.u2[-1].x, luz[i])
	return r


## x: quanto céu se vê (1 = tudo). y: quantos raios chegam à rua.
func _abre(p: Vector3, n: Vector3) -> Vector2:
	var lado := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var b := Basis(lado, n, lado.cross(n))
	var de := p + n * 0.03
	de.y = maxf(de.y, 0.03)
	var luz := 0.0
	var rua := 0
	for d in _dirs:
		var w := b * d
		var chao := -de.y / w.y if w.y < -0.001 else INF
		_raio.from = de
		_raio.to = de + w * minf(chao, 60.0)
		var toca := _espaco.intersect_ray(_raio)
		if toca:
			luz += smoothstep(0.0, ALCANCE, de.distance_to(toca.position))
			continue
		luz += 1.0 if chao == INF else smoothstep(-0.8, ALCANCE * 0.8, chao)
		if chao < 60.0 and rua == 0:
			var q := de + w * chao
			_raio.from = q + Vector3(0, 0.05, 0)
			_raio.to = q + Vector3(0, 60, 0)
			if _espaco.intersect_ray(_raio):
				continue
		rua += 1
	return Vector2(luz / RAIOS, rua)
