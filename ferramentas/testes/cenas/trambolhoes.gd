extends RefCounted
var r; var j
func corre():
	var p = Partida.new(); p.heroi = "brites"
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	var h = j.heroi; var n = 0; var maus = 0
	var l = LugaresCalcada.LISTA.filter(func(x): return x.has("fogueira"))
	var g := RandomNumberGenerator.new(); g.seed = int(r.args()[2])
	for v in 26:
		var q = l[g.randi() % l.size()]
		h.vida = h.vida_max
		await j.muda_para(Vector3(q.fogueira.x + 1.6, 0, q.fogueira.y + 0.6), 0.0)
		n += 1
		var y0 = h.global_position.y
		for i in 12: await r.process_frame
		var a = j.mundo.altura(h.global_position.x, h.global_position.z)
		if h.global_position.y < a - 0.3 or not h.is_on_floor():
			maus += 1
			var b = j.mundo.blocos._blocos[ChunkStreamer.chave(h.global_position)]
			print("LOG caiu em ", q.id, " y0 %.2f y %.2f chao %.2f mapa %.2f est %d lod %d corpo %s vel %s" % [y0, h.global_position.y, a, j.mundo.mapa.altura(h.global_position.x, h.global_position.z), h.estado, b.lod, b.corpo.is_valid(), h.velocity])
	print("LOG viagens ", n, " quedas ", maus)
