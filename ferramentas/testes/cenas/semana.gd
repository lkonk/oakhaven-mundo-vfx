extends RefCounted
var r; var j
func item(n):
	for i in j.painel._pag.itens: if String(i.nome).begins_with(n): return i
	return null
func corre():
	var a = r.args(); var modo = a[2]; var ate := int(a[3])
	var P = "user://save_campaign.json"
	if modo == "estraga": 
		var f = FileAccess.open(P, FileAccess.WRITE); f.store_string("{\"versao\":1,\"her"); f.close(); j.painel.inicio()
	if modo == "nova":
		SaveManager.apaga(); var p = Partida.new(); p.heroi = "gaspar"; p.dificuldade = 1; j.painel._vai(p)
	else:
		var c = item("Continuar"); print("LOG continuar: ", c.nome, " | ", c.get("sub", c.get("nota", c)))
		c.faz.call()
	while not j.a_correr: await r.process_frame
	var p = j.partida
	if a.size() > 4: p.gente = int(a[4]); p.dia = 7
	print("LOG entrou dia %d fase %s gente %d obras %s arma %d xp %d poderes %s nos %d" % [p.dia, p.fase, p.gente, p.obras, p.arma, p.xp, p.poderes, r.get_node_count()])
	while p.dia <= ate and not p.acabou:
		var d0 = p.dia
		j.vigilia.entardece(); await r.q(5); j.poe_heroi(Vector3(0,0,150), 3.14)
		if p.dia >= 2: p.badalos = ["abade","alcaide","mae"].slice(0, p.dia - 1)
		for f in j.mundo.fogos: j._acende_fogo(f)
		p.relogio = 9999.0; var n = 0
		while p.fase != "manha" and not p.acabou and n < 9000:
			n += 1; j.vigilia.noite_t += 0.25 if n % 3 == 0 else 0.0
			for i in j.mestre.vivos(): if n % 12 == 0: i.leva(400.0, i.global_position + Vector3(0,0,-1)) if i.has_method("leva") else null
			await r.process_frame
		print("LOG noite ", d0, " quadros ", n, " gente ", p.gente, " fase ", p.fase, " nos ", r.get_node_count(), " mem ", int(OS.get_static_memory_usage()/1e6))
		await r.seg(1.0)
		if p.acabou: break
		j.painel._pag.itens[0].faz.call(); await r.q(5)
		p.ganha("ferro", 2)
	await r.seg(3.0)
	print("LOG painel ", j.painel._pag.get("titulo", "-"), " | ", String(j.painel._pag.get("texto","")).left(200))
