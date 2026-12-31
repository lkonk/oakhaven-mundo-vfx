extends RefCounted
## O jeito de lutar de cada inimigo: tabelas, escolha, relógio do golpe, lugares na luta e o corpo a obedecer.
## Partes: tabelas, escolha, relogio, lugares, corpo, todos (tudo por omissão).
var r; var j; var h; var p
var mal := 0
const S = EnemyBrainFSM.S
func ve(n: String, sim: bool, mais := "") -> void:
	if not sim: mal += 1
	print("LOG ", "ok   " if sim else "FALHA ", n, " ", mais)
func fichas() -> Array:
	var l := []
	for f in DirAccess.get_files_at("res://data/inimigos"):
		if f.trim_suffix(".remap").ends_with(".tres"): l.append(load("res://data/inimigos/" + f.trim_suffix(".remap")))
	return l
func tabelas():
	var sem := []; var iguais := []; var mudos := []; var curtos := []; var vistos := {}; var jeitos := {}
	var clipes := {}
	for c in fichas():
		var a: EnemyArchetype = c.arquetipo
		if a == null or a.patterns.size() < 3 or String(a.enemy_id) != c.quem: sem.append(c.quem); continue
		var chave := str(a.patterns.map(func(q): return [q.kind, q.min_range, q.max_range, q.telegraph_sec, q.combo_steps]))
		if vistos.has(chave): iguais.append([c.quem, vistos[chave]])
		vistos[chave] = c.quem
		var jeito := str([a.preferred_distance, a.strafe_speed_mult, a.footsies_m, a.flank_bias, a.kite_distance, a.turn_rate, a.pause_sec, a.guard_ratio])
		if jeitos.has(jeito): iguais.append([c.quem, jeitos[jeito], "jeito"])
		jeitos[jeito] = c.quem
		var ids := {}
		for q in a.patterns:
			if ids.has(q.id) or q.combo_steps.is_empty(): mudos.append("%s/%s" % [c.quem, q.id])
			ids[q.id] = true
			var alcanca: float = q.chega() + 0.65
			if q.fere() and q.kind in [EnemyPattern.Kind.MELEE, EnemyPattern.Kind.COMBO, EnemyPattern.Kind.SLAM, EnemyPattern.Kind.GAP_CLOSER] and not q.combo_steps[0].has("area") and q.max_range > alcanca: curtos.append("%s/%s %.1f>%.1f" % [c.quem, q.id, q.max_range, alcanca])
			for g in q.combo_steps:
				for k in ["a", "ritmo", "bate", "fim", "forca"]:
					if not g.has(k): mudos.append("%s/%s sem %s" % [c.quem, q.id, k])
				clipes.get_or_add(c.fera if c.fera != "" else "gente", {})[g.a] = "%s/%s" % [c.quem, q.id]
		# a qualquer distância entre encostado e o seu golpe mais longo há sempre alguma coisa a fazer
		var sel := PatternSelector.new()
		var longe := 0.0
		for q in a.patterns:
			if q.fere() and q.phase_min == 1: longe = maxf(longe, q.max_range)
		for k in 12:
			var d := lerpf(0.8, longe - 0.1, k / 11.0)
			if sel.escolhe(a, d, 1.0, 0.0, 0.5) == null: mudos.append("%s sem golpe a %.1f m" % [c.quem, d])
	ve("os 33 têm o seu arquétipo, com três golpes ou mais", sem.is_empty() and fichas().size() == 33, "%d %s" % [fichas().size(), sem])
	ve("não há dois com os mesmos golpes nem o mesmo andar", iguais.is_empty(), str(iguais))
	ve("golpes completos, e nenhum buraco de distância", mudos.is_empty(), str(mudos))
	ve("nenhum golpe promete mais do que chega", curtos.is_empty(), str(curtos))
	var falta := []
	var g := Figura.new(); j.add_child(g)
	for n in clipes.gente:
		if not g.arvore.has_animation(n): falta.append(n)
	g.free()
	for q in clipes:
		if q == "gente": continue
		var b := BichoVivo.new(); j.add_child(b); b.prepara({"gargula": "draco"}.get(q, q))
		for n in clipes[q]:
			if not b.dados.clipes.has(n): falta.append("%s %s" % [q, n])
		b.free()
	ve("todos os gestos existem", falta.is_empty(), str(falta))
	ve("todos os avisos se leem", SceneValidator.leitura().is_empty(), str(SceneValidator.leitura()))
	var fonte := FileAccess.get_file_as_string("res://entities/enemies/inimigo_calcada.gd")
	var nomes := fichas().filter(func(c): return fonte.count('"%s"' % c.quem) > 0).map(func(c): return c.quem)
	var so_historia := ["afogado", "casco", "lanceiro", "rastejo", "sineiro"] # as escolhas das histórias, não o combate
	ve("o corpo não conhece nomes", nomes.all(func(n): return n in so_historia), str(nomes))
