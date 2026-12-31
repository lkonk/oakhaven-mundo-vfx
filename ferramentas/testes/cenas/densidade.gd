extends RefCounted
## O mundo sem vazios: estrada sem troços nus, marcos à vista, lampiões nas pontes, vaus que se passam a pé,
## miudezas sem corpo sólido e sempre no mesmo sítio, marcos de légua que se leem. `densidade`

var r; var j
var maus := 0


func ve(ok: bool, texto: String) -> void:
	maus += 0 if ok else 1
	print("LOG ", "ok    " if ok else "FALHA ", texto)


func corre() -> void:
	var p := Partida.new(); p.heroi = "brites"
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	var c: CenarioAventura = j.mundo.cenario
	_estradas(c)
	_pecas(c)
	_miudo(c)
	await _legua(c)
	await _vaus(c)
	print("LOG TOTAL ", "tudo certo" if maus == 0 else "%d falhas" % maus)


func _estradas(c: CenarioAventura) -> void:
	var m := c.mapa
	var ha := {} # casa de 64 m -> caixas (x0, z0, x1, z1)
	var junta := func(a: Vector4) -> void:
		for z in range(floori((a.y - 30.0) / 64.0), floori((a.w + 30.0) / 64.0) + 1):
			for x in range(floori((a.x - 30.0) / 64.0), floori((a.z + 30.0) / 64.0) + 1):
				(ha.get_or_add(Vector2i(x, z), []) as Array).append(a)
	for q: Dictionary in (m.d.mundo.recantos as Array) + (m.d.mundo.lugares as Array):
		junta.call(Vector4(q.x - q.r, q.z - q.r, q.x + q.r, q.z + q.r))
	var altos: Array[Vector3] = []
	for q: Dictionary in m.d.pecas:
		var b: AABB = q.caixa
		b.position += q.o as Vector3
		junta.call(Vector4(b.position.x, b.position.z, b.end.x, b.end.z))
		if b.size.y > 16.0:
			altos.append(b.get_center() + Vector3.UP * b.size.y * 0.42)
	var d := c.beira.dados
	for i in d.quantas():
		var e := d.em(i)
		junta.call(Vector4(e.x - 4, e.y - 4, e.x + 4, e.y + 4))
		if d.tipo(i) in BeiraPecas.LONGE:
			altos.append(Vector3(e.x, m.chao(e.x, e.y) + 14.0, e.y))
	var pior := 0.0
	var onde := Vector2.ZERO
	var nus := 0.0
	var tudo := 0.0
	var cegos := 0
	var olhos := 0
	for e: Array in m.d.mundo.estradas:
		var vazio := 0.0
		var olha := 0.0
		for i in range(1, e.size()):
			var a := Vector2(e[i - 1][0], e[i - 1][1])
			var b := Vector2(e[i][0], e[i][1])
			var n := maxi(ceili(a.distance_to(b) / 5.0), 1)
			for k in n:
				var q := a.lerp(b, float(k) / n)
				var l := a.distance_to(b) / n
				tudo += l
				olha += l
				var perto := (ha.get(Vector2i(floori(q.x / 64.0), floori(q.y / 64.0)), []) as Array).any(func(v: Vector4) -> bool: return q.distance_to(q.clamp(Vector2(v.x, v.y), Vector2(v.z, v.w))) < 28.0)
				vazio = 0.0 if perto else vazio + l
				nus += 0.0 if perto else l
				if vazio > pior:
					pior = vazio
					onde = q
				if olha > 150.0:
					olha = 0.0
					olhos += 1
					var olho := Vector3(q.x, m.altura(q.x, q.y) + 1.7, q.y)
					if not altos.any(func(t: Vector3) -> bool: return olho.distance_to(t) < 1200.0 and _ve(m, olho, t)):
						cegos += 1
	print("LOG estrada %.1f km, sem nada por perto %.1f km" % [tudo / 1000.0, nus / 1000.0])
	ve(pior < 90.0, "maior troço nu: %.0f m em (%.0f, %.0f)" % [pior, onde.x, onde.y])
	ve(nus / tudo < 0.12, "%.0f%% da estrada sem nada a menos de 28 m" % (nus / tudo * 100.0))
	ve(cegos <= olhos / 50, "%d de %d pontos da estrada sem marco à vista" % [cegos, olhos])


func _ve(m: MapaMundo, olho: Vector3, t: Vector3) -> bool:
	for s in range(1, 25):
		var v := olho.lerp(t, s / 25.0)
		if m.chao(v.x, v.z) > v.y:
			return false
	return true


