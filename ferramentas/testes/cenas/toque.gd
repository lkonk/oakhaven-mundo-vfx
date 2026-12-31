extends RefCounted
var r; var j
func dedo(i, p, desce):
	var e = InputEventScreenTouch.new(); e.index = i; e.position = j.get_viewport().get_final_transform() * p; e.pressed = desce; Input.parse_input_event(e)
func arrasta(i, p, rel):
	var e = InputEventScreenDrag.new(); e.index = i; e.position = j.get_viewport().get_final_transform() * p; e.relative = rel; Input.parse_input_event(e)
func tecla(k, d):
	var e = InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d; Input.parse_input_event(e)
func joy(b, d):
	var e = InputEventJoypadButton.new(); e.button_index = b; e.pressed = d; e.pressure = 1.0; Input.parse_input_event(e)
func eixo(a, v):
	var e = InputEventJoypadMotion.new(); e.axis = a; e.axis_value = v; Input.parse_input_event(e)
func toca_item(nome):
	await r.q(2)
	j.painel._desenha_teste()
func acha(nome):
	for a in j.painel._alvos:
		if a[1] is int and String(j.painel._pag.itens[a[1]].nome).begins_with(nome): return a[0].get_center()
		if a[1] is Callable:
			if a[1].get_method() == &"_faz" and String(j.painel._pag.itens[int(a[1].get_bound_arguments()[0])].nome).begins_with(nome): return a[0].get_center()
			for q in j.painel._pag.itens:
				if String(q.nome).begins_with(nome) and q.faz == a[1]: return a[0].get_center()
	return Vector2.INF
func clica(nome):
	await r.q(4)
	var p = acha(nome)
	if p == Vector2.INF: print("LOG nao achei ", nome, " em ", j.painel._pag.get("titulo", "?"), " ", j.painel._alvos.size()); return
	dedo(0, p, true); await r.q(3); dedo(0, p, false); await r.q(4)
func corre():
	DirAccess.remove_absolute("user://save_campaign.json"); DirAccess.remove_absolute("user://save_campaign.bak.json"); 
	DirAccess.remove_absolute("user://save_campaign.json"); DirAccess.remove_absolute("user://save_campaign.bak.json")
	await clica("Nova j")
	if j.painel._pag.titulo == "Começar de novo?": await clica("Começar de novo")
	print("LOG pagina ", j.painel._pag.titulo)
	await clica("Fern"); print("LOG pagina ", j.painel._pag.titulo, " heroi ", j.heroi.quem)
	await clica("Escolher"); print("LOG pagina ", j.painel._pag.titulo)
	await clica("Sentinela"); print("LOG pagina ", j.painel._pag.titulo)
	await clica("Começar")
	while not j.a_correr: await r.process_frame
	print("LOG a jogar com ", j.partida.heroi, " save ", FileAccess.file_exists("user://save_campaign.json"))
	var h = j.heroi; var z0 = h.global_position
	# vara: anda e corre
	dedo(1, j.hud.comandos.base, true); await r.q(2); arrasta(1, j.hud.comandos.base + Vector2(0, -60), Vector2(0,-60)); await r.seg(1.0)
	print("LOG andou ", (h.global_position - z0).length(), " v ", h.figura.velocidade); 
	arrasta(1, j.hud.comandos.base + Vector2(0, -100), Vector2(0,-40)); await r.seg(0.8); print("LOG correu v ", h.figura.velocidade)
	# dois dedos: ataca a correr
	dedo(2, j.hud.comandos.centro("golpe"), true); await r.q(2); print("LOG estado golpe ", h.estado); dedo(2, j.hud.comandos.centro("golpe"), false)
	dedo(1, j.hud.comandos.base, false); await r.seg(1.2)
	print("LOG parado ", h.figura.velocidade, " vara ", j.hud.comandos.vara)
	var g0 = j.camara.giro
	dedo(3, Vector2(800, 200), true); await r.q(1); arrasta(3, Vector2(700, 200), Vector2(-100, 0)); await r.q(2); dedo(3, Vector2(700,200), false); print("LOG girou ", j.camara.giro - g0)
	for n in ["salto", "esquiva", "pesado", "defesa", "poder", "casa1", "casa2", "casa3", "casa4", "frasco", "troca", "mira"]:
		h.cura_tudo(); h.fulgor = 3; h.vida = 50; await r.seg(1.2)
		var c = j.hud.comandos.centro(n); dedo(4, c, true); await r.q(4); print("LOG ", n, " estado ", h.estado, " aviso ", j.hud.avisos.agora.get("texto","")); dedo(4, c, false); await r.q(3)
	await r.seg(1.0)
	dedo(5, j.hud.comandos.centro("menu"), true); await r.q(2); dedo(5, j.hud.comandos.centro("menu"), false); await r.q(3); print("LOG menu aberto ", j.painel.aberto(), " a correr ", j.a_correr)
	j.painel._retoma(); await r.q(3)
	dedo(5, j.hud.minimapa.meio, true); await r.q(2); dedo(5, j.hud.minimapa.meio, false); await r.q(3); print("LOG mapa ", j.painel._pag.get("tipo","-")); j.painel._retoma()
	# teclado
	tecla(KEY_W, true); await r.seg(0.6); print("LOG tecla W v ", h.figura.velocidade, " fisico ", InputRouter.fisico); tecla(KEY_W, false)
	tecla(KEY_J, true); await r.q(3); print("LOG tecla J estado ", h.estado); tecla(KEY_J, false); await r.seg(1.2)
	# controle
	eixo(JOY_AXIS_LEFT_Y, -1.0); await r.seg(0.6); print("LOG controle v ", h.figura.velocidade, " com_controle ", InputRouter.com_controle); eixo(JOY_AXIS_LEFT_Y, 0.1); await r.seg(0.7); print("LOG zona morta v ", h.figura.velocidade)
	for b in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		h.cura_tudo(); await r.seg(0.9); joy(b, true); await r.q(4); print("LOG botao ", b, " estado ", h.estado); joy(b, false); await r.q(2)
	for b in [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_B, JOY_BUTTON_A]: # com RB apertado, as casas
		h.cura_tudo(); h.fulgor = 3; j.magia._descansos.clear(); await r.seg(1.2); joy(JOY_BUTTON_RIGHT_SHOULDER, true); await r.q(2); joy(b, true); await r.q(4); print("LOG RB + ", b, " estado ", h.estado, " (5 conjura) poder ", j.partida.poder); joy(b, false); joy(JOY_BUTTON_RIGHT_SHOULDER, false); await r.q(2)
	await r.seg(1.0); joy(JOY_BUTTON_START, true); await r.q(3); joy(JOY_BUTTON_START, false); await r.q(3); print("LOG start abre ", j.painel.aberto())
	joy(JOY_BUTTON_RIGHT_SHOULDER, true); await r.q(2); joy(JOY_BUTTON_RIGHT_SHOULDER, false); await r.q(2); print("LOG aba ", j.painel._aba)
	joy(JOY_BUTTON_DPAD_DOWN, true); await r.q(2); joy(JOY_BUTTON_DPAD_DOWN, false); await r.q(2); print("LOG escolha ", j.painel._escolha)
	joy(JOY_BUTTON_B, true); await r.q(2); joy(JOY_BUTTON_B, false); await r.q(3); print("LOG fechou ", not j.painel.aberto(), " letra golpe ", InputRouter.letra("golpe"))
