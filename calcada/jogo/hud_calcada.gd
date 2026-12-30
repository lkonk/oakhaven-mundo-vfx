class_name HudCalcada
extends TracoCalcada
## O que se vê a jogar: barras finas, relógio, minimapa, avisos (um de cada vez) e botões de toque.


var _dedos := {} # índice -> papel
var _base := Vector2.ZERO
var _vara := Vector2.ZERO
var _cmd := {} # nome -> [centro, raio]
var _titulo := ["", "", 9.0]
var _fila_titulos: Array[Array] = []
var _aviso := ["", 9.0]
var _notas: Array[Array] = [] # [texto, ícone, idade]
var _numeros: Array[Array] = []
var _sangue := 0.0
var _vida_lenta := 1.0
var _chefe: InimigoCalcada
var _chefe_lento := 1.0
var _apertado := {}
var _veu: ColorRect
var _ligado := false
var _calma := 0.0 # sobe fora de combate
var _raio_mapa := 58.0
var _meio_mapa := Vector2.ZERO


func prepara(j: JogoCalcada) -> void:
	_veu = ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://mundo_vfx/shaders/viagem.gdshader")
	m.set_shader_parameter("ruido", preload("res://mundo_vfx/texturas/ruido.png"))
	m.set_shader_parameter("k", 0.0)
	_veu.material = m
	_veu.mouse_filter = MOUSE_FILTER_IGNORE
	_veu.visible = false
	prende(j)
	j.painel.get_parent().add_child.call_deferred(_veu) # por cima dos painéis
	_veu.set_anchors_preset.call_deferred(PRESET_FULL_RECT)


func liga(sim: bool) -> void:
	_ligado = sim
	visible = sim
	_solta_tudo()
	_vida_lenta = 1.0
	_chefe = null
	_notas.clear()
	_fila_titulos.clear()
	if not jogo.mestre.chefe_mudou.is_connected(_novo_chefe):
		jogo.mestre.chefe_mudou.connect(_novo_chefe)


func _novo_chefe(i: InimigoCalcada) -> void:
	_chefe = i
	_chefe_lento = 1.0
	if i:
		jogo.sons.musica("chefe")


func cobre(sim: bool) -> void:
	_solta_tudo()
	_veu.visible = true
	var m: ShaderMaterial = _veu.material
	m.set_shader_parameter("proporcao", size.x / maxf(size.y, 1.0))
	var t := create_tween()
	t.tween_method(func(k: float) -> void: m.set_shader_parameter("k", k), 0.0 if sim else 1.0, 1.0 if sim else 0.0, 0.55 if sim else 0.8)
	await t.finished
	if not sim:
		_veu.visible = false


## Títulos esperam uns pelos outros; o mesmo não se repete.
func titulo(nome: String, frase: String) -> void:
	if _titulo[2] < 3.0 and _titulo[0] != nome:
		_fila_titulos.append([nome, frase, 0.0])
		if _fila_titulos.size() > 2:
			_fila_titulos.pop_front()
	else:
		_titulo = [nome, frase, 0.0]


## Deita fora o que ainda esperava vez: já passou a hora de o dizer.
func esquece() -> void:
	_fila_titulos.clear()
	_notas.clear()
	_titulo[2] = maxf(_titulo[2], 3.0)


func aviso(texto: String) -> void:
	_aviso = [texto, 0.0]


func nota(texto: String, qual: String) -> void:
	_notas.append([texto, qual, 0.0])
	if _notas.size() > 5:
		_notas.pop_front()


func numero(onde: Vector3, dano: float) -> void:
	_numeros.append([onde + Vector3(randf_range(-0.2, 0.2), 0, 0), str(int(round(dano))), 0.0, dano > 34.0])
	if _numeros.size() > 14:
		_numeros.pop_front()


func sangra(q: float) -> void:
	_sangue = clampf(_sangue + 0.35 + q, 0.0, 1.0)


func com_quem() -> MoradorCalcada:
	return jogo.painel.com


# ---------- Arrumação ----------

