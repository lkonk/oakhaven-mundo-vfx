extends RefCounted
## A zona inicial (chunk_0_0): manifesto, chegada, abertura, caminho a pé e a cavalo, sentinelas, arcas, queda antes e depois da fogueira.
## Argumentos: HEROI PARTE. Partes: abre (menu e abertura), quedas, pe, sela, sitios (sentinelas, arcas, casas, fogueira).
var r; var j
var falhas := 0
const CAMINHO := [[-335, -276], [-341, -254], [-334, -232], [-324, -210], [-320, -190], [-320, -170], [-320, -156], [-320, -120], [-320, -90], [-320, -40], [-320, 20], [-320, 62], [-321, 104]]


func ve(nome: String, ok: bool, extra := "") -> void:
	print("LOG ", "ok   " if ok else "FALHA ", nome, "" if extra == "" else "  (" + extra + ")")
	if not ok: falhas += 1


func clica(nome: String) -> void:
	var l: Array = j.painel._pag.get("itens", [])
	for i in l.size():
		if String(l[i].nome).begins_with(nome):
			j.painel._faz(i)
			return
	ve("botão " + nome, false)


## Anda pelos pontos dados. Devolve onde encalhou, ou vazio.
func anda(pts: Array, monta: bool) -> String:
	var h = j.heroi
	for q in pts:
		var alvo := Vector3(q[0], 0, q[1]); var melhor := INF; var sem := 0
		while true:
			var falta: Vector3 = (alvo - h.global_position) * Vector3(1, 0, 1)
			if falta.length() < (4.0 if monta else 1.5): break
			h.folego = 100.0; h.vida = h.vida_max
			var w = Basis(Vector3.UP, -j.camara.vista()) * falta.normalized()
			j.hud.comandos.vara = Vector2(w.x, w.z) * 1.3
			await r.process_frame
			if falta.length() < melhor - 0.05: melhor = falta.length(); sem = 0
			else: sem += 1
			if sem > 90:
				j.hud.comandos.vara = Vector2.ZERO
				return "encalhou em %s a caminho de %s" % [h.global_position.snappedf(0.1), alvo]
	j.hud.comandos.vara = Vector2.ZERO
	return ""


func corre() -> void:
	var a = r.args()
	var parte: String = a[3] if a.size() > 3 else "abre"
	SaveManager.apaga()
	if parte != "abre":
		var p = Partida.new(); p.heroi = a[2]; p.xp = 10; p.onde = "desembarque"
		j.painel._vai(p)
		while not j.a_correr: await r.q(1)
		p.relogio = 5.0; j.impacto.ligado = false
		j.heroi.set_physics_process(true)
		if parte != "sitios":
			j.mestre.recolhe_tudo()
			j.mestre.process_mode = Node.PROCESS_MODE_DISABLED
	await call(parte)
	SaveManager.apaga()
	print("LOG falhas: ", falhas)


func abre() -> void:
	var m := WorldManifest.atual()
	ve("manifesto sem erros", m.confere().is_empty(), ", ".join(m.confere()))
	ve("chunk_0_0 é o da chegada", WorldManifest.nome_de(m.chunk_de(m.spawn_transform.origin)) == "chunk_0_0" and m.chunk_de(Vector3(-460, 0, -330)) == Vector2i(-1, -1))
	j.painel.inicio(); clica("Nova jornada"); await r.q(3)
	j.painel._heroi(false, 2); await r.q(2)
	clica("Escolher"); await r.q(2)
	clica("Sentinela"); await r.q(2)
	clica("Começar")
	var planos := 0; var t := 0; var fita: AberturaCalcada
	while not j.a_correr and t < 1000:
		await r.q(1)
		for n in j.get_children(): if n is AberturaCalcada: fita = n
		if is_instance_valid(fita): planos = maxi(planos, fita._i + 1)
		t += 1
	ve("a abertura mostra os três planos e acaba", j.a_correr and planos >= 3, "%d planos em %.0f s" % [planos, t / 30.0])
	var h = j.heroi; var p = j.partida
	h.set_physics_process(true); j.impacto.ligado = false; p.relogio = 5.0
	await r.q(10)
	ve("chega-se à praia", (h.global_position - m.spawn_transform.origin).length() < 1.5 and h.is_on_floor(), str(h.global_position.snappedf(0.1)))
	ve("o ecrã volta ao jogador", j.hud.visible and j.camara.is_processing())
	ve("ainda sem fogueira", not p.acendeu_chegada() and p.onde == "desembarque")
	# um toque salta a abertura
	SaveManager.apaga()
	var n2 = Partida.new(); n2.heroi = "gaspar"; n2.onde = m.spawn_place
	j.painel._vai(n2); await r.q(2); t = 0
	while not j.a_correr and t < 1000:
		await r.q(1); t += 1
		for x in j.get_children(): if x is AberturaCalcada and x.is_processing(): x._pressa = true
	ve("um toque salta a abertura", t < 240, "%.1f s" % (t / 30.0))


