extends RefCounted
var r; var j
func corre():
	var a = r.args()
	var p = Partida.new(); p.heroi = a[2]; p.xp = 900; p.arma = 2; p.atributos.vigor = 3; p.atributos.forca = 3
	var bot = load("res://ferramentas/testes/cenas/jogador.gd").new(); bot.j = j; bot.r = r
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	for l in LugaresCalcada.LISTA:
		if not l.has("senhores") or a.size() > 3 and l.id != a[3]: continue
		var s0 = l.senhores[0]; await j.muda_para(Vector3(s0.x, 0, s0.z + 9.0), 0.0)
		j.heroi.cura_tudo(); await r.seg(1.0)
		p.relogio = 10.0
		var c = null
		for i in j.mestre.vivos():
			if i.ficha.chefe: c = i
			else: i.recolhe()
		if c == null: print("LOG sem chefe em ", l.id); continue
		bot.posto = c.global_position
		var q0 = 0; var quedas = 0; var menor = 1.0
		var vv = c.vida; var sem = 0
		while c.ativo and not c.morto and q0 < 30 * 150 and quedas == 0:
			bot.passo(); q0 += 1; menor = minf(menor, j.heroi.vida / j.heroi.vida_max)
			if j.heroi.morto: quedas += 1
			sem = 0 if c.vida != vv else sem + 1
			vv = c.vida
			if sem in [450, 900]:
				var h = j.heroi
				print("LOG EMPATE h %s est %d vara %s vel %s real %s col %s | c %s est %d alvo %s | chao h %.1f c %.1f" % [h.global_position.snappedf(0.1), h.estado, j.hud.comandos.vara, h.velocity.snappedf(0.1), h.get_real_velocity().snappedf(0.1), range(h.get_slide_collision_count()).map(func(k): return [h.get_slide_collision(k).get_position().snappedf(0.1), h.get_slide_collision(k).get_normal().snappedf(0.1)]), c.global_position.snappedf(0.1), c.estado, h.alvo, j.mundo.altura(h.global_position.x, h.global_position.z), j.mundo.altura(c.global_position.x, c.global_position.z)])
			await r.process_frame
		print("LOG %s %s: %.0f s vida chefe %.0f/%.0f quedas %d vidamin %.2f frascos %d badalos %s d %.0f" % [a[2], c.ficha.quem, q0 / 30.0, c.vida, c.vida_cheia, quedas, menor, j.heroi.frascos, p.badalos, c.longe_de(j.heroi)])
		if quedas:
			while j.heroi.morto or not j.a_correr: await r.process_frame
