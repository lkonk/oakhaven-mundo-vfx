extends RefCounted
# partida salva, ensaio isolado, controles, fila de avisos, som e reserva
var r; var j
var mal := 0
func ve(nome: String, sim: bool, mais := "") -> void:
	if not sim: mal += 1
	print("LOG ", "ok   " if sim else "FALHA ", nome, " ", mais)
func clica(comeca: String) -> bool:
	var l: Array = j.painel._pag.get("itens", [])
	for i in l.size():
		if String(l[i].nome).begins_with(comeca):
			j.painel._faz(i)
			return true
	print("LOG FALHA sem o item ", comeca, " em ", l.map(func(x): return x.nome))
	mal += 1
	return false
func corre_livre():
	for k in 900:
		if j.a_correr: return
		await r.process_frame
	print("LOG FALHA nunca começou a correr")
func soma(f: String) -> String:
	return FileAccess.get_sha256(f) if FileAccess.file_exists(f) else "nada"
func corre():
	var S = j.get_node("/root/SaveManager"); var G = j.get_node("/root/GameState"); var I = j.get_node("/root/InputRouter"); var A = j.get_node("/root/AudioBusManager"); var P = j.get_node("/root/PoolManager")
	S.apaga()
	j.painel.inicio()
	ve("sem partida não há Continuar", not j.painel._pag.itens.any(func(x): return x.nome == "Continuar"))
	clica("Nova jornada"); await r.q(3)
	j.painel._heroi(false, 2); await r.q(2)
	clica("Escolher"); await r.q(2)
	clica("Sentinela"); await r.q(2)
	ve("a entrada fala de Ausenda e não de noites", "Ausenda" in j.painel._pag.texto and not "noites" in j.painel._pag.texto)
	clica("Começar"); await corre_livre()
	ve("campanha a decorrer", G.em_campanha and not G.is_training_area and j.partida.heroi == "mecia")
	ve("partida em disco", FileAccess.file_exists(S.CAMINHO))
	# campanha com história
	var p = j.partida
	p.ganha("xp", 260); p.ganha("moedas", 77); p.ganha("ferro", 9); p.arcas.append(j.mundo.arcas[0].id); j.mundo.arcas[0].abre(true)
	p.relogio = 60.0
	j.poe_heroi(Vector3(6, 0, 95), 1.2); await r.seg(0.6)
	j.heroi.vida = 41.0; j.heroi.frascos = 1; j.heroi.fulgor = 1.5; j.heroi._repouso = 0.0
	S.grava()
	var antes = p.para_dicionario()
	var onde: Vector3 = j.heroi.global_position
	j.painel._pausa_em(j.painel.ABAS.find("Opções")); await r.q(2)
	clica("Ir ao ensaio"); await r.q(2); await corre_livre()
	var h0 := soma(S.CAMINHO); var h1 := soma(S.COPIA)
	ve("entrou no ensaio", G.is_training_area and j.partida.poderes.size() == range(PowersRegistry.TOTAL).filter(func(i: int) -> bool: return PowersRegistry.serve(i, j.partida.heroi)).size())
	ve("arca do ensaio fechada", not j.mundo.arcas[0].aberta)
	j._abre_arca(j.mundo.arcas[1]); j.partida.ganha("moedas", 5000); j.partida.ganha("gente", -3); j.partida.dia = 6
	ve("gravar no ensaio é recusado", not S.grava())
	ve("colar no ensaio é recusado", S.importa("x".repeat(60)) != "")
	for i in 12:
		j.partida.poder = i
		j.magia._descansos.clear(); j.magia._folego = 0.0
		j.lanca_poder(); await r.seg(0.12)
	j.invoca("afogado"); await r.seg(1.0)
	j._notification(1010); await r.q(3) # NOTIFICATION_WM_GO_BACK_REQUEST e afins
	j.notification(Node.NOTIFICATION_APPLICATION_PAUSED); await r.q(3)
	ve("save_campaign.json igual", soma(S.CAMINHO) == h0, h0.left(12))
	ve("cópia igual", soma(S.COPIA) == h1)
	j.painel._pausa_em(j.painel.ABAS.find("Opções")); await r.q(2)
	clica("Voltar à campanha"); await r.q(2); await corre_livre()
	ve("voltou", not G.is_training_area and G.em_campanha)
	var agora = j.partida.para_dicionario()
	var dif := []
	for c in antes:
		if str(antes[c]) != str(agora[c]) and c != "relogio": dif.append("%s %s>%s" % [c, antes[c], agora[c]])
	ve("campanha igual", dif.is_empty(), str(dif))
	ve("mesmo sítio", j.heroi.global_position.distance_to(onde) < 0.6, str(j.heroi.global_position.distance_to(onde)))
	ve("mesma vida, frascos e fulgor", absf(j.heroi.vida - 41.0) < 1.5 and j.heroi.frascos == 1 and absf(j.heroi.fulgor - 1.5) < 0.05, "%s %s %s" % [j.heroi.vida, j.heroi.frascos, j.heroi.fulgor])
	ve("arca 1 aberta, arca 2 fechada", j.mundo.arcas[0].aberta and not j.mundo.arcas[1].aberta)
	ve("ficheiro ainda igual", soma(S.CAMINHO) == h0)
	# ida e volta em texto
	S.grava(); S.grava()
	var t: String = S.exporta()
	ve("texto da partida", t.length() > 200, str(t.length()))
	var moedas: int = j.partida.moedas
	j.partida.moedas = 1; S.grava()
	ve("colar", S.importa(t) == "" and S.le().moedas == moedas)
	ve("texto truncado recusado", S.importa(t.left(t.length() - 40)) != "" and S.le().moedas == moedas)
	ve("lixo recusado", S.importa("isto não é partida nenhuma, é só uma frase comprida") != "")
	# ficheiro estragado
	j.partida.moedas = 321; S.grava(); S.grava()
	var f := FileAccess.open(S.CAMINHO, FileAccess.WRITE); f.store_string("{ estrag"); f.close()
	ve("estragado: lê a cópia", S.le() != null and S.le().moedas == 321)
	S.grava()
	ve("volta a gravar sem perder a cópia boa", S.le().moedas == 321 and S._abre(S._texto(S.COPIA)) != null)
	var bom: String = S._texto(S.CAMINHO)
	f = FileAccess.open(S.CAMINHO, FileAccess.WRITE); f.store_string(bom.replace("321", "999")); f.close()
	ve("mexida à mão: soma não bate, lê a cópia", S.le().moedas == 321)
	# partida antiga
	S.apaga()
	var velha = j.partida.para_dicionario(); velha.moedas = 55
	f = FileAccess.open("user://calcada_partida.json", FileAccess.WRITE); f.store_string(JSON.stringify(velha)); f.close()
	ve("abre a partida antiga", S.le() != null and S.le().moedas == 55)
	S.grava()
	# desenhos
	var viu := []
	I.glyphs_changed.connect(func(m): viu.append(m))
	var e := InputEventJoypadButton.new(); e.button_index = JOY_BUTTON_A; e.pressed = true
	I.escuta_marca(e)
	var letras := []
	for i in [1, 2, 3]:
		I.escolhe_layout(i); letras.append(I.letra("salto") + "/" + I.letra("golpe"))
	ve("glifos trocam na hora", viu.size() >= 3 and letras == ["B/Y", "A/X", "cruz/quadrado"], "%s %s" % [viu, letras])
	I.escolhe_layout(1)
	OpcoesCalcada.controle = 0; OpcoesCalcada._lido = false; OpcoesCalcada.le()
	ve("escolha do controle guardada", OpcoesCalcada.controle == 1)
	e.button_index = JOY_BUTTON_A
	I._premido.clear()
	ve("Switch: o botão de baixo volta", I.no_menu(e) == "volta")
	I.escolhe_layout(2); I._premido.clear()
	ve("Xbox: o botão de baixo aceita", I.no_menu(e) == "aceita")
	I.escolhe_layout(0)
	# vara e zona morta pelo InputMap
	var a := InputEventJoypadMotion.new(); a.axis = JOY_AXIS_LEFT_X; a.axis_value = 0.12; Input.parse_input_event(a); await r.q(2)
	var v0: Vector2 = I.vara
	a = InputEventJoypadMotion.new(); a.axis = JOY_AXIS_LEFT_X; a.axis_value = 1.0; Input.parse_input_event(a); await r.q(2)
	var v1: Vector2 = I.vara
	a = InputEventJoypadMotion.new(); a.axis = JOY_AXIS_LEFT_X; a.axis_value = 0.0; Input.parse_input_event(a); await r.q(2)
	ve("zona morta e fim do curso", v0 == Vector2.ZERO and v1.x > 0.99, "%s %s" % [v0, v1])
	# fila de avisos
	var q = j.hud.avisos; q.limpa()
	j.a_correr = true
	q.titulo("Sé Afogada", "A água sobe até aos bancos."); q.nota("+2 turfa", "turfa"); q.nota("+2 turfa", "turfa"); q.titulo("Recuperaste um badalo", "Um de três"); q.aviso("Falta fulgor")
	var visto := []; var tempo := {}
	for k in 700:
		await r.process_frame
		if not q.agora.is_empty():
			if visto.is_empty() or visto[-1] != q.agora.texto: visto.append(q.agora.texto)
			tempo[q.agora.texto] = tempo.get(q.agora.texto, 0) + 1
		elif not visto.is_empty() and q.em_espera() == 0: break
	ve("um texto de cada vez, por ordem", visto.size() >= 3 and visto[0] == "Falta fulgor" or visto[0] == "Sé Afogada", str(visto))
	ve("tempo de leitura", tempo.values().all(func(n): return n >= 1.8 * 30), str(tempo))
	# reserva
	for i in 5:
		OpcoesCalcada.perfil = i
		P.regista("teste", func(): return Node3D.new())
		var dados := []
		for k in 60:
			var n = P.pede("teste", P.PARTICULAS)
			if n: dados.append(n)
		var aviso = P.pede("teste", P.AVISO)
		ve("reserva do perfil %d" % i, dados.size() == [4, 8, 16, 28, 48][i] and aviso != null and P.em_uso() == dados.size(), "%d vivas" % P.em_uso())
		P.devolve_tudo()
		# vozes
		A.contas = {"tocou": 0, "descanso": 0, "cheio": 0, "pico": {}}
		var nomes = ["carne", "metal", "corta", "estoura", "pancada", "alma", "aparo", "ferido", "rosna", "morte", "fogo", "poder", "magia", "balista", "portao"]
		for k in 30:
			for n in nomes: A.toca(n, j.heroi.global_position)
			await r.process_frame
		var pico = 0
		for b in A.contas.pico: pico = maxi(pico, A.contas.pico[b])
		ve("vozes do perfil %d" % i, pico <= [4, 5, 8, 10, 12][i], str(A.contas))
	OpcoesCalcada.perfil = 3
	ve("lista dos poderes bem escrita", PowersRegistry.confere(IconesTinta.ONDE).is_empty())
	print("LOG TOTAL falhas: ", mal)