func escolha():
	var a: EnemyArchetype = MestreCalcada.ficha("reflexo").arquetipo; var sel := PatternSelector.new()
	var conta := {}; var seguidos := 0; var antes := &""
	seed(7)
	for i in 400:
		var q := sel.escolhe(a, 2.6, 1.0, i * 3.0, randf())
		conta[q.id] = conta.get(q.id, 0) + 1; seguidos += int(q.id == antes); antes = q.id; sel.usou(q, i * 3.0)
	ve("varia, e quase nunca repete", conta.size() >= 3 and seguidos < 60, "%s repetidos %d" % [conta, seguidos])
	var assina := a.patterns.filter(func(q): return q.kind == EnemyPattern.Kind.SIGNATURE)[0] as EnemyPattern
	sel.esquece()
	ve("a assinatura só vem na segunda fase", sel.peso(a, assina, 3.0, 0.9, 0.0) == 0.0 and sel.peso(a, assina, 3.0, 0.5, 0.0) > 0.0)
	sel.usou(assina, 10.0); ve("e descansa depois de usada", sel.peso(a, assina, 3.0, 0.5, 12.0) == 0.0 and sel.peso(a, assina, 3.0, 0.5, 40.0) > 0.0)
	sel.esquece(); var salto := a.padrao(&"atravessa")
	ve("quem bebe o frasco chama a investida", sel.peso(a, salto, 6.0, 1.0, 0.0, PatternSelector.CURA) > 3.0 * sel.peso(a, salto, 6.0, 1.0, 0.0))
	ve("três fases", a.fase(1.0) == 1 and a.fase(0.6) == 2 and a.fase(0.2) == 3)
func relogio():
	var a: EnemyArchetype = MestreCalcada.ficha("alcaide").arquetipo; var c := EnemyBrainFSM.new()
	var l := []; var t := [0.0]
	c.mudou.connect(func(_x, y): l.append(["estado", y, t[0]])); c.bateu.connect(func(_g): l.append(["bate", 0, t[0]]))
	var q := a.padrao(&"sentenca"); c.comeca(q)
	var previsto := c.falta()
	while c.ocupado() and t[0] < 20.0: t[0] += 1.0 / 60.0; c.quadro(1.0 / 60.0)
	var b := l.filter(func(x): return x[0] == "bate").map(func(x): return x[2]); var e := l.filter(func(x): return x[0] == "estado").map(func(x): return x[1])
	ve("neutro, aviso, golpe, recuperação, neutro", e == [S.TELEGRAPH, S.EXECUTING, S.RECOVERY, S.NEUTRAL], str(e))
	ve("a pancada cai quando o aviso prometeu", absf(b[0] - q.telegraph_sec) < 0.04 and absf(previsto - q.telegraph_sec) < 0.01, "%.2f" % b[0])
	ve("a série dá tempo a ler cada uma", b.size() == 3 and b[1] - b[0] > 0.34 and b[2] - b[1] > 0.7, str(b))
	ve("fica aberto o tempo prometido", t[0] - l.filter(func(x): return x[0] == "estado")[2][2] > q.punishable_recovery_sec - 0.03)
	c.comeca(q); c.ainda = false; l.clear()
	for i in 200: c.ainda = false; c.quadro(1.0 / 60.0)
	ve("sem ninguém à frente, a série acaba na primeira", l.filter(func(x): return x[0] == "bate").size() == 1)
	l.clear(); c.comeca(q); c.quadro(0.1); c.interrompe(); ve("interrompido, não bate", not c.ocupado() and l.filter(func(x): return x[0] == "bate").is_empty())
	var pior := 9.0
	for f in fichas():
		for pt in f.arquetipo.patterns:
			if not pt.fere(): continue
			var x := EnemyBrainFSM.new(); var tt := [0.0]; var bb := []; x.bateu.connect(func(g): if g.forca > 0.0: bb.append(tt[0])); x.comeca(pt, 1.15)
			while x.ocupado() and tt[0] < 30.0: tt[0] += 1.0 / 60.0; x.quadro(1.0 / 60.0)
			for i in bb.size(): pior = minf(pior, bb[i] - (bb[i - 1] if i else 0.0))
	ve("em fúria, nunca menos de 0,33 s entre pancadas, em nenhum golpe do jogo", pior > 0.33, "%.2f" % pior)
