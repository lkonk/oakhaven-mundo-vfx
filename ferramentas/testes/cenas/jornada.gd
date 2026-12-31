extends RefCounted
## O mundo aberto: nada de cerco, dia e noite só como ambiente, descanso, moedas caídas, marcos, viajantes, obras e Ausenda.
## Argumentos: HEROI.
var r; var j
var falhas := 0
func ve(nome: String, ok: bool, extra := "") -> void:
	print("LOG ", "ok   " if ok else "FALHA ", nome, "" if extra == "" else "  (" + extra + ")")
	if not ok: falhas += 1
func corre_livre() -> void:
	while not j.a_correr: await r.q(1)
func corre() -> void:
	var p = Partida.new()
	p.heroi = r.args()[2] if r.args().size() > 2 else "brites"
	SaveManager.apaga()
	await j.comeca(p); p = j.partida
	j.heroi.set_physics_process(true)
	# sem cerco
	for c in ["portao", "livre"]: ve("a partida já não guarda " + c, c not in Partida.CAMPOS and p.get(c) == null)
	ve("sem obras de muralha", DadosCalcada.OBRAS.all(func(o): return not WorldModeConfig.SUPERSEDED.obras.has(o.id)))
	ve("sem derrota por muralha", not DadosCalcada.FINAIS.has("caiu") and not DadosCalcada.FINAIS.has("triste"))
	ve("legado fora do alcance", WorldModeConfig.DEPRECATED_PATHS.all(func(q): return not ResourceLoader.exists(q)) and WorldModeConfig.deprecated("res://_archive/legacy_html_spawn/x.tscn"))
	ve("mundo de 4096 m", WorldModeConfig.WORLD_SIZE_M == 4096.0 and WorldModeConfig.PROGRESSION_MODE == "OPEN_LEGACY_ER")
	ve("cena de entrada", ProjectSettings.get_setting("application/run/main_scene") == WorldModeConfig.ENTRY_SCENE_PATH and ResourceLoader.exists(WorldModeConfig.ENTRY_SCENE_PATH))
	var mem: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/world_memory.json"))
	ve("a memória diz o mesmo que o código", mem.active_world_id == WorldModeConfig.ACTIVE_WORLD_ID and int(mem.active_seed) == WorldModeConfig.ACTIVE_SEED and mem.entry_scene_path == WorldModeConfig.ENTRY_SCENE_PATH and mem.PROGRESSION_MODE == WorldModeConfig.PROGRESSION_MODE and mem.VISUAL_STYLE == WorldModeConfig.VISUAL_STYLE and mem.DEPRECATED_PATHS == Array(WorldModeConfig.DEPRECATED_PATHS))
	# uma volta inteira do sol, sem ninguém perder nada
	var gente = p.gente; var visto = {}
	for i in 4:
		visto[p.fase] = true
		p.relogio = 9999.0; await r.q(6)
	ve("as três horas seguem-se", visto.size() == 3 and p.fase == "tarde" and p.dia == 2, str(visto.keys()) + " dia %d" % p.dia)
	ve("ninguém marcha para a cidade", j.mestre.vivos().is_empty() and p.gente == gente and j.a_correr)
	# viajar de noite
	p.fase = "noite"; p.relogio = 5.0; p.fogueiras = ["portagem", "cruz"]
	await j.viaja("cruz")
	ve("viaja-se de noite", p.onde == "cruz" and j.heroi.global_position.z > 100.0, str(j.heroi.global_position.snappedf(1.0)))
	await r.q(40)
	var guardas = j.mestre.vivos().filter(func(i): return i.lugar == "cruz")
	ve("os lugares têm guarda também de noite", guardas.size() >= 2, str(guardas.size()))
	# limpar, descansar, voltar
	for i in guardas: i.leva(99999.0, i.global_position + Vector3.RIGHT)
	await r.q(5)
	ve("lugar calado depois de limpo", p.calado("cruz"))
	var ciclo = p.ciclo; p.colhidos = [0]
	j._fogueira("cruz"); await r.q(3); j.painel._retoma(); await r.q(60)
	ve("o descanso enche o mundo", p.ciclo == ciclo + 1 and not p.calado("cruz") and p.colhidos.is_empty() and j.mestre.vivos().size() >= 1, "vivos %d" % j.mestre.vivos().size())
	ve("o veterano não volta", j.mestre.vivos().all(func(i): return i.nome == ""))
	# cair: as moedas ficam no chão
	j.mestre.recolhe_tudo(); p.moedas = 87
	var onde = j.heroi.global_position + Vector3(6, 0, 4); j.poe_heroi(onde, 0.0); await r.q(4)
	j.caiu_heroi(); await r.q(2); await corre_livre()
	ve("as moedas ficam onde se cai", p.moedas == 0 and int(p.perdidas.get("n", 0)) == 87, str(p.perdidas))
	var volta = Partida.de_dicionario(JSON.parse_string(JSON.stringify(p.para_dicionario())))
	ve("e guardam-se com a partida", int(volta.perdidas.n) == 87 and volta.ciclo == p.ciclo)
	j.poe_heroi(Vector3(p.perdidas.x, 0, p.perdidas.z), 0.0); await r.seg(0.6)
	ve("e apanham-se", p.moedas == 87 and p.perdidas.is_empty())
	# passar o tempo
	await j.jornada.espera_por("dia"); await corre_livre()
	ve("esperar pela manhã", p.fase == "dia" and p.relogio < 5.0)
	# viajantes
	j.mestre.recolhe_tudo(); await j.viaja("portagem"); j._tira_viajantes(); p.caravana = {}; p.chegados = 0; p.relogio = 200.0; await r.q(5)
	ve("há viajantes", j.espera_gente() and j.viajantes().size() == 2)
	j.painel.caravana(j.viajantes()[0]); await r.q(2); j.painel.decide(true); await r.q(2)
	ve("quem é gente fica", p.gente == gente + 3, "%d" % p.gente)
	p.relogio = 300.0; await r.q(5); ve("um grupo por dia", not j.espera_gente())
	p.dia += 1; await r.q(5)
	j.painel.caravana(j.viajantes()[0]); await r.q(2); j.painel.decide(true); await r.q(4)
	ve("quem não é gente mostra-se logo", p.gente == gente + 3 and j.mestre.vivos().filter(func(i): return i.lugar == "viajantes").size() == 3)
	j.mestre.recolhe_tudo()
	# obras
	p.ferro = 50; p.moedas = 500
	var rui = j.moradores.filter(func(m): return m.ficha.servico == "obras")[0]
	j.painel.conversa(rui); await r.q(2)
	var antes = p.frascos_max(); j.painel._ergue(rui, DadosCalcada.OBRAS[0]); await r.q(2)
	ve("o Rui levanta a boticária", p.frascos_max() == antes + 1 and p.ferro == 47 and p.moedas == 460)
	j.painel._retoma(); await r.q(2)
	# marcos e Ausenda
	p.turfa = 9
	ve("Ausenda ainda não responde", not j.jornada.pode_chamar())
	for f in j.mundo.fogos: j._acende_fogo(f)
	await r.q(3)
	ve("os marcos ficam acesos", p.marcos.size() == 5 and p.turfa == 4)
	ve("falta um badalo", not j.jornada.pode_chamar())
	p.badalos = ["abade"]; p.xp = 5000; p.cron.feito.princesa = "viva"; p.cron.feito.mago = "livre"; p.cron.feito.legiao = 1
	j.poe_heroi(Vector3(JornadaCalcada.FIM_DA_CALCADA.x, 0, JornadaCalcada.FIM_DA_CALCADA.y - 2.0), PI); await r.q(20)
	ve("o badalo pode tocar-se", j.usavel().get("texto", "") == "Tocar o badalo", str(j.usavel().get("texto", "")))
	j.jornada.chama_ausenda(); await r.seg(3.0)
	var a = j.jornada.ausenda
	ve("Ausenda responde", a != null and a.ativo and j.jornada._legiao.size() == 3)
	j.heroi.set("_invencivel", 99.0)
	var v = a.vida; await r.seg(6.0)
	ve("os aliados ajudam", a.vida < v, "%.0f de %.0f" % [a.vida, v])
	await r.foto("jornada_ausenda")
	j.poe_heroi(Vector3(0, 0, -50), 0.0); await r.q(5)
	ve("fugir devolve-a à água", j.jornada.ausenda == null and j.jornada._legiao.is_empty())
	j.poe_heroi(Vector3(JornadaCalcada.FIM_DA_CALCADA.x, 0, JornadaCalcada.FIM_DA_CALCADA.y - 2.0), PI); await r.q(5); j.jornada.chama_ausenda(); await r.seg(2.0)
	j.jornada.ausenda.leva(999999.0, j.heroi.global_position); await r.seg(2.4)
	ve("fim com um badalo", "bom" in p.finais and j.painel.aberto())
	j.painel._segue_caminho(); await r.q(3)
	ve("o mundo continua", j.a_correr and j.jornada.pode_chamar())
	p.badalos = ["abade", "alcaide", "mae"]; j.jornada.chama_ausenda(); await r.seg(2.0)
	j.jornada.ausenda.leva(999999.0, j.heroi.global_position); await r.seg(2.4)
	ve("fim verdadeiro", "verdadeiro" in p.finais)
	j.painel._segue_caminho(); await r.q(3)
	ve("ela já não volta", not j.jornada.pode_chamar())
	# uma partida do tempo do cerco
	var velha = Partida.new().para_dicionario(); velha.versao = 1; velha.dia = 5; velha.fase = "noite"; velha.portao = 12.0; velha.livre = true; velha.acabou = true; velha.gente = 0
	velha.obras = {"grade": 2, "balista": 1, "frasco": 1}; velha.ferro = 3; velha.erase("ciclo"); velha.erase("marcos")
	var nova = Partida.de_dicionario(JSON.parse_string(JSON.stringify(velha)))
	ve("partida antiga abre no mundo aberto", nova != null and nova.ferro == 3 + 18 and nova.obras.size() == 1 and nova.obra("frasco") == 1 and nova.fase == "dia" and nova.ciclo == 5 and not nova.acabou and nova.gente > 0, str(nova.obras) if nova else "nula")
	# uma partida do mapa de 6 x 6 km, com moedas caídas num sítio que já não existe
	var seis = Partida.new().para_dicionario(); seis.versao = 2; seis.moedas = 40; seis.onde = "rubral"; seis.perdidas = {"x": 2700.0, "z": 4900.0, "n": 60}
	var hoje = Partida.de_dicionario(JSON.parse_string(JSON.stringify(seis)))
	ve("partida do mapa antigo abre no novo e devolve as moedas caídas", hoje != null and hoje.moedas == 100 and hoje.perdidas.is_empty() and hoje.onde == "rubral")
	print("LOG falhas ", falhas)