func arruma() -> void:
	super()
	var c := margem.end
	var pe := de_pe()
	_cmd = {
		"golpe": [c + Vector2(-86, -96), 58.0],
		"pesado": [c + Vector2(-212, -58), 40.0],
		"esquiva": [c + Vector2(-204, -160), 42.0],
		"salto": [c + Vector2(-54, -212), 38.0],
		"defesa": [c + Vector2(-312, -50), 38.0] if not pe else [c + Vector2(-306, -120), 36.0],
		"poder": [c + Vector2(-148, -252), 46.0],
		"troca": [c + Vector2(-232, -254), 22.0],
		"frasco": [c + Vector2(-300, -140), 32.0] if not pe else [c + Vector2(-60, -310), 32.0],
		"mira": [c + Vector2(-50, -302), 26.0] if not pe else [c + Vector2(-150, -346), 26.0],
		"menu": [Vector2(margem.end.x - 26, margem.position.y + 26), 24.0],
		"usar": [Vector2(size.x * 0.5, size.y * (0.70 if not pe else 0.60)), 34.0],
	}
	_raio_mapa = 58.0
	_meio_mapa = Vector2(margem.end.x - 126, margem.position.y + 66)
	_base = _base_casa()


func _base_casa() -> Vector2:
	return Vector2(margem.position.x + (126 if not de_pe() else 104), margem.end.y - 126)


# ---------- Entrada ----------

func _input(e: InputEvent) -> void:
	if not _ligado or jogo.painel.aberto():
		return
	jogo.comandos.escuta(e)
	if not jogo.a_correr:
		return
	if e is InputEventScreenTouch:
		var p: Vector2 = e.position * (size / get_viewport().get_visible_rect().size)
		if e.pressed:
			_toca(e.index, p)
		else:
			_larga(e.index)
	elif e is InputEventScreenDrag:
		match _dedos.get(e.index, ""):
			"vara":
				_vara = ((e.position - _base) / 74.0).limit_length(1.35)
				if _vara.length() > 1.3:
					_base += (e.position - _base) - (e.position - _base).limit_length(74.0 * 1.35)
			"olhar":
				jogo.camara.gira(e.relative * 1.15 * get_window().content_scale_factor)


func _toca(i: int, p: Vector2) -> void:
	if p.distance_to(_meio_mapa) < _raio_mapa:
		jogo.comandos.manda("mapa")
		return
	for n: String in _cmd:
		if n == "usar":
			if not jogo.usavel().is_empty() and _faixa_usar().grow(10).has_point(p):
				jogo.comandos.manda("usar")
				return
			continue
		if p.distance_to(_cmd[n][0]) < float(_cmd[n][1]) * 1.2:
			_dedos[i] = n
			_apertado[n] = true
			jogo.comandos.manda(n)
			return
	if p.x < size.x * 0.44 and p.y > size.y * (0.28 if not de_pe() else 0.5):
		_dedos[i] = "vara"
		_base = p.clamp(margem.position + Vector2(76, 76), margem.end - Vector2(76, 76))
		_vara = Vector2.ZERO
	else:
		_dedos[i] = "olhar"


func _larga(i: int) -> void:
	var n: String = _dedos.get(i, "")
	_dedos.erase(i)
	_apertado.erase(n)
	if n == "vara":
		_vara = Vector2.ZERO
		_base = _base_casa()
	elif n == "defesa":
		jogo.comandos.manda("defesa", false)


func _solta_tudo() -> void:
	_dedos.clear()
	_apertado.clear()
	_vara = Vector2.ZERO
	_base = _base_casa()
	if jogo and jogo.heroi:
		jogo.heroi.defende = false
		jogo.heroi.mover = Vector2.ZERO
		jogo.comandos.limpa()


# ---------- Quadro ----------

