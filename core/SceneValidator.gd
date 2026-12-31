class_name SceneValidator
extends RefCounted
## Controlo de qualidade do mundo montado. Cada prova devolve uma linha por problema; vazio = passou.
## Corre com `ferramentas/testes/valida.gd`. O jogo em andamento nunca a chama.

const LEITURA_MIN := MestreCalcada.LEITURA

const PROVAS: Array[String] = ["estradas", "sitios", "gente", "contratos", "leitura", "camara"]


## Uma prova pelo nome. Devolve o que está errado.
static func prova(qual: String, j: JogoCalcada) -> PackedStringArray:
	match qual:
		"estradas":
			return estradas(j.mundo)
		"sitios":
			return sitios(j.mundo)
		"gente":
			return gente()
		"contratos":
			return contratos(j)
		"leitura":
			return leitura()
		"camara":
			return camara(j)
	return PackedStringArray(["não há prova com o nome " + qual])


## Todas as estradas se sobem a pé e a cavalo, e nenhuma passa por baixo de água fora das pontes.
static func estradas(w: MundoCalcada) -> PackedStringArray:
	var r := PackedStringArray()
	for e: Array in w.mapa.d.mundo.estradas:
		for s in range(1, e.size()):
			var a := Vector2(e[s - 1][0], e[s - 1][1])
			var b := Vector2(e[s][0], e[s][1])
			var n := maxi(int(a.distance_to(b) / 2.0), 1)
			var antes := w.altura(a.x, a.y)
			for i in range(1, n + 1):
				var p := a.lerp(b, float(i) / n)
				var h := w.altura(p.x, p.y)
				var passo := a.distance_to(b) / n
				if passo > 0.5 and absf(h - antes) / passo > 1.0:
					r.append("degrau de %.1f m em (%.0f, %.0f)" % [absf(h - antes), p.x, p.y])
				if h < MapaMundo.MAR - 1.0:
					r.append("debaixo de água em (%.0f, %.0f), %.1f m" % [p.x, p.y, h])
				antes = h
	return r


## Arcas, inimigos, folhas, colheitas e fogueiras em chão firme, seco e fora das paredes.
static func sitios(w: MundoCalcada) -> PackedStringArray:
	var r := PackedStringArray()
	for l in LugaresCalcada.LISTA:
		for b: Array in l.bando:
			_sitio(r, w, "%s de %s" % [b[0], l.id], b[1], b[2])
		for s: Dictionary in l.get("senhores", []):
			_sitio(r, w, "senhor de " + String(l.id), s.x, s.z)
		if l.has("fogueira"):
			_sitio(r, w, "fogueira de " + String(l.id), l.fogueira.x, l.fogueira.y)
	for i in LugaresCalcada.FOLHAS.size():
		_sitio(r, w, "folha %d" % (i + 1), LugaresCalcada.FOLHAS[i][0], LugaresCalcada.FOLHAS[i][1])
	for c in LugaresCalcada.COLHEITAS:
		_sitio(r, w, String(c[0]), c[1], c[2])
	return r


static func _sitio(r: PackedStringArray, w: MundoCalcada, nome: String, x: float, z: float) -> void:
	var p := w.pousa(x, z, 0.8)
	if p.y < MapaMundo.MAR - 1.2:
		r.append("%s debaixo de água em (%.0f, %.0f)" % [nome, x, z])
	if w.mapa.normal(p.x, p.z).y < 0.72:
		r.append("%s numa parede em (%.0f, %.0f)" % [nome, x, z])


## Quem os lugares pedem existe: ficha com números e figura no Elenco.
static func gente() -> PackedStringArray:
	var r := PackedStringArray()
	var l := {}
	for q in LugaresCalcada.LISTA:
		for b: Array in q.bando:
			l[b[0]] = q.id
		for s: Dictionary in q.get("senhores", []):
			l[s.quem] = q.id
	for t: String in LugaresCalcada.RONDA:
		for q: String in LugaresCalcada.RONDA[t]:
			l[q] = t
	for q: String in l:
		if not ResourceLoader.exists(MestreCalcada.PASTA % q):
			r.append("%s (%s) não tem ficha" % [q, l[q]])
		elif not Elenco.LISTA.has(q):
			r.append("%s (%s) não tem figura" % [q, l[q]])
		else:
			var a := MestreCalcada.ficha(q).arquetipo
			if a == null or a.patterns.is_empty():
				r.append("%s não tem golpes" % q)
				continue
			for p in a.patterns:
				for g in p.combo_steps:
					if g.has("chama") and not ResourceLoader.exists(MestreCalcada.PASTA % g.chama):
						r.append("%s chama %s, que não existe" % [q, g.chama])
	return r


## Pivô no chão e encaixes nas mãos, nas costas e na ponta da arma.
static func contratos(j: JogoCalcada) -> PackedStringArray:
	var r := PackedStringArray()
	for q: String in Elenco.LISTA:
		if not Elenco.LISTA[q].has("modelo"): # bicho, sem mãos nem armas
			continue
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
		if c.arquetipo == null:
			r.append("%s não tem arquétipo" % c.quem)
			continue
		for p in c.arquetipo.patterns:
			if not p.fere():
				continue
			# a fúria apressa 15 %, sem nunca passar da leitura
			if maxf(p.telegraph_sec / 1.15, EnemyBrainFSM.LEITURA) < LEITURA_MIN - 0.001 or p.telegraph_sec < LEITURA_MIN:
				r.append("%s, %s: aviso de %.2f s" % [c.quem, p.id, p.telegraph_sec])
			for g in p.combo_steps:
				for i in range(1, (g.bate as Array).size()):
					var entre := (float(g.bate[i]) - float(g.bate[i - 1])) / (float(g.ritmo) * 1.15)
					if entre < EnemyBrainFSM.LEITURA_SERIE:
						r.append("%s, %s: %.2f s entre pancadas" % [c.quem, p.id, entre])
				if g.has("area") and float(g.area.demora) + float(p.telegraph_sec) < 0.9:
					r.append("%s, %s: marca no chão curta demais" % [c.quem, p.id])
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
		q.collision_mask = RelevoMundo.CAMADA_CAMARA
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
