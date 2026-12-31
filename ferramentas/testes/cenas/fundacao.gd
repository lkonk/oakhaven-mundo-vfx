extends RefCounted
## A base do jogo: partida salva (cópias, disco que falha, ensaio), ladeiras, degraus e câmera.
var r; var j
var mal := 0
func ve(n: String, sim: bool, mais := "") -> void:
	if not sim: mal += 1
	print("LOG ", "ok   " if sim else "FALHA ", n, " ", mais)
func le(c: String) -> String: return FileAccess.get_file_as_string(c) if FileAccess.file_exists(c) else ""
func corre():
	var parte: String = r.args()[2] if r.args().size() > 2 else "tudo"
	var p = Partida.new(); p.heroi = "mecia"
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	p.relogio = 9999.0
	if parte in ["tudo", "partida"]: await partida(p)
	if parte in ["tudo", "chao"]: await chao()
	print("LOG TOTAL falhas: ", mal)
func partida(p):
	var S = j.get_node("/root/SaveManager"); var G = j.get_node("/root/GameState")
	S.apaga(); ve("apaga tudo", not S.existe())
	p.dia = 1; p.moedas = 10; ve("grava", S.grava()); p.moedas = 11; S.grava()
	p.dia = 2; p.moedas = 20; S.grava(); p.moedas = 21; S.grava(); p.moedas = 22; S.grava()
	ve("cópia do dia anterior", S._abre(le(S.COPIA_DIA)) != null and S._abre(le(S.COPIA_DIA)).moedas == 11)
	for c in [S.CAMINHO, S.COPIA]: var f = FileAccess.open(c, FileAccess.WRITE); f.store_string("{ estrag"); f.close()
	ve("dois ficheiros estragados: volta ao dia anterior", S.le() != null and S.le().moedas == 11)
	S.grava(); ve("e volta a gravar", S.le().moedas == 22)
	# o disco falha: uma pasta com o nome do ficheiro novo impede a escrita
	var avisos := []
	var ouve = func(m): avisos.append(m)
	S.save_failed.connect(ouve)
	DirAccess.make_dir_absolute(S.NOVO); p.moedas = 30
	ve("disco falha: diz que não", not S.grava() and S.em_falta() and S.le().moedas == 22)
	await r.seg(0.2); ve("ainda sem aviso", avisos.is_empty())
	await r.seg(2.0); ve("avisa à terceira", avisos.size() == 1, "%s falhas %d" % [avisos, S._falhas])
	# entra no ensaio com a partida por gravar: nada se escreve lá dentro
	G.entra_no_ensaio(Partida.new()); DirAccess.remove_absolute(S.NOVO)
	var antes := le(S.CAMINHO) + le(S.COPIA) + le(S.COPIA_DIA); await r.seg(5.0)
	S._commit(S._embrulha(G.partida)); S.apaga(); S.grava(); S.importa(S._embrulha(p)); S.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	ve("no ensaio nada se escreve nem se apaga", le(S.CAMINHO) + le(S.COPIA) + le(S.COPIA_DIA) == antes and not FileAccess.file_exists(S.NOVO))
	G.volta_a_campanha(); await r.q(2)
	ve("ao sair, a partida em falta é gravada", S.le().moedas == 30 and not S.em_falta())
	S.save_failed.disconnect(ouve)
	var e := []; for i in 9: e.append(S.recuo(i))
	ve("a espera dobra até 30 s", S.recuo(1) == 0.5 and S.recuo(4) == 4.0 and S.recuo(20) == 30.0, str(e))