func _process(delta: float) -> void:
	if not _ligado:
		return
	delta /= maxf(Engine.time_scale, 0.05) # a pausa do golpe não congela a interface
	delta = minf(delta, 0.1)
	var h := jogo.heroi
	var c := jogo.comandos
	if jogo.a_correr and not jogo.painel.aberto():
		var m := _vara if _vara != Vector2.ZERO else c.vara
		c.disparar = _vara.length() > 1.15 or c.a_correr()
		h.mover = m.limit_length(1.0) if not h.morto else Vector2.ZERO
		if c.olhar != Vector2.ZERO:
			jogo.camara.gira(c.olhar * delta * 560.0)
	elif _vara != Vector2.ZERO or not _dedos.is_empty():
		_solta_tudo()
	_vida_lenta = lerpf(_vida_lenta, h.vida / h.vida_max, 1.0 - exp(-3.0 * delta))
	if _chefe:
		if not _chefe.ativo:
			_chefe = null
		else:
			_chefe_lento = lerpf(_chefe_lento, maxf(_chefe.vida, 0.0) / _chefe.vida_cheia, 1.0 - exp(-3.0 * delta))
	_sangue = maxf(_sangue - delta * 1.1, 0.0)
	var luta := h.preso or h.estado == HeroiCalcada.E.GOLPE or h._repouso < 4.0
	_calma = move_toward(_calma, 0.0 if luta else 1.0, delta * (3.0 if luta else 0.7))
	_titulo[2] += delta * (3.0 if h.preso or h.estado == HeroiCalcada.E.GOLPE else 1.0)
	if _titulo[2] > 3.4 and not _fila_titulos.is_empty():
		_titulo = _fila_titulos.pop_front()
	_aviso[1] += delta
	if not _notas.is_empty():
		_notas[0][2] += delta * (1.0 if _notas.size() < 3 else 1.8)
		if _notas[0][2] > 2.4:
			_notas.pop_front()
	for n in _numeros:
		n[2] += delta
	while not _numeros.is_empty() and _numeros[0][2] > 0.8:
		_numeros.pop_front()
	queue_redraw()


# ---------- Desenho ----------

func _draw() -> void:
	if not _ligado or jogo.painel.tapa():
		return
	_desenha_mundo()
	if _sangue > 0.0:
		_moldura(Color(0.42, 0.02, 0.02, _sangue * 0.6))
	elif jogo.heroi.vida < jogo.heroi.vida_max * 0.28 and not jogo.heroi.morto:
		_moldura(Color(0.35, 0.02, 0.02, 0.22 + 0.08 * sin(Time.get_ticks_msec() * 0.004)))
	if com_quem():
		return
	_desenha_barras()
	_desenha_canto()
	_desenha_comandos()
	_desenha_textos()


func _moldura(cor: Color) -> void:
	var v := Color(cor, 0.0)
	var s := size
	var l := minf(s.y, s.x) * 0.30
	for q: Array in [[Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, l), Vector2(0, l)], [Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x, s.y - l), Vector2(0, s.y - l)], [Vector2.ZERO, Vector2(0, s.y), Vector2(l, s.y), Vector2(l, 0)], [Vector2(s.x, 0), Vector2(s.x, s.y), Vector2(s.x - l, s.y), Vector2(s.x - l, 0)]]:
		draw_polygon(PackedVector2Array(q), PackedColorArray([cor, cor, v, v]))


func _barra(p: Vector2, w: float, h: float, k: float, lenta: float, cor: Color) -> void:
	var c := h * 0.9
	var f := func(x: float) -> PackedVector2Array:
		var q := minf(c, x)
		return PackedVector2Array([p, p + Vector2(x, 0), p + Vector2(maxf(x - q, 0.0), h), p + Vector2(0, h)])
	draw_colored_polygon(f.call(w), Color(TINTA, 0.66))
	if lenta > k + 0.004:
		draw_colored_polygon(f.call(w * clampf(lenta, 0.0, 1.0)), Color(OSSO, 0.5))
	if k > 0.01:
		draw_colored_polygon(f.call(w * clampf(k, 0.0, 1.0)), cor)
	draw_line(p + Vector2(0, h + 1), p + Vector2(w - c, h + 1), Color(OSSO, 0.28), 1.0)


