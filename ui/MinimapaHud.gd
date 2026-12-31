class_name MinimapaHud
extends PecaHud
## Canto de cima à direita: um disco do mapa de pergaminho, a hora à volta e, por baixo, o que está em causa.
## Norte sempre em cima. Tocar abre o mapa grande.

const RAIO := 62.0
const A_PE := 120.0 ## metros do centro à borda
const A_CAVALO := 230.0
const HORA := {"dia": Color(0.96, 0.82, 0.48), "tarde": Color(0.95, 0.54, 0.24), "noite": Color(0.60, 0.72, 0.96)}
const SEPIA := Color(0.17, 0.10, 0.06)

var meio := Vector2.ZERO
var _t := 1.0
var _alcance := A_PE
var _avisos: Array[Array] = [] # [ícone, texto, forte]


func arruma() -> void:
	super()
	meio = Vector2(margem.end.x - 62 - RAIO, margem.position.y + RAIO + 9)


## Onde pode começar o que se põe por baixo do mapa.
func fundo() -> float:
	return meio.y + RAIO + 40 + _avisos.size() * 34


func avanca(delta: float) -> void:
	_t += delta
	if _t < 0.1: # dez vezes por segundo chegam
		return
	_t = 0.0
	_avisos = _que_avisos()
	_alcance = move_toward(_alcance, A_CAVALO if jogo.heroi.estado == HeroiCalcada.E.RIDE else A_PE, 9.0)
	var h := jogo.heroi.global_position
	var l := [Vector2(h.x, h.z).snappedf(0.5), snappedf(jogo.heroi.rotation.y, 0.06), int(jogo.vigilia.andamento() * 300.0), jogo.partida.fase, jogo.partida.dia, _avisos, margem, _alcance]
	for i in jogo.mestre.vivos():
		if i.estado != InimigoCalcada.E.RONDA:
			l.append(Vector2(i.global_position.x, i.global_position.z).snappedf(1.0))
	for f in jogo.mundo.fogos:
		l.append(f.aceso)
	for id: String in jogo.mundo.fogueiras:
		l.append(jogo.mundo.fogueiras[id].aceso)
	if OpcoesCalcada.fluidez:
		l.append(int(Engine.get_frames_per_second()))
	assina(l)


func _que_avisos() -> Array[Array]:
	var p := jogo.partida
	var l: Array[Array] = []
	for m: Array in [jogo.loba.marca(), jogo.colegios.marca(), jogo.cronicas.marca()]:
		if not m.is_empty():
			l.append(m)
	if GameState.is_training_area:
		return l
	var o: Variant = jogo.cronicas.alvo()
	if l.is_empty() and o != null and p.fase != "noite" and hud.calma > 0.5 and not jogo.fundos.ativo():
		var d := (o as Vector2).distance_to(Vector2(jogo.heroi.global_position.x, jogo.heroi.global_position.z))
		if d > 12.0:
			l.append(["livro", "%d m" % (int(d / 5.0) * 5) if d < 1000.0 else "%.1f km" % (d / 1000.0), false])
	if p.fase == "noite":
		l.append(["portao", "%d%%" % int(100.0 * p.portao / p.portao_max()), p.portao < p.portao_max() * 0.35])
	if p.fase in ["noite", "tarde"]:
		l.append(["fogo", "%d de 5" % jogo.vigilia.fogos_acesos(), p.fase == "tarde"])
	elif not p.recado.is_empty() and not p.recado.get("pago", false) and not p.recado.get("feito", false) and hud.calma > 0.5:
		l.append(["folha", "%d de %d" % [int(p.recado.n), int(DadosCalcada.RECADOS[int(p.recado.i)].n)], false])
	return l