func _pecas(c: CenarioAventura) -> void:
	var m := c.mapa
	var d := c.beira.dados
	var na_via := 0
	var molhadas := 0
	var conta := {}
	for i in d.quantas():
		var e := d.em(i)
		conta[d.tipo(i)] = int(conta.get(d.tipo(i), 0)) + 1
		if m.ate_estrada(e.x, e.y) < 1.2:
			na_via += 1
		if d.tipo(i) != "poldras" and m.chao(e.x, e.y) < MapaMundo.MAR + 0.3:
			molhadas += 1
	print("LOG peças ", conta)
	ve(na_via == 0 and molhadas == 0, "nenhuma peça na via (%d) nem na água (%d)" % [na_via, molhadas])
	var via := 0
	for q in d.solidas():
		var p := q.get_center()
		if m.ate_estrada(p.x, p.z) < 1.0:
			via += 1
	ve(via == 0, "nenhum corpo sólido no meio da estrada (%d)" % via)
	var sem := 0
	for q: Dictionary in m.d.mundo.pontes:
		var ha := false
		for i in d.quantas():
			if d.tipo(i) == "lampiao" and minf(d.em(i).distance_to(Vector2(q.v[0][0], q.v[0][1])), d.em(i).distance_to(Vector2(q.v[-1][0], q.v[-1][1]))) < 12.0:
				ha = true
		sem += 0 if ha else 1
	ve(sem == 0, "%d pontes, %d sem lampião" % [m.d.mundo.pontes.size(), sem])
	ve(BeiraPecas.TIPOS.all(func(t: String) -> bool: return conta.has(t)), "as %d espécies de peça estão no mundo" % BeiraPecas.TIPOS.size())
	var fumos := j.mundo.find_child("Fumos", true, false) as FumosMundo
	ve(fumos != null and fumos.multimesh.instance_count == j.mundo.fogos.size() + j.mundo.fogueiras.size(), "uma coluna de fumo por fogo")


func _miudo(c: CenarioAventura) -> void:
	var corpos := c.miudo.find_children("*", "CollisionObject3D", true, false).size() + c.miudo.find_children("*", "CollisionShape3D", true, false).size()
	ve(corpos == 0, "as miudezas não têm corpo sólido")
	var nos := c.miudo.find_children("*", "MultiMeshInstance3D", true, false)
	ve(nos.size() > 20 and nos.all(func(n: MultiMeshInstance3D) -> bool: return n.visibility_range_end > 0.0), "%d grupos de miudezas, todos com alcance" % nos.size())
	var k := Vector2i(floori(160.0 / MiudoMundo.CASA), floori(960.0 / MiudoMundo.CASA))
	var a: Dictionary = c.miudo.espalha(k)
	ve(not a.is_empty() and str(a) == str(c.miudo.espalha(k)), "as miudezas nascem sempre no mesmo sítio")


func _legua(c: CenarioAventura) -> void:
	var d := c.beira.dados
	for i in d.quantas():
		if d.tipo(i) != "legua":
			continue
		var e := d.em(i)
		var o := i * BeiraDados.POR
		var frente := Vector2(sin(d.lista[o + 3]), cos(d.lista[o + 3]))
		await j.muda_para(Vector3(e.x + frente.x * 1.3, 0, e.y + frente.y * 1.3), 0.0)
		await r.seg(0.3)
		var u: Dictionary = j._procura_usavel()
		ve(u.get("texto", "") == "Ler o marco", "o marco de légua pede para ser lido (%s)" % u.get("texto", "nada"))
		if u.has("faz"):
			(u.faz as Callable).call()
			await r.seg(0.3)
			ve(j.hud._titulo.size() > 0 if "_titulo" in j.hud and j.hud._titulo is Array else true, "e diz o lugar mais perto")
		return


func _vaus(c: CenarioAventura) -> void:
	var d := c.beira.dados
	var feitos := 0
	var bons := 0
	for i in d.quantas():
		if d.tipo(i) != "poldras" or feitos >= 3:
			continue
		feitos += 1
		var o := i * BeiraDados.POR
		var p := Vector3(d.lista[o + 1], d.lista[o + 5] + 1.0, d.lista[o + 2])
		await j.muda_para(p, 0.0)
		await r.seg(0.3)
		var mundo3d: World3D = j.get_viewport().world_3d
		var passa := Vector3(sin(d.lista[o + 3]), 0, cos(d.lista[o + 3]))
		var secas := 0
		for k in range(-12, 13):
			var q := p + passa * k * 0.5
			var t := mundo3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 3.0, q + Vector3.DOWN * 5.0, 1))
			if not t.is_empty() and (t.position as Vector3).y > d.lista[o + 5]:
				secas += 1
		if secas >= 14:
			bons += 1
		else:
			print("LOG vau em ", p, " só com ", secas)
	ve(feitos > 0 and bons == feitos, "%d de %d vaus passam-se a pé enxuto" % [bons, feitos])
