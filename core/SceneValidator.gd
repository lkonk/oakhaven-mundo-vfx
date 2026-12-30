class_name SceneValidator
extends RefCounted
## Controlo de qualidade do mundo montado. Cada prova devolve uma linha por problema; vazio = passou.
## Corre com `ferramentas/testes/valida.gd`. O jogo em andamento nunca a chama.

## Folga que ainda não se vê entre uma peça e o chão, em metros.
const FOLGA := 0.12
## Peça mais enterrada do que isto está mal posta.
const FUNDO := 3.2
## Dois panos mais juntos do que isto tremem.
const COLADO := 0.010
const LEITURA_MIN := MestreCalcada.LEITURA


const PROVAS: Array[String] = ["assentes", "colados", "beiras", "estradas", "sitios", "contratos", "leitura", "camara"]


## Uma prova pelo nome. Devolve o que está errado.
static func prova(qual: String, j: JogoCalcada) -> PackedStringArray:
	match qual:
		"assentes":
			return assentes(j.mundo.lugares, j.mundo.mapa)
		"colados":
			return colados(j.mundo.lugares)
		"beiras":
			return beiras(j.mundo.blocos)
		"estradas":
			return estradas(j.mundo.mapa)
		"sitios":
			return sitios(j.mundo.mapa)
		"contratos":
			return contratos(j)
		"leitura":
			return leitura()
		"camara":
			return camara(j)
	return PackedStringArray(["não há prova com o nome " + qual])


## Nenhuma peça no ar: os quatro cantos da base tocam ou entram no chão.
static func assentes(l: LugaresCalcada, mapa: TerrainGenerator) -> PackedStringArray:
	var r := PackedStringArray()
	for o in l.obras:
		var t := l.transforma(o)
		var c := l._caixa(o.m)
		var alto := -INF
		var baixo := INF
		for i in 4 if o.solido else 1:
			var q := t * Vector3(c.position.x + c.size.x * (i % 2), c.position.y, c.position.z + c.size.z * (i / 2)) if o.solido else t.origin
			var d := q.y - mapa.get_terrain_height(q.x, q.z)
			alto = maxf(alto, d)
			baixo = minf(baixo, d)
		var fundo := FUNDO - minf(float(o.sobe), 0.0) + (6.0 if o.m == "porta_afogada" else 0.0)
		if alto > FOLGA:
			r.append("%s em (%.0f, %.0f) fica %.2f m no ar" % [o.m, o.x, o.z, alto])
		if baixo < -fundo:
			r.append("%s em (%.0f, %.0f) enterra-se %.2f m" % [o.m, o.x, o.z, -baixo])
	return r


## Panos grandes de peças diferentes no mesmo plano e um por cima do outro: é aí que a imagem treme.
static func colados(l: LugaresCalcada) -> PackedStringArray:
	var r := PackedStringArray()
	var caixas: Array[AABB] = []
	var ts: Array[Transform3D] = []
	for o in l.obras:
		var t := l.transforma(o)
		ts.append(t)
		caixas.append(t * l._malha(o.m).get_aabb())
	var grandes := {}
	for a in l.obras.size():
		if not l.obras[a].solido:
			continue
		for b in range(a + 1, l.obras.size()):
			if not l.obras[b].solido or not caixas[a].grow(0.02).intersects(caixas[b]):
				continue
			var onde := caixas[a].grow(0.05).intersection(caixas[b].grow(0.05))
			var pa := _panos(l, a, ts[a], onde, grandes)
			var pb := _panos(l, b, ts[b], onde, grandes)
			var area := 0.0
			for k: Vector4i in pa:
				for d in [-1, 0, 1]:
					var k2 := k + Vector4i(0, 0, 0, d)
					if not pb.has(k2):
						continue
					for x: PackedVector3Array in pa[k]:
						for y: PackedVector3Array in pb[k2]:
							area += _sobreposto(x, y)
			if area > 0.25:
				r.append("%s em (%.0f, %.0f) e %s em (%.0f, %.0f): %.1f m2 no mesmo plano" % [l.obras[a].m, l.obras[a].x, l.obras[a].z, l.obras[b].m, l.obras[b].x, l.obras[b].z, area])
	return r


