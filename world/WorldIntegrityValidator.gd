class_name WorldIntegrityValidator
extends RefCounted
## Fiscal do mundo: abre as malhas de perto de um bloco e as suas caixas sólidas, e diz o que está mal assente.
##   FLOATING_STRUCTURE        construção que não toca no chão nem em nada que toque
##   OPEN_BASE                 assenta de um lado e fica no ar do outro
##   WALL_GAP                  fresta entre dois troços sólidos do mesmo muro
##   MISSING_ACTIVE_COLLISION  parede sem corpo sólido, ou chão ativo que não está onde se vê
## O que paira de propósito está em `data/suspensos.json`.

const SUSPENSOS := "res://data/suspensos.json"
const SOLDA := 50.0 ## vértices a menos de 2 cm são o mesmo
const TOCA := 0.35 ## distância a que duas peças ainda se seguram
const CASA := 8.0
const ROCHA := 15
const MARGEM := 20.0

## Uma peça solta da malha: o que está ligado por vértices.
class Peca:
	var caixa := AABB()
	var folga := INF ## do ponto mais baixo em relação ao chão
	var materia := 0
	var grupo := -1
	var base := PackedVector2Array() ## pontos (x, z) da parte de baixo
	var perna := PackedVector3Array() ## os vértices dos três metros de baixo
	var base_folga := PackedFloat32Array()

	func meio() -> Vector3:
		return caixa.get_center()

var mapa: MapaMundo
var manifesto := WorldManifest.atual()
var _fontes: Array[Array] = [] ## [caixa, caminho ou malha, posição]
var _suspensos: Array[Vector3] = [] ## x, z, raio
var _trocos: Array[Vector4] = [] ## pontes: ax, az, bx, bz
var _larg := PackedFloat32Array()


func _init(cenario: CenarioAventura) -> void:
	mapa = cenario.mapa
	for q: Dictionary in mapa.d.pecas:
		var c: AABB = q.caixa
		c.position += q.o as Vector3
		_fontes.append([c, ObrasMundo.PASTA + str(q.nome) + "_p.res", Transform3D(Basis(Vector3.UP, int(q.get("g", 0)) * PI * 0.5), q.o)])
	for n in cenario.zona.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh and m.material_override is ShaderMaterial:
			_fontes.append([m.get_aabb(), m.mesh, Transform3D.IDENTITY])
	for b in cenario.blocos.todas_as_bases(): # também as dos blocos que agora estão recolhidos
		var kit := KitRuina.new(1)
		StructurePlinthBuilder.ergue(kit, b)
		var m := kit.malha()
		_fontes.append([m.get_aabb(), m, Transform3D.IDENTITY])
	for q in cenario.beira.malhas(): # a beira da estrada, peça a peça
		_fontes.append([(q[0] as Mesh).get_aabb(), q[0], Transform3D.IDENTITY])
	for s: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(SUSPENSOS)):
		var l: Dictionary = LugaresCalcada.de(str(s.lugar)) if s.has("lugar") else s
		_suspensos.append(Vector3(l.x, l.z, s.raio))
	for p: Dictionary in mapa.d.mundo.pontes:
		for i in range(1, (p.v as Array).size()):
			_trocos.append(Vector4(p.v[i - 1][0], p.v[i - 1][1], p.v[i][0], p.v[i][1]))
			_larg.append(p.l)


func _paira(p: Vector3) -> bool:
	for s in _suspensos:
		if Vector2(p.x - s.x, p.z - s.y).length() < s.z:
			return true
	return false


func _na_ponte(p: Vector3, folga: float) -> bool:
	var q := Vector2(p.x, p.z)
	for i in _trocos.size():
		var t := _trocos[i]
		if Geometry2D.get_closest_point_to_segment(q, Vector2(t.x, t.y), Vector2(t.z, t.w)).distance_to(q) < _larg[i] + folga:
			return true
	return false


## Desfaz as malhas desta área nas peças soltas que a compõem.
func pecas_em(area: Rect2) -> Array[Peca]:
	var r: Array[Peca] = []
	for f in _fontes:
		var c: AABB = f[0]
		if not Rect2(c.position.x, c.position.z, c.size.x, c.size.z).intersects(area):
			continue
		var m: Mesh = f[1] if f[1] is Mesh else load(f[1])
		for s in m.get_surface_count():
			_desfaz(m.surface_get_arrays(s), f[2], r)
	return r