func lugares():
	var d := ArenaDirector.new(); d.lugares = 2; d.intervalo = 0.4
	var q := [Node.new(), Node.new(), Node.new(), Node.new()]
	ve("o primeiro entra", d.pede(q[0], 0.6)); ve("o segundo espera o intervalo", not d.pede(q[1], 1.4)); d.passa(0.5)
	ve("e não bate em cima do primeiro", not d.pede(q[1], 0.2)); ve("depois entra", d.pede(q[1], 0.9)); d.passa(0.5)
	ve("não há terceiro", not d.pede(q[2], 1.5)); ve("mas um senhor não espera", d.pede(q[3], 1.5, 1, true)); d.passa(0.5)
	d.devolve(q[0]); d.devolve(q[1]); d.devolve(q[3]); ve("devolvido o lugar, entra", d.pede(q[2], 0.9)); d.passa(0.5)
	ve("um colosso vale por dois", not d.pede(q[0], 0.9, 2)); d.limpa(); ve("e sozinho cabe", d.pede(q[0], 0.9, 2))
	q[0].free(); ve("quem desaparece liberta o lugar", d.ocupados() == 0)
	for i in [1, 2, 3]: q[i].free()
func limpo():
	j.mestre.recolhe_tudo(); h.cura_tudo(); h.fsm.larga(); h.defende = false; h._invencivel = 0.0; h._empurra = Vector3.ZERO
	h.global_position = j.no_chao(Vector3(66, 40, 178)); h.velocity = Vector3.ZERO; h.rotation.y = 0.0
	await r.q(3)
func poe(quem: String, frente := 2.0):
	var q: Vector3 = h.global_position + h.frente() * frente
	var i = j._nasce(quem, q.x, q.z, "prova"); i.vida = 9000.0; i.vida_cheia = 9000.0; i.rotation.y = h.rotation.y + PI; i._espera = 99.0; i.estado = InimigoCalcada.E.RODEIA
	return i