static func _panos(l: LugaresCalcada, i: int, t: Transform3D, onde: AABB, guarda: Dictionary) -> Dictionary:
	var nome: String = l.obras[i].m
	if not guarda.has(nome):
		var g := PackedVector3Array()
		var f := l._malha(nome).get_faces()
		for k in range(0, f.size(), 3):
			if (f[k + 1] - f[k]).cross(f[k + 2] - f[k]).length() > 0.3:
				g.append_array([f[k], f[k + 1], f[k + 2]])
		guarda[nome] = g
	var r := {}
	var v: PackedVector3Array = guarda[nome]
	for k in range(0, v.size(), 3):
		var p := PackedVector3Array([t * v[k], t * v[k + 1], t * v[k + 2]])
		var c := AABB(p[0], Vector3.ZERO).expand(p[1]).expand(p[2])
		if not c.intersects(onde):
			continue
		var n := (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		var q := Vector4i(roundi(n.x * 60), roundi(n.y * 60), roundi(n.z * 60), roundi(n.dot(p[0]) / 0.02))
		(r.get_or_add(q, []) as Array).append(p)
	return r


static func _sobreposto(a: PackedVector3Array, b: PackedVector3Array) -> float:
	var n := (a[2] - a[0]).cross(a[1] - a[0]).normalized()
	if absf(n.dot(b[0] - a[0])) > COLADO or absf(n.dot(b[1] - a[0])) > COLADO or absf(n.dot(b[2] - a[0])) > COLADO:
		return 0.0
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := n.cross(u)
	var pa := PackedVector2Array()
	var pb := PackedVector2Array()
	for i in 3:
		pa.append(Vector2(a[i].dot(u), a[i].dot(w)))
		pb.append(Vector2(b[i].dot(u), b[i].dot(w)))
	var soma := 0.0
	for q in Geometry2D.intersect_polygons(pa, pb):
		for i in q.size():
			soma += q[i].cross(q[(i + 1) % q.size()]) * 0.5
	return absf(soma)


## A beira de cada bloco segue a do vizinho, seja qual for o pormenor dos dois.
static func beiras(b: ChunkStreamer) -> PackedStringArray:
	var r := PackedStringArray()
	var meio := ChunkStreamer.LADO * 0.5
	for k: Vector2i in b._blocos:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			if not b._blocos.has(k + d) or b._blocos[k].chao == null or b._blocos[k + d].chao == null:
				continue
			var a := _linha(b._blocos[k].chao, d, meio)
			var c := _linha(b._blocos[k + d].chao, d, -meio)
			var pior := 0.0
			for q in a:
				pior = maxf(pior, absf(q.y - _na_linha(c, q.x)))
			for q in c:
				pior = maxf(pior, absf(q.y - _na_linha(a, q.x)))
			if pior > 0.02:
				r.append("blocos %s e %s: fresta de %.2f m (pormenor %d e %d)" % [k, k + d, pior, b._blocos[k].lod, b._blocos[k + d].lod])
	return r


## Pontos de cima da beira: x ao longo dela, y altura no mundo.
static func _linha(n: MeshInstance3D, d: Vector2i, em: float) -> PackedVector2Array:
	var v: PackedVector3Array = n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var alto := {}
	for p in v:
		if absf((p.x if d.x else p.z) - em) < 0.01:
			var x := snappedf(p.z if d.x else p.x, 0.01)
			alto[x] = maxf(alto.get(x, -INF), p.y + n.position.y)
	var xs := alto.keys()
	xs.sort()
	var l := PackedVector2Array()
	for x: float in xs:
		l.append(Vector2(x, alto[x]))
	return l


static func _na_linha(l: PackedVector2Array, x: float) -> float:
	for i in range(1, l.size()):
		if x <= l[i].x + 0.001:
			return lerpf(l[i - 1].y, l[i].y, clampf((x - l[i - 1].x) / maxf(l[i].x - l[i - 1].x, 0.001), 0.0, 1.0))
	return l[-1].y


## Todas as estradas se sobem a pé, e nenhuma passa por baixo de água fora das pontes.
static func estradas(m: TerrainGenerator) -> PackedStringArray:
	var r := PackedStringArray()
	for s in m._segs:
		var a := Vector2(s[0], s[1])
		var b := Vector2(s[3], s[4])
		var passo := 1.5
		var n := maxi(int(a.distance_to(b) / passo), 1)
		var antes := m.get_terrain_height(a.x, a.y)
		for i in range(1, n + 1):
			var p := a.lerp(b, float(i) / n)
			var h := m.get_terrain_height(p.x, p.y)
			var ponte := false
			for z in TerrainGenerator.PONTES:
				ponte = ponte or (absf(p.y - z) < 4.0 and absf(p.x - m.rio_x(z)) < 15.0)
			if not ponte:
				if absf(h - antes) / (a.distance_to(b) / n) > 0.62:
					r.append("degrau de %.1f m em (%.0f, %.0f)" % [absf(h - antes), p.x, p.y])
				if h < MapaRelevo.NIVEL_AGUA - 0.35:
					r.append("debaixo de água em (%.0f, %.0f), %.1f m" % [p.x, p.y, h])
			antes = h
	return r


## Arcas, inimigos, folhas, colheitas e fogueiras em chão firme e seco.
static func sitios(m: TerrainGenerator) -> PackedStringArray:
	var r := PackedStringArray()
	for l in LugaresCalcada.LISTA:
		for b: Array in l.bando + ([l.senhor] if l.has("senhor") else []):
			_sitio(r, m, "%s de %s" % [b[0], l.id], b[1], b[2])
		for a: Array in l.arcas:
			_sitio(r, m, "arca de " + String(l.id), a[0], a[1])
		if l.has("fogueira"):
			_sitio(r, m, "fogueira de " + String(l.id), l.fogueira.x, l.fogueira.y)
	for i in LugaresCalcada.FOLHAS.size():
		_sitio(r, m, "folha %d" % (i + 1), LugaresCalcada.FOLHAS[i][0], LugaresCalcada.FOLHAS[i][1])
	for c in DadosCalcada.COLHEITAS:
		_sitio(r, m, String(c[0]), c[1], c[2])
	return r


static func _sitio(r: PackedStringArray, m: TerrainGenerator, nome: String, x: float, z: float) -> void:
	var h := m.get_terrain_height(x, z)
	if h < MapaRelevo.NIVEL_AGUA + 0.1:
		r.append("%s debaixo de água em (%.0f, %.0f)" % [nome, x, z])
	if m.normal(x, z).y < 0.72:
		r.append("%s numa parede em (%.0f, %.0f)" % [nome, x, z])


## Pivô no chão e encaixes nas mãos, nas costas e na ponta da arma.
static func contratos(j: JogoCalcada) -> PackedStringArray:
	var r := PackedStringArray()
	for q: String in Elenco.LISTA:
		var f := Figura.new()
		f.quem = q
		j.add_child(f)
		var precisa: Array[String] = [ProxyContract.MAO_D, ProxyContract.MAO_E, ProxyContract.COSTAS]
		for e in ProxyContract.confere(f, precisa):
			r.append("%s: %s" % [q, e])
		if f.arma:
			var so: Array[String] = [ProxyContract.BOCA]
			for e in ProxyContract.confere(f.arma, so):
				r.append("arma de %s: %s" % [q, e])
		f.free()
	return r


## Todo o golpe dá tempo a ser lido antes de bater, e o seguinte não vem colado.
static func leitura() -> PackedStringArray:
	var r := PackedStringArray()
	for f in DirAccess.get_files_at("res://data/inimigos"):
		var c := load("res://data/inimigos/" + f.trim_suffix(".remap")) as FichaInimigo
		if c == null:
			continue
		for g in c.golpes:
			var ritmo := minf(float(g.ritmo) * 1.18, float(g.bate[0]) / LEITURA_MIN)
			if float(g.bate[0]) / ritmo < LEITURA_MIN - 0.001:
				r.append("%s, %s: aviso de %.2f s" % [c.quem, g.a, float(g.bate[0]) / ritmo])
			if g.get("sinal", 0.0) and float(g.sinal) < LEITURA_MIN:
				r.append("%s, %s: sinal de %.2f s" % [c.quem, g.a, float(g.sinal)])
	return r


## O braço da câmara nunca acaba dentro do chão nem de uma parede, em sítios apertados do mapa.
static func camara(j: JogoCalcada) -> PackedStringArray:
	var r := PackedStringArray()
	var esfera := SphereShape3D.new()
	esfera.radius = 0.12
	var espaco := j.get_world_3d().direct_space_state
	var h := j.heroi.global_position
	for i in 48:
		var a := i * 2.399963
		var p := h + Vector3(cos(a), 0, sin(a)) * (1.0 + i * 0.7)
		p.y = j.mundo.altura(p.x, p.z) + 1.5
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = esfera
		q.transform.origin = p
		q.collision_mask = ChunkStreamer.CAMADA_CAMARA
		if not espaco.intersect_shape(q, 1).is_empty():
			continue # o próprio sítio está dentro de uma parede
		for g in 8:
			var b := Basis.from_euler(Vector3(-0.16, g * TAU / 8.0, 0))
			var livre := j.camara._livre(p, b.z, j.camara.distancia)
			var fim := p + b.z * (livre - 0.06)
			q.transform.origin = fim
			if not espaco.intersect_shape(q, 1).is_empty():
				r.append("dentro de uma parede em %s" % fim.snapped(Vector3.ONE * 0.1))
	return r
