extends RefCounted
## Etapa 4. `montaria PARTE [heroi]`: corpo, chama, luta, desce, camera. Sem parte, corre as cinco.
var r; var j; var h; var m
var falhas := 0; var depressa := false
const CAMPO := Vector3(-900, 0, 300)
func ve(n: String, sim: bool, mais := "") -> void:
	falhas += 0 if sim else 1
	print("LOG ", "ok   " if sim else "FALHA ", n, " ", mais)
func vara(x: float, y: float) -> void: j.hud.comandos.vara = Vector2(x, y)
## vara para um rumo do mundo, esteja a câmera onde estiver
func rumo(a: float, f := 1.0) -> void:
	var w: Vector3 = Basis(Vector3.UP, -j.camara.vista()) * Vector3(-sin(a), 0, -cos(a)) * (1.3 if depressa else f) # para lá da borda do disco, dispara
	vara(w.x, w.z)
func t() -> float: return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)
func sela(g := 0.0, onde := CAMPO) -> void:
	vara(0, 0); depressa = false; InputRouter.disparar = false; h.defende = false; j.partida.relogio = 5.0 # o dia não acaba a meio da prova
	if h.estado == 12: h._larga_sela()
	await j.muda_para(onde, g); await r.seg(0.3)
	m.poe(h.global_position + Vector3(1.4, 0, 0).rotated(Vector3.UP, g), g); await r.q(4)
	h.monta(); await r.seg(0.9)

func corre():
	var a: PackedStringArray = r.args()
	var parte := a[2] if a.size() > 2 else ""
	var p = Partida.new(); p.heroi = a[3] if a.size() > 3 else "mecia"; p.xp = 6000; p.dia = 3
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	p.relogio = 9999.0; h = j.heroi; m = j.montaria; j.impacto.ligado = false
	for q: String in ["corpo", "chama", "luta", "desce", "camera"]:
		if parte == "" or parte == q: await call(q)
	print("LOG TOTAL falhas: ", falhas)

func corpo():
	await sela(0.0)
	var a := t(); depressa = true
	while m.v < 13.0 and t() - a < 8.0: rumo(0.0); await r.process_frame
	var sobe := t() - a
	ve("ganha pressa aos poucos", sobe > 1.4 and sobe < 5.5, "%.2f s até 13 m/s" % sobe)
	# curva a galope: raio, inclinação, e o corpo a atrasar-se
	var de: Vector3 = m.global_position; var r0: float = m.rumo; var cam := 0.0; var pior := 0.0; var lado := 0.0; var pico := 0.0
	var ant: Vector3 = de
	while absf(angle_difference(r0, m.rumo)) < 1.5 and cam < 60.0:
		rumo(m.rumo + 1.3); await r.process_frame
		cam += m.global_position.distance_to(ant); ant = m.global_position
		pior = maxf(pior, m.fisica.tomba); lado = maxf(lado, absf(m.fisica.deslize())); pico = maxf(pico, m.fisica.w)
	var raio := cam / 1.5
	ve("a galope a curva é larga", raio > 7.0 and raio < 24.0, "raio %.1f m" % raio)
	ve("inclina-se para dentro", pior > 0.12 and pior <= m.dados.tomba_max + 0.1, "%.2f rad" % pior)
	ve("a massa atrasa-se ao rumo", lado > 0.05, "%.2f rad" % lado)
	# travar
	depressa = true
	for k in 60: rumo(m.rumo); await r.process_frame
	var v0: float = m.v; de = m.global_position; a = t(); h.defende = true
	while m.v > 0.6 and t() - a < 4.0: h.defende = true; vara(0, 0); await r.process_frame
	h.defende = false
	var travou: float = m.global_position.distance_to(de)
	ve("precisa de chão para parar", travou > 3.5 and travou < 16.0, "%.1f m de %.1f m/s" % [travou, v0])
	# a passo a volta é curta
	await sela(0.0); a = t(); de = m.global_position; r0 = m.rumo; depressa = false; var longe := 0.0
	while absf(angle_difference(r0, m.rumo)) < 1.5 and t() - a < 4.0:
		rumo(m.rumo + 1.4, 0.35); await r.process_frame; longe = maxf(longe, m.global_position.distance_to(de))
	ve("a passo vira no sítio", longe < 3.0 and t() - a < 2.5, "%.1f m em %.1f s" % [longe, t() - a])
	# o piso conta: na geada a curva abre
	var f: MountInertia = m.fisica; var piso: Vector2 = f.piso
	f.piso = Vector2(1, 1); var seco := f.raio_min(14.0); f.piso = m.dados.pisos.get("geada", Vector2(0.6, 1)); var gelo := f.raio_min(14.0); f.piso = piso
	ve("na geada a curva abre", gelo > seco * 1.15, "%.1f m e %.1f m" % [seco, gelo])
	# patas na encosta
	await sela(1.59, Vector3(418, 0, 1225)); await r.seg(0.6)
	ve("lê a encosta", absf(m.apoio.sobe) > 0.12, "%.2f" % m.apoio.sobe)

