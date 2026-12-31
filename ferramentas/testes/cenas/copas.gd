extends RefCounted
## Câmera com árvores e moitas à frente: fotografa o mesmo quadro sem e com a abertura.
var r; var j
func corre():
	var p = Partida.new(); p.heroi = r.args()[2] if r.args().size() > 2 else "mecia"; p.relogio = 20.0
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	j.hud.visible = false
	await j.muda_para(Vector3(-300, 0, 760), 0.0)
	# as árvores e moitas mais perto, de espécies diferentes
	var h: Vector3 = j.heroi.global_position; var perto := {}
	for m in j.mundo.cenario.flora.find_children("*", "MultiMeshInstance3D", true, false):
		if m.material_override == null or not "folha" in m.material_override.shader.resource_path: continue
		for i in m.multimesh.instance_count:
			var o: Vector3 = m.global_transform * m.multimesh.get_instance_transform(i).origin; var d := o.distance_to(h)
			if d < 60.0 and d < float(perto.get(m.multimesh.mesh, [INF])[0]): perto[m.multimesh.mesh] = [d, o]
	var l: Array = perto.values(); l.sort_custom(func(a, b): return a[0] < b[0])
	print("LOG especies ", l.size())
	var feitos := []
	for q in l:
		if feitos.size() >= 4: break
		if feitos.any(func(v): return v.distance_to(q[1]) < 3.0): continue
		feitos.append(q[1]); var n := feitos.size() - 1
		await j.muda_para(q[1] + Vector3(0, 0, -1.7), 0.0) # a planta fica entre o herói e a câmera
		j.camara._quieta = -99.0; await r.q(20)
		r.pinta(true); await r.q(2); await r.foto("%d_b" % n); r.pinta(true)
		j.set_process(false); j.mundo.cenario.todos(&"vigiado", Vector4.ZERO); await r.q(2); await r.foto("%d_a" % n); j.set_process(true)