func _desfaz(a: Array, o: Transform3D, r: Array[Peca]) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var cor: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var de := {}
	var id := PackedInt32Array()
	id.resize(v.size())
	var pai := PackedInt32Array()
	for i in v.size():
		var k := Vector3i(v[i] * SOLDA)
		var q: int = de.get(k, -1)
		if q < 0:
			q = pai.size()
			de[k] = q
			pai.append(q)
		id[i] = q
	var n := ix.size() if not ix.is_empty() else v.size()
	for t in range(0, n, 3):
		var p := id[ix[t]] if not ix.is_empty() else id[t]
		while pai[p] != p:
			pai[p] = pai[pai[p]]
			p = pai[p]
		for j in range(1, 3):
			var q := id[ix[t + j]] if not ix.is_empty() else id[t + j]
			while pai[q] != q:
				pai[q] = pai[pai[q]]
				q = pai[q]
			if q != p:
				pai[q] = p
	var peca := {}
	for i in v.size():
		var p := id[i]
		while pai[p] != p:
			p = pai[p]
		var w := o * v[i]
		var g := w.y - mapa.chao(w.x, w.z)
		var x: Peca = peca.get(p)
		if x == null:
			x = Peca.new()
			x.caixa = AABB(w, Vector3.ZERO)
			x.materia = roundi(cor[i].a * 255.0 / 8.0) if not cor.is_empty() else 0
			peca[p] = x
			r.append(x)
		x.caixa = x.caixa.expand(w)
		x.folga = minf(x.folga, g)
	# a base só se conhece depois de se saber o ponto mais baixo
	for i in v.size():
		var p := id[i]
		while pai[p] != p:
			p = pai[p]
		var x: Peca = peca[p]
		var w := o * v[i]
		if w.y < x.caixa.position.y + 3.0:
			x.perna.append(w)
		if w.y < x.caixa.position.y + 0.35 and x.caixa.size.y > 0.9:
			x.base.append(Vector2(w.x, w.z))
			x.base_folga.append(w.y - mapa.chao(w.x, w.z))


static func _casas(c: AABB, folga: float) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	for i in range(floori((c.position.x - folga) / CASA), floori((c.end.x + folga) / CASA) + 1):
		for k in range(floori((c.position.z - folga) / CASA), floori((c.end.z + folga) / CASA) + 1):
			r.append(Vector2i(i, k))
	return r


## Dá o mesmo número às peças que se tocam. Devolve a grelha de busca.
func _agrupa(l: Array[Peca]) -> Dictionary:
	var g := {}
	for i in l.size():
		for k in _casas(l[i].caixa, TOCA):
			(g.get_or_add(k, []) as Array).append(i)
	var grupo := 0
	for i in l.size():
		if l[i].grupo >= 0:
			continue
		var fila := PackedInt32Array([i])
		l[i].grupo = grupo
		while not fila.is_empty():
			var a := fila[fila.size() - 1]
			fila.remove_at(fila.size() - 1)
			var c := l[a].caixa.grow(TOCA)
			for k in _casas(l[a].caixa, TOCA):
				for b: int in g[k]:
					if l[b].grupo < 0 and c.intersects(l[b].caixa):
						l[b].grupo = grupo
						fila.append(b)
		grupo += 1
	return g


## Os sítios onde um grupo de peças devia pousar: [{pontos, topo, materia}], um por pé.
func _pes(l: Array[Peca], grupo: int, baixo: float) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var pau := l.any(func(x: Peca) -> bool: return x.grupo == grupo and x.caixa.position.y < baixo + 0.3 and x.materia in [0, KitRuina.TABUA])
	for x in l:
		if x.grupo != grupo or x.caixa.position.y > baixo + (2.5 if pau else 1.2):
			continue
		var c := x.caixa
		var pontos := x.base.duplicate()
		if pontos.is_empty():
			pontos = PackedVector2Array([Vector2(c.position.x, c.position.z), Vector2(c.end.x, c.position.z), Vector2(c.end.x, c.end.z), Vector2(c.position.x, c.end.z)])
		var eu := {"pontos": Array(pontos), "topo": c.position.y, "materia": x.materia, "caixa": c.grow(0.3)}
		for i in range(r.size() - 1, -1, -1):
			if pau or (r[i].caixa as AABB).intersects(eu.caixa):
				(eu.pontos as Array).append_array(r[i].pontos)
				eu.topo = minf(eu.topo, r[i].topo)
				eu.caixa = (eu.caixa as AABB).merge(r[i].caixa)
				r.remove_at(i)
		r.append(eu)
	for eu in r: # o pé apanha a grossura do que vem logo acima, e não só a ponta mais baixa
		var roda := (eu.caixa as AABB).grow(0.1)
		for x in l:
			if x.grupo == grupo:
				for w in x.perna:
					if w.y < roda.end.y + 2.0 and roda.has_point(Vector3(w.x, roda.position.y + 0.5, w.z)):
						(eu.pontos as Array).append(Vector2(w.x, w.z))
		eu.pontos = PackedVector2Array(eu.pontos)
	return r