func corpo():
	await limpo(); var i = poe("lanceiro", 2.2); await r.q(2); var v: float = h.vida; i.forca_golpe(&"estocada")
	ve("o golpe forçado começa por avisar", i.a_atacar() and i.cerebro.estado == S.TELEGRAPH)
	await r.seg(0.35); ve("e ainda não feriu", h.vida == v); await r.seg(0.75); ve("depois fere", h.vida < v, "%.0f" % (v - h.vida))
	await r.seg(0.35); ve("fica a recuperar, e já não é perigo", i.a_recuperar() and not i.a_atacar(), str(i.cerebro.estado)); var vi: float = i.vida; i.leva(10.0, h.global_position); ve("bater-lhe aí rende mais", vi - i.vida > 11.9, "%.1f" % (vi - i.vida))
	await limpo(); i = poe("lanceiro", 2.2); i.forca_golpe(&"estocada"); await r.seg(0.2); i.desviado(0.0); await r.q(2); ve("aparado, larga o golpe", not i.a_atacar() and not i.cerebro.ocupado() and i.estado == InimigoCalcada.E.FERIDO)
	await limpo(); i = poe("escudeiro", 2.0); await r.seg(0.5); vi = i.vida; i.leva(20.0, h.global_position, 3.0); var de_frente: float = vi - i.vida; vi = i.vida; i.leva(20.0, i.global_position + i.global_basis.z * 2.0, 3.0); var de_tras: float = vi - i.vida
	ve("o escudo apara de frente, e só de frente", de_frente < 6.0 and de_tras >= 20.0, "%.1f %.1f" % [de_frente, de_tras])
	await limpo(); i = poe("escudeiro", 2.0); await r.seg(0.5); vi = i.vida; i.leva(20.0, h.global_position, 6.0); ve("um golpe pesado abre-lhe a guarda", vi - i.vida >= 20.0 and i.estado == InimigoCalcada.E.FERIDO, "%.1f" % (vi - i.vida))
	await limpo(); i = poe("vulto", 7.0); await r.q(2); i.forca_golpe(&"nas_costas"); await r.seg(0.62); var d: Vector3 = (i.global_position - h.global_position) * Vector3(1, 0, 1); ve("some-se e volta às costas", d.length() < 3.5 and d.normalized().dot(h.frente()) < -0.5, "%.1f m" % d.length())
	await limpo(); i = poe("semeador", 6.0); await r.q(2); i.forca_golpe(&"sementeira"); await r.seg(1.1); ve("marca o chão antes de bater", j.mestre.areas.quantas() == 4, str(j.mestre.areas.quantas())); v = h.vida; await r.seg(2.8); ve("quem lá fica leva, e a marca some-se", h.vida < v and j.mestre.areas.quantas() == 0, "%.0f" % (v - h.vida))
	await limpo(); i = poe("arqueiro", 2.6); await r.q(2); i.forca_golpe(&"passo_atras"); await r.seg(0.8); ve("o arqueiro recua", i.longe_de(h) > 4.0, "%.1f m" % i.longe_de(h))
	await limpo(); i = poe("lobo", 5.6); await r.q(2); i.forca_golpe(&"salto"); await r.seg(1.0); ve("o lobo salta até ao herói", i.longe_de(h) < 2.8, "%.1f m" % i.longe_de(h))
	await limpo(); i = poe("reflexo", 5.0); i.arq.react_to_heal_or_whiff = 1.0; i.repara(PatternSelector.CURA); await r.seg(0.3); ve("beber à frente dele custa caro", i.a_atacar(), str(i.cerebro.padrao.id if i.cerebro.padrao else "")); i.arq.react_to_heal_or_whiff = 0.85
	await limpo(); i = poe("alcaide", 5.0); i.vida_cheia = 1000.0; i.vida = 510.0; i.leva(20.0, h.global_position); ve("a meio da vida muda de fase", i.fase == 2 and i.furia)
## Cada golpe de cada inimigo, a correr de verdade: começa, acaba, não atravessa o chão e não deixa nada aceso.
func todos():
	var ruins := []; var n := 0; var feridas := {}
	for c in fichas():
		await limpo()
		for pt in c.arquetipo.patterns:
			await limpo(); h.vida = 9000.0
			var i = poe(c.quem, clampf((pt.min_range + pt.max_range) * 0.5, c.raio + 0.9, 7.0)); await r.physics_frame
			var v: float = h.vida; i.forca_golpe(pt.id); n += 1; var q := 0
			while i.estado == InimigoCalcada.E.GOLPE and q < 900: await r.physics_frame; q += 1
			i._espera = 99.0; q += 900 if i.estado == InimigoCalcada.E.GOLPE else 0
			for k in 70 if j.mestre.areas.quantas() or pt.combo_steps.any(func(g): return g.has("projetil")) else 1: await r.physics_frame
			if h.vida < v: feridas[c.quem] = feridas.get(c.quem, 0) + 1
			if q >= 900: ruins.append("%s/%s não acaba, passo %d estado %d" % [c.quem, pt.id, i.cerebro.n, i.cerebro.estado])
			if i.global_position.y < j.mundo.altura(i.global_position.x, i.global_position.z) - 0.4 or i._olho.visible or i._salto > 0.0: ruins.append("%s/%s y %.1f" % [c.quem, pt.id, i.global_position.y])
	ve("os %d golpes correm até ao fim" % n, ruins.is_empty(), str(ruins))
	var mansos := fichas().filter(func(c): return feridas.get(c.quem, 0) < 2).map(func(c): return c.quem)
	ve("e todos os inimigos ferem quem não se mexe", mansos.is_empty(), "%s %s" % [mansos, feridas])
func corre():
	p = Partida.new(); p.heroi = "brites"; p.xp = 10; p.onde = "desembarque"
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	p.relogio = 9999.0; h = j.heroi; j.impacto.ligado = false
	await j.muda_para(Vector3(66, 0, 178), 0.0); j.mestre.process_mode = Node.PROCESS_MODE_INHERIT
	var quais: Array = Array(r.args()).slice(2) if r.args().size() > 2 else ["tabelas", "escolha", "relogio", "lugares", "corpo", "todos"]
	for q in quais: await call(q)
	print("LOG falhas ", mal)