func _draw() -> void:
	if not jogo or not hud.ligado:
		return
	var c := meio
	var h := jogo.heroi.global_position
	var eu := Vector2(h.x, h.z)
	mancha(c + Vector2(0, 14), Vector2(RAIO, RAIO) * 1.75, Color(TINTA, 0.42))
	disco(c, RAIO + 7, Color(TINTA, 0.80))
	if jogo.fundos.ativo():
		_planta(c, eu)
		return
	rodela_do_mapa(c, RAIO, eu, _alcance)
	anel(c, RAIO + 1, Color(0.10, 0.06, 0.04, 0.95), true)
	mancha(c - Vector2(0, RAIO - 13), Vector2(17, 15), Color(0.88, 0.78, 0.60))
	escreve(TITULO, "N", c - Vector2(0, RAIO - 20), 19, SEPIA, 1, false)
	var no := func(onde: Vector2) -> Vector2: return c + (onde - eu) / _alcance * RAIO
	var dentro := func(onde: Vector2, folga: float) -> bool: return (onde - eu).length() / _alcance * RAIO < RAIO - folga
	for f in jogo.mundo.fogos:
		var q := Vector2(f.global_position.x, f.global_position.z)
		if dentro.call(q, 8.0):
			icone("fogo", no.call(q), 10, Color(0.74, 0.16, 0.04) if f.aceso else Color(SEPIA, 0.62))
	for id: String in jogo.mundo.fogueiras:
		var f: FogoCalcada = jogo.mundo.fogueiras[id]
		var q := Vector2(f.global_position.x, f.global_position.z)
		if dentro.call(q, 8.0):
			losango(no.call(q), 6.4, SEPIA)
			losango(no.call(q), 4.4, BRASA if f.aceso else Color(0.70, 0.62, 0.48))
	for i in jogo.mestre.vivos():
		var q := Vector2(i.global_position.x, i.global_position.z)
		if i.estado != InimigoCalcada.E.RONDA and dentro.call(q, 5.0):
			draw_circle(no.call(q), 6.4 if i.ficha.chefe else 4.0, Color(0.95, 0.88, 0.76), true, -1.0, true)
			draw_circle(no.call(q), 5.0 if i.ficha.chefe else 2.8, Color(0.66, 0.05, 0.03), true, -1.0, true)
	if jogo.espera_gente(): # quem espera ao portão vê-se sempre, nem que seja na borda
		var q := (Vector2(NpcCallChip.MURO.x, NpcCallChip.MURO.z) - eu) / _alcance * RAIO
		disco(c + q.limit_length(RAIO - 9), 11, Color(0.96, 0.88, 0.74))
		icone("gente", c + q.limit_length(RAIO - 9), 9, Color(0.62, 0.09, 0.04))
	var o: Variant = jogo.cronicas.alvo()
	if o != null and not jogo.fundos.ativo(): # o que a história pede, sempre à vista, nem que seja na borda
		var q := ((o as Vector2) - eu) / _alcance * RAIO
		disco(c + q.limit_length(RAIO - 10), 11, Color(0.99, 0.80, 0.36))
		icone("livro", c + q.limit_length(RAIO - 10), 9, SEPIA)
	seta_do_heroi(c, 9.0, -jogo.heroi.rotation.y)
	_hora(c)
	var t := "Ensaio" if GameState.is_training_area else "%s %d" % [{"dia": "Dia", "tarde": "Tarde", "noite": "Noite"}.get(jogo.partida.fase, "Dia"), jogo.partida.dia]
	escreve(TITULO, t, c + Vector2(0, RAIO + 30), 26, OSSO, 1)
	if OpcoesCalcada.fluidez:
		escreve(FORTE, "%d fps" % int(Engine.get_frames_per_second()), Vector2(c.x - RAIO - 16, c.y - RAIO + 16), 18, OSSO, 2)
	var y := c.y + RAIO + 40
	for a in _avisos:
		_aviso(Vector2(c.x, y + 15), a)
		y += 34


## Debaixo da terra: as salas à volta, riscadas como numa planta.
func _planta(c: Vector2, eu: Vector2) -> void:
	disco(c, RAIO, Color(0.20, 0.16, 0.15))
	var k := RAIO / 42.0
	for q: Vector2 in jogo.fundos.fundo.planta():
		var p := (q - eu) * k
		if p.length() < RAIO - 5:
			draw_rect(Rect2(c + p - Vector2.ONE * k * 0.66, Vector2.ONE * k * 1.32), Color(0.86, 0.76, 0.58))
	for i in jogo.mestre.vivos():
		var p := (Vector2(i.global_position.x, i.global_position.z) - eu) * k
		if i.estado != InimigoCalcada.E.RONDA and p.length() < RAIO - 5:
			disco(c + p, 5.0 if i.ficha.chefe else 3.4, Color(0.66, 0.05, 0.03))
	anel(c, RAIO + 1, Color(0.10, 0.06, 0.04, 0.95), true)
	seta_do_heroi(c, 9.0, -jogo.heroi.rotation.y)
	escreve(TITULO, "Masmorra", c + Vector2(0, RAIO + 30), 26, OSSO, 1)
	var y := c.y + RAIO + 40
	for a in _avisos:
		_aviso(Vector2(c.x, y + 15), a)
		y += 34


## A hora: um arco à volta do mapa, com o sol ou a lua a andar na ponta.
func _hora(c: Vector2) -> void:
	if GameState.is_training_area:
		return
	var cor: Color = HORA.get(jogo.partida.fase, OSSO)
	var a := -PI * 0.5 + TAU * clampf(jogo.vigilia.andamento(), 0.0, 1.0)
	draw_arc(c, RAIO + 6, a, PI * 1.5, 64, Color(OSSO, 0.20), 1.6, true)
	draw_arc(c, RAIO + 6, -PI * 0.5, a, 64, cor, 3.0, true)
	var q := c + Vector2.from_angle(a) * (RAIO + 6)
	disco(q, 11, TINTA)
	icone(jogo.partida.fase if IconesTinta.ONDE.has(jogo.partida.fase) else "dia", q, 9.5, cor)


func _aviso(c: Vector2, a: Array) -> void:
	var w := FORTE.get_string_size(a[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 27
	var cor := BRASA if a[2] else OSSO
	faixa(Rect2(c - Vector2(w * 0.5 + 22, 17), Vector2(w + 44, 34)), Color(TINTA, 0.72))
	icone(a[0], c + Vector2(-w * 0.5 + 9, 0), 11, cor)
	escreve(FORTE, a[1], c + Vector2(-w * 0.5 + 27, 7), 20, cor if a[2] else OSSO, 0, false)
