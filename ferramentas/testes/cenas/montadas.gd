extends RefCounted
## A loba: guardas, amansar parando quando rosna, soltar; e as bardas na ferreira.
var r; var j
func ve(n: String, sim: bool, mais := "") -> void: print("LOG ", "ok   " if sim else "FALHA ", n, " ", mais)
func corre():
	var p = Partida.new(); p.heroi = "mecia"; p.moedas = 900; p.ferro = 60; p.nivel_de_prova() if p.has_method("nivel_de_prova") else null
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	p.relogio = 9999.0
	await j.muda_para(Vector3(452, 0, 752), 0.6); j.poe_heroi(j.loba._em(0, 11), 0.0); await r.seg(1.2)
	ve("bicho à vista", j.loba._bicho != null); ve("guardas", j.mestre.vivos().size() >= 3, str(j.mestre.vivos().size()))
	for i in j.mestre.vivos(): i.leva(9999.0, i.global_position + Vector3.BACK)
	await r.seg(2.5); ve("por amansar", j.loba.passo() == 1)
	j.loba._humor = 0.0; await r.q(3); var c0 = j.loba.conf
	var sustos := 0; var n := 0; var ant := 0.0
	while j.loba.conf < 1.0 and n < 3000:
		n += 1; var alvo = j.loba.cama() - j.heroi.global_position; alvo.y = 0.0
		var anda: bool = not j.loba.alerta and alvo.length() > 2.2
		var w = Basis(Vector3.UP, -j.camara.vista()) * alvo.normalized() * (0.4 if anda else 0.0)
		j.hud.comandos.vara = Vector2(w.x, w.z); await r.process_frame
		if j.loba.conf < ant - 0.2: sustos += 1
		ant = j.loba.conf
		if n % 300 == 0: print("LOG conf ", snappedf(j.loba.conf, 0.01), " d ", snappedf(alvo.length(), 0.1), " alerta ", j.loba.alerta)
	j.hud.comandos.vara = Vector2.ZERO
	ve("confia", j.loba.conf >= 1.0, "em %d s, sustos %d" % [n / 30, sustos]); await r.seg(0.4)
	await r.foto("loba")
	print("LOG marca ", j.loba.marca()); var u = j.usavel() if j.has_method("usavel") else {}
	print("LOG usa ", u.get("texto", u))
	j.loba._coleira(); await r.q(4); j.painel._faz(0); await r.seg(0.6)
	ve("loba solta", p.mont.quem == "loba" and j.montaria.qual == "loba")
	j.heroi.monta(); await r.seg(0.8); ve("montada", j.heroi.estado == 12); j.heroi.desmonta() if j.heroi.has_method("desmonta") else null
	await r.seg(0.8)
	var f = j.moradores.filter(func(m): return m.ficha.servico == "forja")[0]
	j.painel._bardas(f); await r.q(3); j.painel._faz(1); await r.q(3)
	ve("barda de malha", int(p.mont.fato) == 2 and j.montaria.fato == 2 and p.ferro == 50, "ferro %d moedas %d" % [p.ferro, p.moedas])
	j.painel._montada(); await r.q(6); await r.foto("montada"); j.painel._faz(0); await r.q(3); ve("volta ao cavalo", j.montaria.qual == "cavalo" and j.montaria.fato == 2)
	var d = JSON.parse_string(JSON.stringify(p.para_dicionario())); var q = Partida.de_dicionario(d); ve("grava", q.mont.loba and int(q.mont.fato) == 2 and int(q.mont.toca) == 2)