func _desenha_barras() -> void:
	var h := jogo.heroi
	var p := margem.position + Vector2(30, 30)
	# anel: a experiência à volta, o nível no meio
	var n := jogo.partida.nivel()
	var de := DadosCalcada.xp_de(n)
	var k := float(jogo.partida.xp - de) / maxf(DadosCalcada.xp_de(n + 1) - de, 1.0)
	draw_circle(p, 27, Color(TINTA, 0.66))
	draw_arc(p, 27, 0, TAU, 40, Color(OSSO, 0.28), 1.4, true)
	draw_arc(p, 27, -PI * 0.5, -PI * 0.5 + TAU * k, 40, BRASA, 2.4, true)
	escreve(TITULO, str(n), p + Vector2(0, 10), 30, OSSO, 1)
	if jogo.partida.pontos > 0:
		losango(p + Vector2(20, -20), 6.0, BRASA)
	var b := p + Vector2(37, -22)
	var largo := minf(250.0, size.x * 0.34)
	_barra(b, largo * h.vida_max / 140.0 if h.vida_max < 140.0 else largo, 9, h.vida / h.vida_max, _vida_lenta, SANGUE)
	_barra(b + Vector2(0, 14), largo * 0.78, 5, h.folego / h.folego_max, 0.0, Color(0.52, 0.56, 0.34))
	_barra(b + Vector2(0, 23), largo * 0.60, 4, h.aprumo / h.aprumo_max, 0.0, Color(0.62, 0.60, 0.56))
	for i in 3: # fulgor
		var c := b + Vector2(8 + i * 20, 41)
		var q := clampf(h.fulgor - i, 0.0, 1.0)
		losango(c, 7.5, Color(TINTA, 0.7))
		if q > 0.02:
			losango(c, 6.5 * q, Color(0.50, 0.80, 0.95) if q >= 1.0 else Color(0.30, 0.45, 0.55))
		losango(c, 7.5, Color(OSSO, 0.55), false)
	if jogo.partida.heroi == "fernao":
		for i in 5:
			draw_circle(b + Vector2(84 + i * 13, 41), 3.6, Color(BRASA, 1.0) if i < h.calor else Color(TINTA, 0.7))
	elif jogo.partida.heroi == "gaspar" and h.curar_em > 0.0:
		draw_arc(b + Vector2(84, 41), 6, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - h.curar_em / 14.0), 20, BRASA, 2.0, true)
	if _calma > 0.02:
		var x := margem.position.x + 10
		for q: Array in [["gente", jogo.partida.gente], ["turfa", jogo.partida.turfa], ["ferro", jogo.partida.ferro], ["moedas", jogo.partida.moedas]]:
			icone(q[0], Vector2(x, p.y + 50), 9, Color(OSSO, 0.8 * _calma))
			escreve(FORTE, str(q[1]), Vector2(x + 13, p.y + 56), 18, Color(OSSO, 0.9 * _calma))
			x += 28 + FORTE.get_string_size(str(q[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 10
	if _chefe and _chefe.ativo and _chefe.estado not in [InimigoCalcada.E.RONDA] and _chefe.longe_de(h) < 60.0:
		var w := minf(480.0, size.x * 0.5)
		var o := Vector2((size.x - w) * 0.5, margem.position.y + (34 if not de_pe() else 168))
		escreve(TITULO, _chefe.ficha.nome, Vector2(size.x * 0.5, o.y - 7), 26, OSSO, 1)
		_barra(o, w, 8, maxf(_chefe.vida, 0.0) / _chefe.vida_cheia, _chefe_lento, MAR)


func _desenha_canto() -> void:
	var c := _meio_mapa
	var r := _raio_mapa
	var h := jogo.heroi.global_position
	var eu := Vector2(h.x, h.z)
	var alcance := 95.0
	draw_circle(c, r + 4, Color(TINTA, 0.75))
	rodela_do_mapa(c, r, eu, alcance)
	var ponto := func(onde: Vector2, cor: Color, t: float, prende := false) -> void:
		var d := (onde - eu) / alcance * r
		if d.length() > r - 5:
			if not prende:
				return
			d = d.limit_length(r - 5)
		losango(c + d, t, TINTA)
		losango(c + d, t - 1.4, cor)
	for f in jogo.mundo.fogos:
		ponto.call(Vector2(f.global_position.x, f.global_position.z), BRASA if f.aceso else Color(0.35, 0.33, 0.32), 5.0)
	for id: String in jogo.mundo.fogueiras:
		var f: FogoCalcada = jogo.mundo.fogueiras[id]
		ponto.call(Vector2(f.global_position.x, f.global_position.z), Color(0.95, 0.75, 0.4) if f.aceso else Color(0.5, 0.45, 0.4), 4.6)
	if _espera_gente():
		ponto.call(Vector2(0, 131), Color(0.55, 0.85, 0.95), 6.5, true)
	for i in jogo.mestre.vivos():
		if i.estado != InimigoCalcada.E.RONDA:
			ponto.call(Vector2(i.global_position.x, i.global_position.z), Color(0.8, 0.12, 0.08), 4.4 if not i.ficha.chefe else 7.0)
	var a := -jogo.heroi.rotation.y
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8).rotated(a), c + Vector2(5.5, 6).rotated(a), c + Vector2(0, 3).rotated(a), c + Vector2(-5.5, 6).rotated(a)]), Color(0.10, 0.05, 0.04))
	# relógio à volta: sol, tarde ou lua
	var k := jogo.vigilia.andamento()
	var cor: Color = {"dia": Color(0.95, 0.82, 0.5), "tarde": BRASA, "noite": Color(0.55, 0.68, 0.95)}.get(jogo.partida.fase, OSSO)
	draw_arc(c, r + 3, 0, TAU, 60, Color(OSSO, 0.35), 1.4, true)
	if not jogo.partida.treino:
		draw_arc(c, r + 3, -PI * 0.5, -PI * 0.5 + TAU * k, 60, cor, 3.2, true)
	var t := "Ensaio" if jogo.partida.treino else "%s %d" % [{"dia": "Dia", "tarde": "Tarde", "noite": "Noite"}.get(jogo.partida.fase, "Dia"), jogo.partida.dia]
	escreve(TITULO, t, c + Vector2(0, r + 26), 24, OSSO, 1)
	if OpcoesCalcada.fluidez:
		escreve(TEXTO, "%d fps" % int(Engine.get_frames_per_second()), Vector2(c.x - r - 46, c.y - r + 14), 17, OSSO, 1)
	var y := c.y + r + 36
	if jogo.partida.fase == "noite" and not jogo.partida.treino:
		_chip(Vector2(margem.end.x, y), "portao", "%d%%" % int(100.0 * jogo.partida.portao / jogo.partida.portao_max()), jogo.partida.portao < jogo.partida.portao_max() * 0.35)
		_chip(Vector2(margem.end.x, y + 34), "turfa", "%d de 5 fogos" % jogo.vigilia.fogos_acesos(), false)
	elif jogo.partida.fase == "tarde":
		_chip(Vector2(margem.end.x, y), "turfa", "%d de 5 fogos" % jogo.vigilia.fogos_acesos(), true)
	elif _espera_gente():
		_chip(Vector2(margem.end.x, y), "gente", "Gente ao portão", true)
	elif not jogo.partida.recado.is_empty() and _calma > 0.5 and not jogo.partida.recado.get("pago", false):
		var q := DadosCalcada.RECADOS[int(jogo.partida.recado.i)]
		_chip(Vector2(margem.end.x, y), "xp", "Falar com Inês" if jogo.partida.recado.get("feito", false) else "Recado %d/%d" % [int(jogo.partida.recado.n), int(q.n)], jogo.partida.recado.get("feito", false))


