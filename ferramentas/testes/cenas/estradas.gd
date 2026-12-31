extends RefCounted
## Percorre as estradas do mundo, a pé ou a cavalo, e diz onde se encalha, cai na água ou o cavalo recusa.
## Argumentos: pe|cavalo parte partes [estrada]
var r; var j
func corre():
	var a = r.args(); var monta: bool = a[2] == "cavalo"; var parte := int(a[3]); var partes := int(a[4])
	var p = Partida.new(); p.heroi = "mecia"; j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	p.fase = "manha" # sem encontros nem relógio
	var h = j.heroi; var m = j.montaria; var tot := {"km": 0.0, "preso": 0, "agua": 0, "recusa": 0, "vazio": 0}; var tempo := 0
	m.recusou.connect(func(): tot.recusa += 1; print("LOG   recusou em ", m.global_position.snappedf(0.1), " v ", snappedf(m.v, 0.1)))
	var l: Array = j.mundo.mapa.d.mundo.estradas
	for ne in l.size():
		if ne % partes != parte or a.size() > 5 and ne != int(a[5]): continue
		var pts: Array = [l[ne][0]]
		for q in l[ne]: if Vector2(q[0], q[1]).distance_to(Vector2(pts[-1][0], pts[-1][1])) > 7.0: pts.append(q)
		pts.append(l[ne][-1])
		var g := atan2(-(pts[1][0] - pts[0][0]), -(pts[1][1] - pts[0][1]))
		await j.muda_para(Vector3(pts[0][0], 0, pts[0][1]), g)
		if monta: m.poe(h.global_position, g); h.monta(); await r.seg(0.6)
		for k in range(1, pts.size()):
			var alvo := Vector3(pts[k][0], 0, pts[k][1]); var t := 0; var melhor := INF; var sem := 0
			while true:
				var falta: Vector3 = (alvo - h.global_position) * Vector3(1, 0, 1)
				if falta.length() < (5.0 if monta else 2.5): break
				h.folego = 100.0; h.vida = h.vida_max; m.brio = 1.0
				if monta and h.estado != 12: m.poe(alvo, m.rumo); h.aparece(alvo + Vector3(0, j.mundo.altura(alvo.x, alvo.z), 0), 0.0); h.monta(); await r.seg(0.6); break
				var w = Basis(Vector3.UP, -j.camara.vista()) * falta.normalized()
				j.hud.comandos.vara = Vector2(w.x, w.z) * 1.3
				await r.process_frame
				t += 1; tempo += 1
				if h.estado == 9: tot.agua += 1
				if falta.length() < melhor - 0.05: melhor = falta.length(); sem = 0
				else: sem += 1
				if h.global_position.y < j.mundo.mapa.altura(h.global_position.x, h.global_position.z) - 1.0: tot.vazio += 1
				if sem == 90:
					tot.preso += 1; print("LOG   estrada %d preso em %s falta %.1f a caminho de %s v %.1f desvio %.2f gesto %s ar %s nega %.1f derrapa %s" % [ne, h.global_position.snappedf(0.1), falta.length(), alvo.snappedf(0.1), m.v, m._desvio, m.corpo.gesto, m.no_ar, m._nega, m.derrapa])
					var c = m if monta else h
					for q in c.get_slide_collision_count(): print("LOG      toca ", c.get_slide_collision(q).get_position().snappedf(0.1), " n ", c.get_slide_collision(q).get_normal().snappedf(0.1))
					if monta: m.poe(alvo, m.rumo)
					else: h.aparece(Vector3(alvo.x, j.mundo.altura(alvo.x, alvo.z) + 0.1, alvo.z), 0.0)
					break
			tot.km += Vector2(pts[k][0], pts[k][1]).distance_to(Vector2(pts[k-1][0], pts[k-1][1])) / 1000.0
		j.hud.comandos.vara = Vector2.ZERO
		if h.estado == 12: h.desmonta()
	print("LOG TOTAL %s parte %d: %.1f km em %.0f s, média %.1f m/s, preso %d, água %d, recusas %d, por baixo do chão %d" % [a[2], parte, tot.km, tempo / 30.0, tot.km * 1000.0 / maxf(tempo / 30.0, 1.0), tot.preso, tot.agua, tot.recusa, tot.vazio])
