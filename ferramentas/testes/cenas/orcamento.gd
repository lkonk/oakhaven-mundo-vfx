extends RefCounted
# aceitação da especificação: chuva + Singularidade + Muralha de Inverno + Selo de Brasa, nos 5 perfis, com 8 inimigos
var r; var j
func corre():
	OpcoesCalcada.auto = false
	var p = Partida.new(); p.heroi = "gaspar"; p.poderes = range(PowersRegistry.TOTAL); p.dia = 5
	j.painel._deixa_a_cena(); j.ensaia(p)
	while not j.a_correr: await r.process_frame
	var PM = j.get_node("/root/PoolManager"); var AB = j.get_node("/root/AudioBusManager")
	await j.muda_para(Vector3(0,0,95), 0.0)
	j.mundo.atmosfera.muda(2, 0.0); j.mundo.atmosfera.chove(1.0); await r.seg(0.5)
	var falhas := 0
	for perfil in [0,1,2,3,4,4]:
		OpcoesCalcada.perfil = perfil; j.aplica_opcoes(); await r.seg(0.2)
		PM.devolve_tudo(); PM.pico = 0; j.magia.limpa(); j.mestre.recolhe_tudo()
		for k in 8:
			var i = j._nasce(["afogado","lanceiro","rastejo"][k % 3], -3.0 + k * 0.85, 197.0 - (k % 3), "ensaio")
			if i: i.vida = 100000.0
		var nos0: int = r.get_node_count()
		var pior := 0.0; var soma := 0.0; var n := 0
		for id in ["singularidade", "muralha_de_inverno", "selo_de_brasa"]:
			j.magia._folego = 0.0; j.partida.poder = PowersRegistry.indice(id); j.lanca_poder()
			var t := 0.0
			while t < 1.0:
				var a := Time.get_ticks_usec(); await r.physics_frame; var d := (Time.get_ticks_usec() - a) / 1000.0
				t += 1.0 / 60.0; j.heroi.descansa(0.3); pior = maxf(pior, d); soma += d; n += 1
		var curso: int = j.magia.em_curso()
		await r.seg(5.0)
		var ok: bool = PM.pico <= PM.cap()
		falhas += 0 if ok else 1
		print("LOG %s perfil %d pico %d de %d, em curso %d, passo médio %.1f ms pior %.1f, ficam %d, nós %+d" % ["ok   " if ok else "FALHA", perfil, PM.pico, PM.cap(), curso, soma / n, pior, PM.em_uso(), r.get_node_count() - nos0])
	print("LOG TOTAL falhas: ", falhas)