func _espera_gente() -> bool:
	return jogo.partida.fase == "dia" and not jogo.partida.caravana.is_empty() and not jogo.partida.caravana.get("feita", false)


func _chip(dir: Vector2, qual: String, t: String, forte: bool) -> void:
	var w := FORTE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 42
	var r := Rect2(dir - Vector2(w, 0), Vector2(w, 28))
	draw_rect(r, Color(TINTA, 0.62))
	draw_line(r.position, r.position + Vector2(0, 28), BRASA if forte else Color(OSSO, 0.5), 2.0)
	icone(qual, r.position + Vector2(18, 14), 9, BRASA if forte else Color(OSSO, 0.85))
	escreve(FORTE, t, r.position + Vector2(33, 20), 17, OSSO, 0, false)


func _desenha_mundo() -> void:
	var c := jogo.camara.lente
	for i in jogo.mestre.vivos():
		if i.ficha.chefe or i.longe_de(jogo.heroi) > 22.0 or (i.vida >= i.vida_cheia and jogo.heroi.alvo != i):
			continue
		var p := i.global_position + Vector3(0, i.ficha.altura + 0.3, 0)
		if c.is_position_behind(p):
			continue
		var q := c.unproject_position(p)
		draw_rect(Rect2(q - Vector2(29, 2), Vector2(58, 4)), Color(TINTA, 0.75))
		draw_rect(Rect2(q - Vector2(28, 1), Vector2(56.0 * maxf(i.vida, 0.0) / i.vida_cheia, 2)), Color(0.75, 0.18, 0.12))
		if i._abalo > 0.0:
			draw_rect(Rect2(q + Vector2(-28, 3), Vector2(56.0 * minf(i._abalo / i.ficha.firmeza, 1.0), 1.5)), Color(0.9, 0.75, 0.4))
	var h := jogo.heroi
	if h.preso and h.alvo:
		var p := h.alvo.global_position + Vector3(0, h.alvo.ficha.altura * 0.6, 0)
		if not c.is_position_behind(p):
			losango(c.unproject_position(p), 5.0, Color(1, 0.95, 0.85, 0.9))
			losango(c.unproject_position(p), 11.0, Color(1, 0.95, 0.85, 0.45), false)
	for n in _numeros:
		if c.is_position_behind(n[0]):
			continue
		var k: float = n[2] / 0.8
		var q := c.unproject_position(n[0]) - Vector2(0, 40.0 * (1.0 - pow(1.0 - k, 2.0)))
		escreve(FORTE, n[1], q, 28 if n[3] else 21, Color(BRASA if n[3] else OSSO, smoothstep(1.0, 0.55, k)), 1)