## Põe uma peça por baixo deste ponto da base? (outra parede, um embasamento)
func _apoiado(l: Array[Peca], g: Dictionary, eu: int, p: Vector2, y: float, folga: float) -> bool:
	for b: int in g.get(Vector2i(floori(p.x / CASA), floori(p.y / CASA)), []):
		if b == eu:
			continue
		var c := l[b].caixa
		if c.position.x - 0.1 <= p.x and c.end.x + 0.1 >= p.x and c.position.z - 0.1 <= p.y and c.end.z + 0.1 >= p.y and c.position.y < y - folga * 0.5 and c.end.y > y - folga * 0.5:
			return true
	return false


## Tudo o que está mal num bloco: {chunk, pecas, caixas, problemas: [{codigo, onde, medida, peca}]}.
func audit_chunk(k: Vector2i) -> Dictionary:
	var area := manifesto.area_de(k)
	var l := pecas_em(area.grow(MARGEM))
	var g := _agrupa(l)
	var problemas: Array[Dictionary] = []
	var firme := {}
	var tamanho := {}
	var livre := {}
	for x in l:
		firme[x.grupo] = minf(firme.get(x.grupo, INF), x.folga)
		tamanho[x.grupo] = (tamanho[x.grupo] as AABB).merge(x.caixa) if tamanho.has(x.grupo) else x.caixa
	# construções no ar
	for q: int in firme:
		var c: AABB = tamanho[q]
		var m := c.get_center()
		var fino := minf(c.size.x, minf(c.size.y, c.size.z)) < 0.2 # pano, corda, bandeira
		if fino or firme[q] < 0.25 or maxf(c.size.x, maxf(c.size.y, c.size.z)) < 1.5 or not area.has_point(Vector2(m.x, m.z)):
			continue
		if m.y < MapaMundo.MAR + 4.0 and mapa.chao(m.x, m.z) < MapaMundo.MAR or _paira(m) or _na_ponte(m, 6.0):
			continue
		livre[q] = true
		problemas.append({"codigo": "FLOATING_STRUCTURE", "onde": m, "medida": firme[q], "caixa": c, "pes": _pes(l, q, c.position.y)})
	var perto := caixas_em(area.grow(2.0))
	var solido := {}
	for c in perto:
		for q in _casas(c, 0.4):
			(solido.get_or_add(q, []) as Array).append(c)
	for i in l.size():
		var x := l[i]
		var m := x.meio()
		if not area.has_point(Vector2(m.x, m.z)) or livre.has(x.grupo):
			continue
		var largo := maxf(x.caixa.size.x, x.caixa.size.z)
		# base aberta
		if x.materia != ROCHA and x.caixa.size.y > 1.0 and largo > 1.0 and x.folga < 0.3 and not _na_ponte(m, 9.0) and not _paira(m):
			var pior := 0.0
			for j in x.base.size():
				var f := x.base_folga[j]
				if f > maxf(pior, 0.3) and f < 6.0 and not _apoiado(l, g, i, x.base[j], x.caixa.position.y, f):
					pior = f
			if pior > 0.3:
				problemas.append({"codigo": "OPEN_BASE", "onde": m, "medida": pior, "peca": x})
		# parede sem corpo
		if x.caixa.size.y > 2.2 and minf(x.caixa.size.x, x.caixa.size.z) > 0.5 and x.folga < 0.4:
			var y := mapa.chao(m.x, m.z) + 1.0
			if x.caixa.position.y < y and x.caixa.end.y > y and not _tem_corpo(solido, x.caixa):
				problemas.append({"codigo": "MISSING_ACTIVE_COLLISION", "onde": m, "medida": x.caixa.size.y, "peca": x})
	for f in frestas(caixas_em(area.grow(2.0), true)):
		var m := (f[2] as AABB).get_center()
		if area.has_point(Vector2(m.x, m.z)):
			problemas.append({"codigo": "WALL_GAP", "onde": m, "medida": f[3], "caixa": f[2]})
	return {"chunk": WorldManifest.nome_de(k), "pecas": l.size(), "caixas": perto.size(), "problemas": problemas}


static func _tem_corpo(solido: Dictionary, c: AABB) -> bool:
	var a := c.grow(0.3)
	for q in _casas(c, 0.0):
		for b: AABB in solido.get(q, []):
			if a.intersects(b):
				return true
	return false