func quedas() -> void:
	var m := WorldManifest.atual(); var h = j.heroi; var p = j.partida
	ve("ainda sem fogueira", not p.acendeu_chegada() and p.onde == "desembarque")
	await j.muda_para(Vector3(-334, 0, -232), 0.0)
	h.vida = 0.0; j.caiu_heroi(); await r.q(5)
	while not j.a_correr: await r.q(1)
	ve("quem cai antes da fogueira volta à praia", (h.global_position - m.spawn_transform.origin).length() < 2.0, str(h.global_position.snappedf(0.1)))
	await j.muda_para(Vector3(-318.4, 0, -149), 0.0)
	j._fogueira("desembarque"); await r.q(12); j.painel._retoma(); await r.q(3)
	ve("a fogueira fica acesa", p.acendeu_chegada())
	h.vida = 0.0; j.caiu_heroi(); await r.q(5)
	while not j.a_correr: await r.q(1)
	ve("depois dela volta-se à fogueira", Vector2(h.global_position.x + 320, h.global_position.z + 150).length() < 4.0, str(h.global_position.snappedf(0.1)))
	SaveManager.grava()
	var lida = SaveManager.le()
	ve("a partida guarda a chegada", lida != null and lida.acendeu_chegada() and lida.onde == "desembarque")


func pe() -> void:
	var e := await anda(CAMINHO, false)
	ve("da praia à terra firme a pé", e == "", e)
	ve("fica-se por cima da ponte e do chão", j.heroi.global_position.y > MapaMundo.MAR + 0.5, "y %.1f" % j.heroi.global_position.y)


func sela() -> void:
	var h = j.heroi
	await j.muda_para(Vector3(-335, 0, -262), PI)
	j.montaria.poe(h.global_position, PI); h.monta(); await r.seg(0.8)
	var e := await anda(CAMINHO.slice(1), true)
	ve("da praia à terra firme a cavalo", e == "" and h.estado == 12, e)


func sitios() -> void:
	var h = j.heroi
	for id in ["desembarque", "travessia"]:
		for b in j._lugar(id).bando:
			await j.muda_para(Vector3(b[1], 0, b[2] - 3.0), 0.0)
			var c: Vector3 = j.chao_de(Vector3(b[1], j.mundo.altura(b[1], b[2]) + 1.5, b[2]))
			var f := SphereShape3D.new(); f.radius = 0.4
			var pq := PhysicsShapeQueryParameters3D.new(); pq.shape = f; pq.transform.origin = c + Vector3(0, 1.0, 0); pq.collision_mask = 1
			ve("%s em %s, %s tem chão e espaço" % [b[0], b[1], b[2]], c.y > 0.2 and h.get_world_3d().direct_space_state.intersect_shape(pq, 1).is_empty(), "chão %.1f" % c.y)
	j.mestre.recolhe_tudo()
	j.mestre.process_mode = Node.PROCESS_MODE_DISABLED
	for a in j.mundo.arcas:
		if Vector2(a.global_position.x + 320, a.global_position.z + 192).length() > 115.0: continue
		var perto := false
		for g in 12:
			var o: Vector3 = a.global_position + Vector3(cos(g * TAU / 12), 0, sin(g * TAU / 12)) * 1.3
			await j.muda_para(o, 0.0)
			if absf(h.global_position.y - a.global_position.y) < 0.8 and "arca" in str(j._procura_usavel()).to_lower():
				perto = true
				break
		ve("arca %s ao alcance" % a.id, perto, str(a.global_position.snappedf(0.1)))
	for d in [["capela", Vector2(-276, -190), Vector2(-277.5, -213)], ["torre de vigia", Vector2(-379, -211.8), Vector2(-388, -213.6)]]:
		await j.muda_para(Vector3(d[1].x, 0, d[1].y), 0.0)
		var e := await anda([[d[2].x, d[2].y]], false)
		ve("entra-se na " + d[0], e == "", e)
