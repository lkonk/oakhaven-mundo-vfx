extends RefCounted
## Fotografias do jogo a correr. Argumentos: herói hora "x,z,olha[,o_quê,...]" ...
## hora: 0 dia, 1 tarde, 2 noite, 3 lua. o_quê: cavalo, galope, salto, empina, loba, mapa, bicho:NOME, sem_hud, poder:N, golpe
var r; var j
func corre():
	var a = r.args(); var p = Partida.new(); p.heroi = a[2]; p.xp = 700; p.relogio = 20.0
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	j.mundo.atmosfera.muda(int(a[3]), 0.0)
	for k in range(4, a.size()):
		var v: PackedStringArray = a[k].split(",")
		var o := Vector3(float(v[0]), 0, float(v[1])); var g := deg_to_rad(float(v[2])); var q := v.slice(3)
		await j.muda_para(o, g)
		j.hud.visible = "sem_hud" not in q
		var n := int(24)
		for s in q:
			if s.begins_with("bicho:"):
				var f: Vector3 = j.heroi.frente()
				for i in 2:
					var b = j._nasce(s.substr(6), o.x + f.x * (4.5 + i * 2.5) + f.z * (i * 2.4 - 1.0), o.z + f.z * (4.5 + i * 2.5) - f.x * (i * 2.4 - 1.0), "foto")
			elif s.begins_with("poder:"): p.poder = int(s.substr(6))
		if j.has_method("foto_cavalo"): pass
		if "cavalo" in q or "galope" in q or "salto" in q or "empina" in q or "loba" in q:
			await j.montaria.para_foto(q)
		for i in n: await r.process_frame
		if "galope" in q or "salto" in q:
			j.hud.comandos.vara = Vector2(0, -1.3); j.heroi.pede("correr") if j.heroi.has_method("pede") else null
			await r.seg(float(4.0)); 
			if "salto" in q: j.montaria.salta(); await r.seg(0.28)
			j.camara.giro += deg_to_rad(38.0); await r.q(3)
		if "poder" in ",".join(q): j.lanca_poder(); await r.seg(1.1)
		if "mapa" in q: j.painel.mapa(); await r.q(8)
		await r.foto("%02d" % (k - 4))
		j.hud.comandos.vara = Vector2.ZERO
		if "mapa" in q: j.painel.fecha()
		j.mestre.recolhe_tudo()
	await r.q(2)