func _desenha_textos() -> void:
	var x := size.x * 0.5
	var alto := size.y * (0.27 if not de_pe() else 0.30)
	if jogo.heroi.preso: # em luta, os títulos sobem e encolhem
		alto = size.y * 0.15
	if float(_titulo[2]) < 3.4:
		var k := smoothstep(0.0, 0.4, _titulo[2]) * smoothstep(3.4, 2.8, _titulo[2])
		escreve(TITULO, _titulo[0], Vector2(x, alto), cabe(TITULO, _titulo[0], 56 if not jogo.heroi.preso else 36, margem.size.x - 40), Color(OSSO, k), 1)
		filete(Vector2(x, alto + 20), 130, Color(OSSO, k * 0.5))
		escreve(TEXTO, _titulo[1], Vector2(x, alto + 52), cabe(TEXTO, _titulo[1], 23, margem.size.x - 40), Color(OSSO, k * 0.88), 1)
	elif float(_aviso[1]) < 1.4:
		var k := smoothstep(0.0, 0.1, _aviso[1]) * smoothstep(1.4, 1.0, _aviso[1])
		escreve(TITULO, _aviso[0], Vector2(x, alto), 34, Color(OSSO, k), 1)
	elif not _notas.is_empty():
		var n := _notas[0]
		var k := smoothstep(0.0, 0.2, n[2]) * smoothstep(2.4, 2.0, n[2])
		var w := FORTE.get_string_size(n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		icone(n[1], Vector2(x - w * 0.5 - 18, alto - 7), 11, Color(BRASA, k))
		escreve(FORTE, n[0], Vector2(x, alto), 22, Color(OSSO, k), 1)


func _faixa_usar() -> Rect2:
	var t: String = jogo.usavel().get("texto", "")
	var w := FORTE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 76
	return Rect2(_cmd.usar[0] - Vector2(w * 0.5, 23), Vector2(w, 46))


func _desenha_comandos() -> void:
	var u := jogo.usavel()
	if not u.is_empty():
		var r := _faixa_usar()
		draw_rect(r, Color(TINTA, 0.74))
		draw_line(r.position, r.position + Vector2(r.size.x, 0), Color(BRASA, 0.9), 1.6)
		draw_line(Vector2(r.position.x, r.end.y), r.end, Color(BRASA, 0.9), 1.6)
		var c := r.position + Vector2(28, 23)
		if jogo.comandos.fisico:
			escreve(FORTE, jogo.comandos.letra("usar"), c + Vector2(0, 7), 22, BRASA, 1)
		else:
			icone("usar", c, 14, BRASA)
		escreve(FORTE, u.texto, r.position + Vector2(54, 30), 21, OSSO, 0, false)
	if jogo.comandos.fisico:
		_letreiros()
		return
	var ativo := _vara != Vector2.ZERO
	draw_arc(_base, 74, 0, TAU, 48, Color(OSSO, 0.34 if ativo else 0.16), 1.5, true)
	for i in 4:
		losango(_base + Vector2.from_angle(i * PI * 0.5) * 74, 3.4, Color(OSSO, 0.42))
	draw_circle(_base + _vara.limit_length(1.0) * 74, 27, Color(BRASA if jogo.comandos.disparar else OSSO, 0.42 if ativo else 0.18))
	for n: String in _cmd:
		if n != "usar":
			_botao(n)


func _botao(n: String) -> void:
	var c: Vector2 = _cmd[n][0]
	var r: float = _cmd[n][1]
	var h := jogo.heroi
	var vivo: bool = _apertado.has(n) or (n == "defesa" and h.defende) or (n == "mira" and h.preso)
	draw_circle(c, r, Color(TINTA, 0.55 if vivo else 0.34))
	draw_arc(c, r, 0, TAU, 40, Color(BRASA if vivo else OSSO, 0.85 if vivo else 0.36), 1.5, true)
	var cor := Color(OSSO, 0.92)
	match n:
		"poder":
			_anel_poder(c, r - 5)
			var gemas: int = DadosCalcada.PODERES[jogo.partida.poder].gemas
			if h.fulgor < gemas - 0.001 and not jogo.partida.treino:
				cor = Color(OSSO, 0.35)
			for i in gemas:
				losango(c + Vector2((i - (gemas - 1) * 0.5) * 12, r - 2), 4.0, Color(0.5, 0.8, 0.95))
			if _calma > 0.3 or h.preso:
				escreve(FORTE, jogo.nome_poder(jogo.partida.poder), c - Vector2(0, r + 8), 16, Color(OSSO, 0.85), 1)
		"frasco":
			if h.frascos <= 0:
				cor = Color(OSSO, 0.3)
			escreve(FORTE, str(h.frascos), c + Vector2(r * 0.72, r * 0.9), 19, OSSO, 1)
	icone(n, c, r * 0.62, cor)


func _anel_poder(c: Vector2, r: float) -> void:
	var d := jogo.descanso()
	if d > 0.0:
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - d), 40, BRASA, 3.0, true)
	else:
		draw_arc(c, r, 0, TAU, 40, Color(BRASA, 0.7), 2.0, true)


## Com controle ou teclado, só o que muda: poder, frasco e as letras certas.
func _letreiros() -> void:
	var c := margem.end + Vector2(-44, -48)
	draw_circle(c, 34, Color(TINTA, 0.5))
	_anel_poder(c, 34)
	icone("poder", c, 20, Color(OSSO, 0.9))
	escreve(FORTE, jogo.comandos.letra("poder"), c + Vector2(0, 54), 17, Color(BRASA, 0.95), 1)
	escreve(FORTE, jogo.nome_poder(jogo.partida.poder), c - Vector2(-34, 44), 17, OSSO, 2)
	c.x -= 88
	draw_circle(c, 26, Color(TINTA, 0.5))
	draw_arc(c, 26, 0, TAU, 32, Color(OSSO, 0.4), 1.4, true)
	icone("frasco", c, 15, Color(OSSO, 0.9 if jogo.heroi.frascos > 0 else 0.3))
	escreve(FORTE, str(jogo.heroi.frascos), c + Vector2(20, 22), 18, OSSO, 1)
	escreve(FORTE, jogo.comandos.letra("frasco"), c + Vector2(0, 48), 17, Color(BRASA, 0.95), 1)