func bloco(t: Vector3, c: Vector3, rot := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = 1
	var s := CollisionShape3D.new(); var f := BoxShape3D.new(); f.size = t; s.shape = f; b.add_child(s)
	b.position = c; b.rotation.x = rot; j.add_child(b); return b
func anda(q: float, para: float) -> void:
	j.camara.giro = para; j.camara._quieta = 0.0
	j.hud.comandos.vara = Vector2(0, -q)
func chao():
	ve("conta: subir custa, descer suave ajuda, a pique trava", Passada.ladeira(Vector3(0, 1, 1).normalized(), Vector3(0, 0, -1)) < 0.72 and Passada.ladeira(Vector3(0, 0.94, -0.342), Vector3(0, 0, -1)) > 1.05 and Passada.ladeira(Vector3(0, 1, -1).normalized(), Vector3(0, 0, -1)) < 1.0 and Passada.ladeira(Vector3.UP, Vector3.BACK) == 1.0)
	var h = j.heroi; var o := Vector3(h.global_position.x, 180, h.global_position.z); var nos := []
	nos.append(bloco(Vector3(8, 1, 40), o + Vector3(0, -0.5, 0)))
	var plano := 0.0
	for g in [0, 20, 35, 48, 62]:
		var a := deg_to_rad(g); var b = bloco(Vector3(8, 1, 40), o + Vector3(0, 0, 0), 0.0)
		# rampa que sobe para -z a partir de z = 0
		b.position = o + Vector3(0, sin(a) * 20.0 - cos(a) * 0.5, -cos(a) * 20.0 - sin(a) * 0.5); b.rotation.x = a
		h.velocity = Vector3.ZERO; h.global_position = o + Vector3(0, 0.1, 5); h.estado = CombatFSM.E.IDLE; h.vida = h.vida_max
		h._ladeira = 1.0; h.rotation.y = 0.0; anda(0.95, 0.0); await r.seg(1.4 if g != 62 else 1.6)
		var p0: Vector3 = h.global_position; await r.seg(0.6); var v: float = h.global_position.distance_to(p0) / 0.6
		if g == 0: plano = v
		if g == 62: ve("62° não se sobe", h.global_position.y < o.y + 1.6, "y %.2f" % (h.global_position.y - o.y))
		else:
			ve("sobe %d°" % g, h.global_position.y > o.y + 0.5 if g else true, "%.1f m/s (plano %.1f)" % [v, plano])
			if g >= 35: ve("mais devagar a %d°" % g, v < plano * 0.88)
			if g:
				j.hud.comandos.vara = Vector2.ZERO; await r.seg(0.5); p0 = h.global_position; await r.seg(0.8)
				ve("parado a %d° não escorrega" % g, h.global_position.distance_to(p0) < 0.02, "%.3f" % h.global_position.distance_to(p0))
				var ar := 0; var n := 0; anda(0.95, PI)
				for i in 30:
					await r.physics_frame; n += 1
					if not h.is_on_floor(): ar += 1
				ve("desce %d° colado ao chão" % g, ar <= 1, "no ar %d de %d" % [ar, n])
		b.queue_free(); await r.q(2)
	# escada de seis degraus de 30 cm
	var esc := []
	for i in 6: esc.append(bloco(Vector3(6, 0.3 * (i + 1), 0.6 if i < 5 else 8.0), o + Vector3(0, 0.15 * (i + 1), -0.6 * i if i < 5 else -6.4)))
	h.velocity = Vector3.ZERO; h.global_position = o + Vector3(0, 0.05, 4); anda(0.7, 0.0); await r.seg(2.6)
	ve("sobe a escada sem saltar", h.global_position.y > o.y + 1.7, "y %.2f est %d" % [h.global_position.y - o.y, h.estado])
	ve("a figura apanha o corpo", absf(h._galga) < 0.2)
	# muro de 60 cm não se galga a andar
	for b in esc: b.queue_free()
	nos.append(bloco(Vector3(6, 1.2, 1), o + Vector3(0, 0, -1)))
	h.velocity = Vector3.ZERO; h.global_position = o + Vector3(0, 0.05, 3); anda(0.7, 0.0); await r.seg(1.5)
	ve("muro de 60 cm trava", h.global_position.y < o.y + 0.2, "y %.2f" % (h.global_position.y - o.y))
	j.hud.comandos.vara = Vector2.ZERO
	for b in nos: b.queue_free()
