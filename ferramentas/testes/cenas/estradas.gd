extends RefCounted
var r; var j
# anda a pé por todas as estradas do mapa e vê se cai ou encalha
func cont(h):
	for k in h.get_slide_collision_count(): print("LOG      toca ", h.get_slide_collision(k).get_position(), " n ", h.get_slide_collision(k).get_normal(), " ", h.get_slide_collision(k).get_collider())
func corre():
	var p = Partida.new(); p.heroi = "mecia"
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	var h = j.heroi
	print("LOG estradas ", j.mundo.mapa.ESTRADAS.size() if "ESTRADAS" in j.mundo.mapa else "?")
	var so_estas = r.args().slice(2)
	var ne := -1
	for e in j.mundo.mapa.ESTRADAS:
		ne += 1
		if not so_estas.is_empty() and str(ne) not in so_estas: continue
		var pts = []
		for a in e.p: pts.append(Vector2(a[0], a[1]))
		var ini = pts[0]
		await j.muda_para(Vector3(ini.x, 0, ini.y), 0.0)
		var preso = 0; var nadou = 0; var pior = 0.0
		for k in range(1, pts.size()):
			var alvo = Vector3(pts[k].x, 0, pts[k].y); var t = 0; var ult = h.global_position; var parado = 0
			while ((alvo - h.global_position) * Vector3(1,0,1)).length() > 2.5 and t < 1400:
				h.folego = 100
				var l = Basis(Vector3.UP, -j.camara.giro) * ((alvo - h.global_position) * Vector3(1,0,1)).normalized()
				j.hud.comandos.vara = Vector2(l.x, l.z) * 1.3
				await r.process_frame
				t += 1
				if h.estado == 8: nadou += 1
				if h.global_position.distance_to(ult) < 0.02: parado += 1
				else: parado = 0
				ult = h.global_position
				if parado == 60: preso += 1; cont(h); print("LOG   parado em ", h.global_position, " a caminho de ", alvo)
				if parado > 90: j.poe_heroi(alvo, 0.0); break
		j.hud.comandos.vara = Vector2.ZERO
		print("LOG estrada de ", ini, " pontos ", pts.size(), " preso ", preso, " nadou ", nadou, " fim ", h.global_position)
	print("LOG partida guardada: ", FileAccess.file_exists("user://save_campaign.json"))