func chama():
	await j.muda_para(CAMPO, 0.0); await r.seg(0.4)
	for vez in 4:
		h.global_position = Vector3(CAMPO.x, j.mundo.altura(CAMPO.x, CAMPO.z) + 0.05, CAMPO.z); j.camara.giro = vez * 1.57; h.rotation.y = vez * 1.57; vara(0, 0); await r.seg(0.4)
		m.poe(h.global_position + Vector3(150, 0, 90), 0.0); m.est = Montaria.Est.SOLTO; await r.q(3)
		h.cavalo(); await r.q(3)
		var d0: float = m.global_position.distance_to(h.global_position); var via: bool = m.chamada.na_imagem(m.global_position)
		var a := t(); var perto := 99.0; var v := 0.0; var lente := 99.0
		while t() - a < 9.0 and m.est == Montaria.Est.VEM:
			await r.process_frame; perto = minf(perto, m.global_position.distance_to(h.global_position)); v = maxf(v, m.v)
			lente = minf(lente, (m.global_position + Vector3(0, 1.2, 0)).distance_to(j.camara.lente.global_position))
		ve("chamada %d: nasce fora da imagem" % vez, not via and d0 > 14.0 and d0 < 60.0, "a %.0f m" % d0)
		ve("chamada %d: vem a correr e encosta" % vez, m.est == Montaria.Est.SOLTO and perto < 3.4 and v > 7.0, "%.1f s, %.1f m/s, fica a %.1f m" % [t() - a, v, m.global_position.distance_to(h.global_position)])
		ve("chamada %d: não atravessa a lente" % vez, lente > 1.3, "%.1f m" % lente)
	# a correr, encosta ao lado e monta-se sem parar
	m.poe(h.global_position + Vector3(150, 0, 90), 0.0); await r.q(3)
	vara(0, -1); await r.seg(0.4); h.cavalo(); var b := t(); var ok := false
	while t() - b < 9.0 and not ok:
		await r.process_frame
		if m.est == Montaria.Est.VEM and m.global_position.distance_to(h.global_position) < 4.0: h.cavalo(); ok = h.estado == 12
	await r.q(2)
	ve("monta em andamento", ok and m.v > 1.5, "%.1f s, a %.1f m/s" % [t() - b, m.v]); vara(0, 0)

func _boneco(q: Vector3) -> Node:
	var i = j._nasce("afogado", q.x, q.z, "prova"); i.vida = 9000.0; i.vida_cheia = 9000.0; return i

func luta():
	for quem in ([h.quem] if r.args().size() > 3 else ["brites", "fernao", "mecia", "gaspar"]):
		if h.estado == 12: h._larga_sela()
		j.partida.heroi = quem; j.partida.mao = []; j.partida.eq = {}; j.partida.veste_classe(); h.veste(quem); h.cura_tudo(); await r.q(3); await luta_de(quem)

func luta_de(quem: String):
	var perto: bool = float(h.ficha.chega) < 9.0
	for l in ([-1, 1] if perto else [1]):
		await sela(0.0); h.folego = 200.0; h.fsm.preso = false
		var i = _boneco(m.global_position + m.frente() * 20.0 + m.global_basis.x * 1.9 * l); var n := 0
		while (i.global_position - m.global_position).dot(m.frente()) > (3.0 if perto else 9.0) and n < 150: n += 1; rumo(0.0, 0.9); await r.process_frame
		var lado := signf((i.global_position - m.global_position).dot(m.global_basis.x)); var v0: float = m.v
		h.pede("golpe"); await r.q(3); var foi: float = h.montado.lado; var pende := 0.0
		for k in 24: rumo(0.0, 0.9); await r.process_frame; pende = maxf(pende, absf(h.montado.pende()))
		ve("%s golpe para a %s" % [quem, "esquerda" if l < 0 else "direita"], i.vida < 9000.0 and (not perto or foi == lado), "dano %.0f a %.1f m/s, debruça %.2f" % [9000.0 - i.vida, v0, pende])
		j.mestre.recolhe_tudo()
	if perto:
		await sela(0.0); h.folego = 200.0
		var i = _boneco(m.global_position + m.frente() * 24.0); var n := 0; depressa = true
		while (i.global_position - m.global_position).dot(m.frente()) > 7.0 and n < 150: n += 1; rumo(0.0); await r.process_frame
		h.pede("pesado"); await r.q(2); var g: String = h.montado.gesto
		for k in 30: rumo(0.0); await r.process_frame
		ve(quem + " carga de lança em riste", g == "carga" and i.vida < 9000.0, "%s dano %.0f" % [g, 9000.0 - i.vida]); j.mestre.recolhe_tudo(); depressa = false
	await sela(0.0); h.fulgor = 3.0
	h.pede("casa1"); await r.q(3); var gesto: String = h.montado.gesto
	var pode: bool = h.caster.can_use_magic()
	ve("%s magia na sela: %s" % [quem, "sim" if pode else "não"], (gesto == "poder") == pode, "gesto '%s'" % gesto); await r.seg(1.0)
	if not pode:
		var it: int = h.assinatura.item(); var q0: int = h.assinatura.quantos(it); var est: Dictionary = {}
		h.pede("poder"); await r.q(3); gesto = h.montado.gesto; await r.seg(1.0)
		ve(quem + " atira o consumível da sela", gesto == "item", "%s, tinha %d e ficou com %d" % [PowersRegistry.de(it).nome if it >= 0 else "?", q0, h.assinatura.quantos(it)])

