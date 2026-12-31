extends RefCounted
## Vigia as pernas: corre à toa por sítios ao acaso (encostas de preferência), a saltar, rolar, nadar, montar e desmontar,
## e acusa quem se desloca pelo chão com as pernas paradas ou quem anda com os pés longe do chão.
## Argumentos: heroi semente sitios
const E := CombatFSM.E
const JANELA := 18 # quadros: 0,6 s
var r; var j
var casos := {}
var _h: Array[Dictionary] = []; var _m: Array[Dictionary] = []

func corre():
	var a = r.args(); var p = Partida.new(); p.heroi = a[2] if a.size() > 2 else "mecia"
	var g := RandomNumberGenerator.new(); g.seed = int(a[3]) if a.size() > 3 else 1; seed(g.seed)
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	var h = j.heroi; var m = j.montaria; var mapa = j.mundo.mapa; var c = j.hud.comandos; var feitos := 0; var quadros := 0
	while feitos < (int(a[4]) if a.size() > 4 else 8):
		var x := g.randf_range(MapaMundo.X0 + 300.0, MapaMundo.X0 + MapaMundo.LADO - 300.0); var z := g.randf_range(MapaMundo.Z0 + 300.0, MapaMundo.Z0 + MapaMundo.LADO - 300.0)
		var inc: float = mapa.normal(x, z).y
		if j.mundo.altura(x, z) < 0.3 or inc < 0.6 or inc > (0.93 if feitos % 3 else 1.0): continue
		feitos += 1; p.fase = "manha"
		if h.estado == E.RIDE: h.desmonta(); await r.seg(1.5)
		await j.muda_para(Vector3(x, 0, z), g.randf() * TAU); _h.clear(); _m.clear()
		var vara := Vector2.UP; var troca := 0; var cavalgada := feitos % 2 == 0
		if cavalgada: m.poe(h.global_position, h.rotation.y); h.monta()
		for i in 420:
			if not j.a_correr: j.painel.fecha() if j.painel.has_method("fecha") else null
			h.vida = h.vida_max; h.folego = 100.0; m.brio = 1.0
			troca -= 1
			if troca <= 0:
				troca = g.randi_range(20, 70); vara = Vector2.UP.rotated(g.randf() * TAU) * [1.3, 1.3, 0.5, 0.8].pick_random()
				if g.randf() < 0.12: vara = Vector2.ZERO
				c.vara = vara
				InputRouter.disparar = g.randf() < 0.55
				var s := g.randf()
				if h.estado == E.RIDE:
					if s < 0.35: m.salta()
					elif s < 0.5: m.escorrega()
					elif s < 0.6: m.empina()
					elif s < 0.7: m.esquiva(m.global_basis.x)
					elif s < 0.85: h.desmonta(g.randf() < 0.3)
				elif s < 0.3: h.pede("salto")
				elif s < 0.4: h.pede("esquiva")
				elif s < 0.5: h.leva(1.0, h.global_position + Vector3(1, 0, 1), g.randf() < 0.4)
				elif s < 0.65: h.cavalo()
				elif s < 0.7: h.pede("frasco")
				elif s < 0.75: h.pede("golpe")
			await r.process_frame
			quadros += 1; _ve(feitos)
		c.vara = Vector2.ZERO; InputRouter.disparar = false
	for k in casos: print("LOG FALHA ", k, " x", casos[k].n, " ex.: ", casos[k].ex)
	print("LOG ", "ok   " if casos.is_empty() else "FALHA ", "pernas a mexer em %d s, %d sítios" % [quadros / 30, feitos])
	print("LOG TOTAL falhas: ", casos.size())

func _ve(s: int) -> void:
	var h = j.heroi; var m = j.montaria; var e = h.figura.esqueleto
	var pes := []
	for n in ["foot_l", "foot_r"]: pes.append(e.get_bone_global_pose(e.find_bone(n)).origin)
	var alto: float = h.global_position.y - j.no_chao(h.global_position + Vector3(0, 0.5, 0)).y
	_guarda(_h, h.global_position, pes, h.estado, h.figura.acao + ("" if h.figura.arvore.active else "+parada"), alto)
	if _h.all(func(q): return q.est in [E.IDLE, E.MOVE, E.AIR, E.DRINK, E.PARRY]): _julga(_h, "heroi", 0.10, "sítio %d %s" % [s, h.global_position.snappedf(0.1)])
	if not m.visible: _m.clear(); return
	e = m.corpo.esqueleto; pes = []
	for n in ["f4E", "f4D", "t4E", "t4D"]: pes.append(e.get_bone_global_pose(e.find_bone(n)).origin)
	alto = m.global_position.y - j.no_chao(m.global_position + Vector3(0, 0.5, 0)).y
	_guarda(_m, m.global_position, pes, m.est, m.corpo.gesto + ("+ar" if m.no_ar else "") + ("+der" if m.derrapa else ""), alto)
	_julga(_m, "cavalo", 0.12, "sítio %d %s v %.1f" % [s, m.global_position.snappedf(0.1), m.v])

func _guarda(l: Array[Dictionary], p: Vector3, pes: Array, est: int, gesto: String, alto: float) -> void:
	if not l.is_empty() and l[-1].p.distance_to(p) > 1.6: l.clear()
	l.append({"p": p, "pes": pes, "est": est, "g": gesto, "alto": alto, "v": l[-1].p.distance_to(p) * 30.0 if not l.is_empty() else 0.0})
	if l.size() > JANELA: l.pop_front()

func _julga(l: Array[Dictionary], quem: String, minimo: float, onde: String) -> void:
	if l.size() < JANELA: return
	var andou := 0.0; var mexeu := 0.0; var alto := 9.0
	for i in range(1, l.size()):
		andou += ((l[i].p - l[i - 1].p) * Vector3(1, 0, 1)).length(); alto = minf(alto, l[i].alto) if i > 1 else l[i].alto
		for k in l[i].pes.size(): mexeu = maxf(mexeu, l[i].pes[k].distance_to(l[0].pes[k]))
	var baixo: bool = l.all(func(q): return q.alto < 0.45) and l[0].p.y - l[-1].p.y < 4.0 # a cair de um penhasco não se anda
	if andou / (JANELA / 30.0) > 1.0 and mexeu < minimo and baixo:
		_acusa("%s pernas paradas, est %d gesto '%s'" % [quem, l[-1].est, l[-1].g], onde + " chão %.2f" % l[-1].alto + " %.1f m/s mexeu %.2f" % [andou / 0.6, mexeu])
	if quem == "heroi" and l.all(func(q): return q.g in ["no_ar", "boiar", "nadar"] and q.alto < 0.25 and q.est in [E.IDLE, E.MOVE]):
		_acusa("heroi no chão com a pose '%s'" % l[-1].g, onde)

func _acusa(q: String, ex: String) -> void:
	if not casos.has(q): casos[q] = {"n": 0, "ex": ex}
	casos[q].n += 1
	if OS.get_environment("CONTA") != "": print("CONTA ", q, " ", _h.map(func(x): return "%d%s %.2f" % [x.est, x.g, x.v]))
