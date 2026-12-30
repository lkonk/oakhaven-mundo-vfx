extends RefCounted
var r; var j
func corre():
	var a = r.args(); var dia := int(a[2]); var heroi = a[3]; var ate := int(a[4]) if a.size() > 4 else dia
	var p = Partida.new(); p.heroi = heroi; p.dia = dia; p.turfa = 30
	for i in range(1, dia): 
		p.obras[["grade","soldado","azeite","frasco","balista","estacas"][i-1]] = 1
		p.xp += 260; 
	p.pontos = p.nivel() - 1; p.atributos.vigor = p.pontos / 2; p.atributos.forca = p.pontos - p.pontos / 2; p.pontos = 0; p.arma = mini(dia - 1, 5)
	p.portao = p.portao_max()
	var bot = load("res://ferramentas/testes/cenas/jogador.gd").new(); bot.j = j; bot.r = r
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	while p.dia <= ate and not p.acabou:
		var d0 = p.dia
		j.painel.fecha(); j.vigilia.entardece()
		await r.q(10)
		j.poe_heroi(Vector3(0,0,146), 3.14)
		for f in j.mundo.fogos: j._acende_fogo(f)
		p.relogio = 60.0
		var q0 = 0; var caiu = 0; var menor = 1.0; var fr = 0; var morto = false; var marca = 0.0
		while p.dia == d0 and p.fase != "manha" and not p.acabou:
			bot.passo()
			if j.heroi.morto and not morto: caiu += 1
			morto = j.heroi.morto
			q0 += 1; menor = minf(menor, j.heroi.vida / j.heroi.vida_max); fr = maxi(fr, p.frascos_max() - j.heroi.frascos)
			if p.fase == "noite" and q0 % 900 == 0: if a.size() > 5: print("LOG  dia %d t %.0f gente %d portao %.0f vida %.0f vivos %s fogos %d" % [p.dia, j.vigilia.noite_t, p.gente, p.portao, j.heroi.vida, str(j.mestre.vivos().map(func(i): return "%s@%.0f/%d" % [i.ficha.quem.left(4), i.global_position.z, i.vida])), j.vigilia.fogos_acesos()])
			await r.process_frame
		print("LOG FIM noite %d heroi %s dur %.0f gente %d portao %.0f quedas %d nivel %d abatidos %d acabou %s vidamin %.2f frascos %d" % [d0, heroi, j.vigilia.noite_t, p.gente, p.portao, caiu, p.nivel(), p.abatidos, p.acabou, menor, fr])
		await r.seg(1.0)
		if p.acabou: break
		if j.painel.aberto():
			print("LOG livro: ", j.painel._pag.titulo, " obras ", j.painel._obras.map(func(o): return o.id))
			j.painel._pag.itens[0].faz.call()
		await r.q(5)
	await r.seg(3.0)
	print("LOG painel ", j.painel._pag.get("titulo", "-"))
