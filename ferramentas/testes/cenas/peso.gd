extends RefCounted
## Quantos triângulos e desenhos custa cada parte do mundo (corre com imagem, sem --headless). Argumentos: perfil, "x,z,olha" ...
var r; var j
func corre() -> void:
	var a: PackedStringArray = r.args()
	OpcoesCalcada.auto = false
	var p := Partida.new(); p.heroi = "brites"
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	OpcoesCalcada.perfil = int(a[2]) if a.size() > 2 else 2; j.aplica_opcoes()
	var l: Array = Array(a).slice(3) if a.size() > 3 else ["0,95,0", "1045,-6,-74", "362,1285,-60", "320,668,180", "58,1921,174"]
	for s: String in l:
		var q := s.split_floats(",")
		await j.muda_para(Vector3(q[0], 0, q[1]), deg_to_rad(q[2])); p.relogio = 5.0
		await r.seg(1.0)
		r.pinta(true); await r.q(6)
		var tudo := await _mede()
		var c = j.mundo.cenario
		var t := "LOG %s tudo %dk %d |" % [s, tudo.x, tudo.y]
		for parte: Array in [["relevo", c.relevo], ["obras", c.obras], ["flora", c.flora], ["relva", c.relva], ["miudo", c.miudo], ["beira", c.beira], ["zona", c.zona], ["heroi", j.heroi]]:
			(parte[1] as Node3D).visible = false; await r.q(3)
			var m := await _mede(); (parte[1] as Node3D).visible = true; await r.q(2)
			t += " %s %dk %d |" % [parte[0], tudo.x - m.x, tudo.y - m.y]
		for tp in c.relva.tapetes: # a relva, tapete a tapete
			var ha := 0
			for n in tp.nos: ha += 1 if n.visible else 0
			var mm: MultiMesh = tp.nos[0].multimesh
			t += " [%d-%d m: %d casas de %d]" % [tp.de, tp.ate, ha, mm.instance_count * mm.mesh.surface_get_array_len(0) / 3]
		var sol: DirectionalLight3D = j.mundo.atmosfera.luz
		var s0 := sol.shadow_enabled; sol.shadow_enabled = false; await r.q(3)
		var m := await _mede(); sol.shadow_enabled = s0; await r.q(2)
		print(t, " sombra %dk %d" % [tudo.x - m.x, tudo.y - m.y])
		r.pinta(false)
func _mede() -> Vector2i:
	await RenderingServer.frame_post_draw
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
