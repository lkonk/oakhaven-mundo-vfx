extends RefCounted
## Fotografias do jogo a correr. Argumentos: herói hora "x,z,olha[,o_quê,...]" ...
## hora: 0 dia, 1 tarde, 2 noite, 3 lua. o_quê: montado, trote, galope, salto, empina, golpe_cavalo, loba, fato:N, lado:GRAUS, mapa, bicho:NOME, sem_hud, chuva, desfaz:K (com bicho), perfil:N, poder:N, golpe
var r; var j
func corre():
	var a = r.args(); var p = Partida.new(); p.heroi = a[2]; p.xp = 700; p.relogio = 20.0
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	j.mundo.atmosfera.muda(int(a[3]), 0.0)
	for s in ",".join(a).split(","):
		if s.begins_with("perfil:"): OpcoesCalcada.auto = false; OpcoesCalcada.perfil = int(s.substr(7)); j.aplica_opcoes()
	for k in range(4, a.size()):
		var v: PackedStringArray = a[k].split(",")
		var o := Vector3(float(v[0]), 0, float(v[1])); var g := deg_to_rad(float(v[2])); var q := v.slice(3)
		await j.muda_para(o, g)
		j.hud.visible = "sem_hud" not in q
		for s in q:
			if s.begins_with("bicho:"):
				var f: Vector3 = j.heroi.frente()
				for i in 2:
					var b = j._nasce(s.substr(6), o.x + f.x * (4.5 + i * 2.5) + f.z * (i * 2.4 - 1.0), o.z + f.z * (4.5 + i * 2.5) - f.x * (i * 2.4 - 1.0), "foto")
			elif s.begins_with("poder:"): p.poder = int(s.substr(6))
		var m = j.montaria
		# sem desenhar enquanto se espera: a prova anda muito mais depressa. Precisa de --fixed-fps
		RenderingServer.render_loop_enabled = false
		if "loba" in q: p.mont.quem = "loba"
		else: p.mont.quem = "cavalo"
		for s in q: if s.begins_with("fato:"): p.mont.fato = int(s.substr(5))
		m.acerta()
		var monta := false
		for s in ["montado", "galope", "trote", "salto", "empina", "golpe_cavalo"]: monta = monta or s in q
		if monta:
			m.poe(o + j.heroi.global_basis.x * 1.4, g); await r.q(2); j.heroi.monta(); await r.seg(0.9)
		await r.q(24)
		if "galope" in q or "salto" in q or "golpe_cavalo" in q:
			j.hud.comandos.vara = Vector2(0, -1.3); await r.seg(2.6)
			if "salto" in q: m.salta(); await r.seg(0.3)
			if "golpe_cavalo" in q: j.heroi.pede("golpe"); await r.seg(0.25)
		if "trote" in q: j.hud.comandos.vara = Vector2(0, -0.6); await r.seg(2.0)
		if "empina" in q: m.empina(); await r.seg(0.45)
		for s in q: if s.begins_with("lado:"): j.camara.giro += deg_to_rad(float(s.substr(5))); j.camara._quieta = -9.0; await r.q(14)
		j.camara.distancia = 4.6
		for s in q: if s.begins_with("perto:"): j.camara.distancia = float(s.substr(6)); await r.q(16)
		if "poder" in ",".join(q): j.lanca_poder(); await r.seg(0.8)
		for s in q:
			if s.begins_with("desfaz:"):
				j.mestre.process_mode = Node.PROCESS_MODE_DISABLED
				for b in j.mestre.todos:
					b.set_physics_process(false); b.set_process(false); b.figura.desfaz(float(s.substr(7)))
		if "chuva" in q: j.mundo.atmosfera.chove(1.0)
		if "mapa" in q: j.painel.mapa(); await r.q(8)
		if m.est == m.Est.MONTADO: print("LOG cavalo v %.1f marcha %d gesto %s ar %s em %s" % [m.v, m.corpo.marcha, m.corpo.gesto, m.no_ar, m.global_position.snappedf(0.1)])
		RenderingServer.render_loop_enabled = true
		await r.q(4)
		await r.foto("%02d" % (k - 4))
		j.hud.comandos.vara = Vector2.ZERO
		if j.heroi.estado == CombatFSM.E.RIDE: j.heroi.desmonta()
		if "mapa" in q: j.painel.fecha()
		j.mestre.recolhe_tudo()
	await r.q(2)