func desce():
	await sela(0.0); var de: Vector3 = h.global_position
	h.cavalo(); await r.q(2); ve("parado: passa a perna", h.estado == CombatFSM.E.DISMOUNT)
	var salto := 0.0; var ant: Vector3 = h.figura.osso("pelvis"); var a := t()
	while h.estado == CombatFSM.E.DISMOUNT and t() - a < 3.0: await r.process_frame; salto = maxf(salto, h.figura.osso("pelvis").distance_to(ant)); ant = h.figura.osso("pelvis")
	await r.q(3)
	ve("parado: chega ao chão sem saltos", h.estado != CombatFSM.E.DISMOUNT and salto < 0.35 and absf(h.global_position.y - j.no_chao(h.global_position).y) < 0.3, "%.1f s, maior passo %.2f m por quadro, a %.1f m" % [t() - a, salto, h.global_position.distance_to(de)])
	for caso in [["a trote", 0.6, false], ["a galope", 1.0, true]]:
		await sela(0.0); depressa = caso[2]
		for k in 80: rumo(0.0, caso[1]); await r.process_frame
		var v0: float = m.v; de = h.global_position; h.cavalo(); await r.q(2); var ar: int = h.estado; a = t()
		while h.estado == CombatFSM.E.AIR and t() - a < 3.0: await r.process_frame
		var no_chao: int = h.estado; await r.q(2); depressa = false
		ve(caso[0] + ": salta e segue o balanço", ar == CombatFSM.E.AIR and h.global_position.distance_to(de) > v0 * 0.35 and (no_chao == CombatFSM.E.DODGE) == (v0 > 6.0), "a %.1f m/s, cai a %.1f m, estado %d" % [v0, h.global_position.distance_to(de), no_chao]); vara(0, 0); await r.seg(0.8)
	await sela(0.0); depressa = true; h.folego = 200.0
	for k in 70: rumo(0.0); await r.process_frame
	h.cavalo(); await r.q(4); h.pede("golpe"); a = t()
	while h.estado == CombatFSM.E.AIR and t() - a < 3.0: await r.process_frame
	await r.q(1); ve("golpe ao cair da sela", h.estado == CombatFSM.E.ATTACK, "estado %d" % h.estado); depressa = false; await r.seg(1.2)
	await sela(0.0); h.desmonta(true); await r.seg(0.3); ve("atirado: voa", h.estado == CombatFSM.E.AIR or h.estado == CombatFSM.E.STAGGER); await r.seg(2.8)
	ve("atirado: levanta-se", h.fsm.livre(), "estado %d" % h.estado)

func camera():
	await sela(0.0); await r.seg(1.0); var d0: float = j.camara._dist; var f0: float = j.camara.lente.fov
	depressa = true
	for k in 110: rumo(0.0); await r.process_frame
	var d1: float = j.camara._dist; var f1: float = j.camara.lente.fov
	ve("a galope afasta-se", d1 > d0 + 1.4 and f1 > f0 + 8.0, "%.1f para %.1f m, %.0f para %.0f graus" % [d0, d1, f0, f1])
	var rolo := 0.0
	for k in 40: rumo(m.rumo + 1.2); await r.process_frame; rolo = maxf(rolo, absf(j.camara.escala.rolo))
	ve("deita-se pouco na curva", rolo > 0.02 and rolo < 0.2, "%.3f rad" % rolo)
	depressa = false; vara(0, 0)
	if h.estado == 12: h._larga_sela()
	await j.muda_para(CAMPO, 0.0); await r.seg(1.5); var longe: float = j.camara._dist
	await j.muda_para(Vector3(172, 0, 2754), PI * 0.5); await r.seg(2.5); var g: float = j.camara.escala.gigante
	ve("junto dos Guardiões recua", g > 0.4 and j.camara.escala.recuo > 1.0, "peso %.2f, %.1f m e %.1f m, ergue %.2f" % [g, longe, j.camara._dist, j.camara.escala.ergue])
	var topo: Vector2 = j.camara.lente.unproject_position(Vector3(136, j.mundo.altura(136, 2754) + 30.0, 2754)); var ecra: Vector2 = j.get_viewport().get_visible_rect().size
	ve("o topo cabe na imagem", topo.y > -ecra.y * 0.12, "%.0f de %.0f" % [topo.y, ecra.y])
	await j.muda_para(CAMPO, 0.0); await r.seg(2.0); ve("longe dele volta ao normal", j.camara.escala.gigante < 0.2, "%.2f" % j.camara.escala.gigante)