## As caixas sólidas desta área, sem repetidas. `so_altas`: só os muros, que também param a câmara.
func caixas_em(area: Rect2, so_altas := false) -> Array[AABB]:
	var r: Array[AABB] = []
	var visto := {}
	var a := RelevoMundo.casa(Vector3(area.position.x, 0, area.position.y)).clamp(Vector2i.ZERO, Vector2i(MapaMundo.CASAS - 1, MapaMundo.CASAS - 1))
	var b := RelevoMundo.casa(Vector3(area.end.x, 0, area.end.y)).clamp(Vector2i.ZERO, Vector2i(MapaMundo.CASAS - 1, MapaMundo.CASAS - 1))
	var l := mapa.d.caixas
	for k in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1):
			var n := k * MapaMundo.CASAS + i
			for q in range(mapa.d.caixas_em[n], mapa.d.caixas_em[n + 1]):
				var o := q * 7
				if so_altas and l[o + 6] < 0.5:
					continue
				var c := AABB(Vector3(l[o], l[o + 2], l[o + 4]), Vector3(l[o + 1] - l[o], l[o + 3] - l[o + 2], l[o + 5] - l[o + 4]))
				var chave := Vector3i(c.get_center() * 20.0)
				if not visto.has(chave):
					visto[chave] = true
					r.append(c)
	return r


## Frestas de 3 a 70 cm entre dois muros altos, sem nada a tapá-las: [a, b, caixa da fresta, largura].
func frestas(l: Array[AABB]) -> Array[Array]:
	return acha_frestas(l, mapa.chao)


static func acha_frestas(l: Array[AABB], chao: Callable) -> Array[Array]:
	var r: Array[Array] = []
	var g := {}
	var altos: Array[AABB] = []
	for c in l:
		if c.size.y > 1.7 and maxf(c.size.x, c.size.z) > 0.5: # um poste não é um muro
			for q in _casas(c, 0.4):
				(g.get_or_add(q, []) as Array).append(altos.size())
			altos.append(c)
	var visto := {}
	for i in altos.size():
		var a := altos[i]
		for q in _casas(a, 0.4):
			for j: int in g[q]:
				if j == i or visto.has(Vector2i(i, j)):
					continue
				visto[Vector2i(i, j)] = true
				var b := altos[j]
				for e: int in [0, 2]:
					var o: int = 2 - e
					var vao := b.position[e] - a.end[e]
					if vao < 0.03 or vao > 0.7:
						continue
					var p0 := maxf(a.position[o], b.position[o])
					var p1 := minf(a.end[o], b.end[o])
					var y0 := maxf(a.position.y, b.position.y)
					var y1 := minf(a.end.y, b.end.y)
					if p1 - p0 < 0.3 or y1 - y0 < 1.8 or y1 < float(chao.call(a.end.x, a.end.z)) + 1.0:
						continue
					var c := AABB()
					c.position[e] = a.end[e] - 0.25
					c.size[e] = vao + 0.5
					c.position[o] = p0
					c.size[o] = p1 - p0
					c.position.y = y0
					c.size.y = y1 - y0
					# já tapada por outra caixa?
					var meio := c.get_center()
					var tapa := false
					for w: int in g.get(Vector2i(floori(meio.x / CASA), floori(meio.z / CASA)), []):
						if w != i and w != j and altos[w].grow(0.02).has_point(meio):
							tapa = true
							break
					if not tapa:
						r.append([a, b, c, vao])
	return r


## Só para blocos ativos: o chão sólido tem de estar onde se vê. Lança raios de `passo` em `passo` metros.
func audita_chao(k: Vector2i, espaco: PhysicsDirectSpaceState3D, dentro: Callable, passo := 16.0) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var a := manifesto.area_de(k)
	for i in int(a.size.x / passo):
		for j in int(a.size.y / passo):
			var p := Vector3(a.position.x + (i + 0.37) * passo, 0, a.position.y + (j + 0.61) * passo)
			if not dentro.call(p):
				continue
			if not _pisa(p, espaco) and not _pisa(p + Vector3(0.07, 0, 0.05), espaco): # um raio pode cair na aresta exata
				r.append({"codigo": "MISSING_ACTIVE_COLLISION", "onde": Vector3(p.x, mapa.chao(p.x, p.z), p.z), "medida": 1.0})
	return r


func _pisa(p: Vector3, espaco: PhysicsDirectSpaceState3D) -> bool:
	var y := mapa.chao(p.x, p.z)
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 0.6, p.z), Vector3(p.x, y - 1.0, p.z), 1)
	q.hit_from_inside = true
	var h := espaco.intersect_ray(q)
	return not h.is_empty() and (h.position as Vector3).y >= y - 0.05


static func conta(problemas: Array) -> Dictionary:
	var r := {}
	for p: Dictionary in problemas:
		r[p.codigo] = int(r.get(p.codigo, 0)) + 1
	return r


static func relatorio(a: Dictionary) -> String:
	var c := conta(a.problemas)
	return "%s: %d peças, %d caixas, %s" % [a.chunk, a.pecas, a.caixas, "sem problemas" if c.is_empty() else ", ".join(c.keys().map(func(x: String) -> String: return "%s %d" % [x, c[x]]))]
