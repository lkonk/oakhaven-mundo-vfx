class_name HudJogo
extends Control
## Interface de toque, teclado e controle, desenhada à mão numa só peça (vários dedos ao mesmo tempo).
## Teclado: WASD, rato, J golpe, K pesado, L defesa, Shift esquiva, Espaço salto, F poder, Q/E troca, Tab mira, R falar, M menu.
## Controle: X golpe, Y pesado, B esquiva, A salto, LB defesa, RB poder, cruzeta troca, R3 mira, Start menu.

const OSSO := Color(0.86, 0.80, 0.68)
const BRASA := Color(0.93, 0.45, 0.17)
const TINTA := Color(0.045, 0.04, 0.045)
const TITULO := preload("res://mundo_vfx/fontes/GrenzeGotisch.ttf")
const TEXTO := preload("res://mundo_vfx/fontes/AlegreyaSans-Medium.ttf")
const FORTE := preload("res://mundo_vfx/fontes/AlegreyaSans-Bold.ttf")
const ABAS: Array[String] = ["Viajar", "Poderes", "Hora", "Herói", "Invocar", "Ajuda"]
const TECLAS := {KEY_J: "golpe", KEY_K: "pesado", KEY_SHIFT: "esquiva", KEY_SPACE: "salto", KEY_F: "poder"}
const BOTOES := {JOY_BUTTON_X: "golpe", JOY_BUTTON_Y: "pesado", JOY_BUTTON_B: "esquiva", JOY_BUTTON_A: "salto", JOY_BUTTON_RIGHT_SHOULDER: "poder"}

var jogo: JogoTeste
var a_viajar := false
var a_disparar := false
var nitidez_fixa := false
var no_menu := false
var ligado := false

var _dedos := {} # índice -> papel
var _base := Vector2.ZERO
var _vara := Vector2.ZERO
var _margem := Rect2()
var _cmd := {} # nome -> Rect2/raio, recalculado ao mudar de tamanho
var _aba := 0
var _linhas: Array[Rect2] = []
var _escolha := 0
var _carga := ["", 0.0]
var _titulo := ["", "", 9.0]
var _aviso := ["", 9.0]
var _numeros: Array[Array] = []
var _sangue := 0.0
var _vida_lenta := 1.0
var _chefe: Inimigo
var _chefe_lento := 1.0
var _com: Morador
var _frase := 0
var _letras := 0.0
var _apertado := {}
var _corre_tecla := false
var _veu: ColorRect


func prepara(j: JogoTeste) -> void:
	jogo = j
	set_anchors_preset(PRESET_FULL_RECT)
	_veu = ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://mundo_vfx/shaders/viagem.gdshader")
	m.set_shader_parameter("ruido", preload("res://mundo_vfx/texturas/ruido.png"))
	m.set_shader_parameter("k", 0.0)
	_veu.material = m
	_veu.set_anchors_preset(PRESET_FULL_RECT)
	_veu.mouse_filter = MOUSE_FILTER_IGNORE
	_veu.show_behind_parent = true
	_veu.visible = false
	add_child(_veu)
	resized.connect(_arruma)
	_arruma()


func carrega(texto: String, quanto: float) -> void:
	_carga = [texto, quanto]
	queue_redraw()


func comeca() -> void:
	_carga[0] = ""
	ligado = true
	jogo.mestre.chefe_mudou.connect(func(i: Inimigo) -> void:
		_chefe = i
		_chefe_lento = 1.0)
	for i in jogo.mestre.todos:
		if i.ativo and i.ficha.chefe:
			_chefe = i


func cobre(sim: bool) -> void:
	a_viajar = true
	_solta_tudo()
	fecha_fala()
	_veu.visible = true
	var m: ShaderMaterial = _veu.material
	m.set_shader_parameter("proporcao", size.x / maxf(size.y, 1.0))
	var t := create_tween()
	t.tween_method(func(k: float) -> void: m.set_shader_parameter("k", k), 0.0 if sim else 1.0, 1.0 if sim else 0.0, 0.6 if sim else 0.9)
	await t.finished
	if not sim:
		_veu.visible = false
		a_viajar = false


func titulo(nome: String, frase: String) -> void:
	_titulo = [nome, frase, 0.0]


func aviso(texto: String) -> void:
	_aviso = [texto, 0.0]


func numero(onde: Vector3, dano: float) -> void:
	_numeros.append([onde + Vector3(randf_range(-0.2, 0.2), 0, 0), str(int(round(dano))), 0.0, dano > 30.0])
	if _numeros.size() > 14:
		_numeros.pop_front()


func sangra(q: float) -> void:
	_sangue = clampf(_sangue + 0.35 + q, 0.0, 1.0)


# ---------- Arrumação ----------

func _arruma() -> void:
	var w := Vector2(DisplayServer.window_get_size())
	var s := DisplayServer.get_display_safe_area()
	var e := size / Vector2(maxf(w.x, 1), maxf(w.y, 1))
	_margem = Rect2(Vector2(26, 18), size - Vector2(52, 36))
	if OS.has_feature("mobile") and s.size.x > 0:
		var a := Vector2(s.position) * e
		var b := size - Vector2(s.end) * e
		_margem = Rect2(Vector2(maxf(26, a.x), maxf(18, a.y)), Vector2.ZERO)
		_margem.end = size - Vector2(maxf(26, b.x), maxf(18, b.y))
	var c := _margem.end
	_cmd = {
		"golpe": [c + Vector2(-92, -100), 62.0],
		"pesado": [c + Vector2(-226, -64), 44.0],
		"esquiva": [c + Vector2(-216, -172), 44.0],
		"salto": [c + Vector2(-52, -222), 42.0],
		"defesa": [c + Vector2(-330, -58), 42.0],
		"poder": [c + Vector2(-152, -262), 50.0],
		"troca": [c + Vector2(-240, -268), 26.0],
		"mira": [c + Vector2(-46, -322), 30.0],
		"menu": [Vector2(c.x - 34, _margem.position.y + 34), 30.0],
		"falar": [Vector2(size.x * 0.5, size.y * 0.66), 46.0],
	}
	_base = Vector2(_margem.position.x + 130, c.y - 130)
	queue_redraw()


# ---------- Entrada ----------

func _input(e: InputEvent) -> void:
	if not ligado or a_viajar:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_toca(e.index, e.position * (size / get_viewport().get_visible_rect().size))
		else:
			_larga(e.index)
	elif e is InputEventScreenDrag:
		match _dedos.get(e.index, ""):
			"vara":
				_vara = ((e.position - _base) / 78.0).limit_length(1.35)
				if _vara.length() > 1.3:
					_base += (e.position - _base) - (e.position - _base).limit_length(78.0 * 1.35)
			"olhar":
				jogo.camara.gira(e.relative * 1.15)
	elif e is InputEventKey and not e.echo:
		_tecla(e.keycode, e.pressed)
	elif e is InputEventJoypadButton:
		_joy(e.button_index, e.pressed)


func _toca(i: int, p: Vector2) -> void:
	if no_menu:
		_toca_menu(p)
		return
	if _com:
		_adianta_fala()
		return
	for n: String in _cmd:
		if n == "falar" and not _pode_falar():
			continue
		if p.distance_to(_cmd[n][0]) < float(_cmd[n][1]) * 1.2:
			_dedos[i] = n
			_aperta(n)
			return
	if p.x < size.x * 0.42 and p.y > size.y * 0.25:
		_dedos[i] = "vara"
		_base = p.clamp(_margem.position + Vector2(80, 80), _margem.end - Vector2(80, 80))
		_vara = Vector2.ZERO
	else:
		_dedos[i] = "olhar"


func _larga(i: int) -> void:
	var n: String = _dedos.get(i, "")
	_dedos.erase(i)
	if n == "vara":
		_vara = Vector2.ZERO
		_base = Vector2(_margem.position.x + 130, _margem.end.y - 130)
	elif n == "defesa":
		jogo.heroi.defende = false
	_apertado.erase(n)


func _aperta(n: String) -> void:
	_apertado[n] = true
	match n:
		"defesa":
			jogo.heroi.defende = true
		"mira":
			_mira()
		"menu":
			abre_menu(_aba)
		"troca":
			_troca(1)
		"falar":
			_fala(jogo.perto_de_falar())
		_:
			jogo.heroi.pede(n)


func _solta_tudo() -> void:
	_dedos.clear()
	_apertado.clear()
	_vara = Vector2.ZERO
	if jogo.heroi:
		jogo.heroi.defende = false
		jogo.heroi.mover = Vector2.ZERO


func _tecla(k: int, desce: bool) -> void:
	if k == KEY_L:
		jogo.heroi.defende = desce
	elif k == KEY_CTRL:
		_corre_tecla = desce
	if not desce:
		return
	if no_menu:
		_anda_menu({KEY_UP: Vector2i(0, -1), KEY_W: Vector2i(0, -1), KEY_DOWN: Vector2i(0, 1), KEY_S: Vector2i(0, 1), KEY_LEFT: Vector2i(-1, 0), KEY_A: Vector2i(-1, 0), KEY_RIGHT: Vector2i(1, 0), KEY_D: Vector2i(1, 0)}.get(k, Vector2i.ZERO), k in [KEY_ENTER, KEY_SPACE], k in [KEY_M, KEY_ESCAPE])
		return
	if _com:
		if k in [KEY_R, KEY_SPACE, KEY_ENTER, KEY_J]:
			_adianta_fala()
		return
	if TECLAS.has(k):
		jogo.heroi.pede(TECLAS[k])
	elif k == KEY_TAB:
		_mira()
	elif k == KEY_Q:
		_troca(-1)
	elif k == KEY_E:
		_troca(1)
	elif k == KEY_R and _pode_falar():
		_fala(jogo.perto_de_falar())
	elif k in [KEY_M, KEY_ESCAPE]:
		abre_menu(_aba)


func _joy(b: int, desce: bool) -> void:
	if b == JOY_BUTTON_LEFT_SHOULDER:
		jogo.heroi.defende = desce
	if not desce:
		return
	if no_menu:
		_anda_menu({JOY_BUTTON_DPAD_UP: Vector2i(0, -1), JOY_BUTTON_DPAD_DOWN: Vector2i(0, 1), JOY_BUTTON_DPAD_LEFT: Vector2i(-1, 0), JOY_BUTTON_DPAD_RIGHT: Vector2i(1, 0)}.get(b, Vector2i.ZERO), b == JOY_BUTTON_A, b in [JOY_BUTTON_B, JOY_BUTTON_START])
		return
	if _com:
		_adianta_fala()
		return
	if b == JOY_BUTTON_X and _pode_falar() and not jogo.heroi.preso:
		_fala(jogo.perto_de_falar())
	elif BOTOES.has(b):
		jogo.heroi.pede(BOTOES[b])
	elif b == JOY_BUTTON_RIGHT_STICK:
		_mira()
	elif b == JOY_BUTTON_DPAD_LEFT:
		_troca(-1)
	elif b == JOY_BUTTON_DPAD_RIGHT:
		_troca(1)
	elif b == JOY_BUTTON_START:
		abre_menu(_aba)


func _mira() -> void:
	var h := jogo.heroi
	if h.preso:
		h.preso = false
		h.alvo = null
		return
	h.alvo = jogo.mestre.mais_perto(h.global_position, -jogo.camara.lente.global_basis.z * Vector3(1, 0, 1), 22.0)
	h.preso = h.alvo != null
	if not h.preso:
		aviso("Ninguém à vista")


func _troca(d: int) -> void:
	jogo.poder = posmod(jogo.poder + d, jogo.vfx.poderes.size())
	aviso(jogo.nome_poder(jogo.poder))


# ---------- Conversa ----------

func _pode_falar() -> bool:
	return _com == null and jogo.heroi.estado == HeroiJogo.E.LIVRE and jogo.perto_de_falar() != null


func _fala(m: Morador) -> void:
	if m == null:
		return
	_solta_tudo()
	_com = m
	_frase = 0
	_letras = 0.0
	m.fala(true)


func a_falar_com() -> Morador:
	return _com


func _adianta_fala() -> void:
	var f: Array = _com.ficha.falas
	if _letras < String(f[_frase]).length():
		_letras = 999.0
	elif _frase + 1 < f.size():
		_frase += 1
		_letras = 0.0
	else:
		fecha_fala()


func fecha_fala() -> void:
	if _com:
		_com.fala(false)
		_com = null


# ---------- Menu ----------

func abre_menu(aba: int) -> void:
	_solta_tudo()
	fecha_fala()
	no_menu = true
	_aba = aba
	_escolha = 0
	queue_redraw()


func fecha_menu() -> void:
	no_menu = false


func _itens() -> Array:
	match ABAS[_aba]:
		"Viajar":
			return JogoTeste.REGIOES.map(func(r: Dictionary) -> Array: return [r.nome, r.frase])
		"Poderes":
			var l := []
			for i in jogo.vfx.poderes.size():
				l.append([jogo.nome_poder(i), "em uso" if i == jogo.poder else ""])
			return l
		"Hora":
			var a: AtmosferaMundo = jogo.mundo.get_node("Atmosfera")
			return a.horas.map(func(h: AmbienteHora) -> Array: return [h.nome, ""])
		"Herói":
			return [["O Vigia", "Espada. De perto, golpes largos."], ["A Cinzeira", "Cajado. Brasas que perseguem."], ["Curar", "Vida e fôlego cheios."]]
		"Invocar":
			return jogo.mestre.fichas.map(func(f: FichaInimigo) -> Array: return [f.nome, "Vida %d" % f.vida]) + [["Limpar todos", ""]]
	return [["Nitidez: %d%%" % int(round(get_viewport().scaling_3d_scale * 100.0)), "Toque para mudar, se estiver lento."]]


func _faz_item(i: int) -> void:
	match ABAS[_aba]:
		"Viajar":
			fecha_menu()
			jogo.viaja(i)
		"Poderes":
			jogo.poder = i
			fecha_menu()
			aviso(jogo.nome_poder(i))
		"Hora":
			(jogo.mundo.get_node("Atmosfera") as AtmosferaMundo).muda(i, 2.0)
			fecha_menu()
		"Herói":
			if i < 2:
				jogo.heroi.veste(["vigia", "cinzeira"][i])
			else:
				jogo.heroi.cura_tudo()
			fecha_menu()
		"Invocar":
			fecha_menu()
			if i < jogo.mestre.fichas.size():
				jogo.invoca(jogo.mestre.fichas[i].quem)
			else:
				jogo.mestre.recolhe_tudo()
		"Ajuda":
			nitidez_fixa = true
			var e: Array[float] = [1.0, 0.8, 0.65, 0.5]
			var k := 0
			while k < e.size() and e[k] > get_viewport().scaling_3d_scale - 0.01:
				k += 1
			get_viewport().scaling_3d_scale = e[k % e.size()]


func _anda_menu(d: Vector2i, aceita: bool, sai: bool) -> void:
	if sai:
		fecha_menu()
	elif aceita:
		_faz_item(_escolha)
	elif d.x != 0:
		_aba = posmod(_aba + d.x, ABAS.size())
		_escolha = 0
	elif d.y != 0:
		_escolha = posmod(_escolha + d.y, _itens().size())


func _toca_menu(p: Vector2) -> void:
	var q := _quadro_menu()
	if not q.grow(14).has_point(p) or p.distance_to(_cmd.menu[0]) < 44.0:
		fecha_menu()
		return
	for i in ABAS.size():
		if _rect_aba(q, i).has_point(p):
			_aba = i
			_escolha = 0
			return
	for i in _linhas.size():
		if _linhas[i].has_point(p):
			_faz_item(i)
			return


func _quadro_menu() -> Rect2:
	var t := Vector2(minf(940.0, _margem.size.x - 120.0), minf(560.0, _margem.size.y - 20.0))
	return Rect2((size - t) * 0.5, t)


func _rect_aba(q: Rect2, i: int) -> Rect2:
	var w := q.size.x / ABAS.size()
	return Rect2(q.position + Vector2(w * i, 0), Vector2(w, 70))


# ---------- Quadro ----------

func _process(delta: float) -> void:
	if not ligado:
		return
	var h := jogo.heroi
	var m := _vara
	var d := Vector2.ZERO
	if not no_menu and _com == null and not a_viajar:
		d.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		d.y = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if j.length() > 0.18:
			d = j * 1.25
		var o := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if o.length() > 0.15:
			jogo.camara.gira(o * delta * 520.0)
		if d.length() > 0.1:
			m = d
	else:
		m = Vector2.ZERO
	a_disparar = _vara.length() > 1.15 or _corre_tecla or d.length() > 1.2
	h.mover = m.limit_length(1.0) if not h.morto else Vector2.ZERO
	_vida_lenta = lerpf(_vida_lenta, h.vida / h.vida_max, 1.0 - exp(-3.0 * delta))
	if _chefe:
		_chefe_lento = lerpf(_chefe_lento, maxf(_chefe.vida, 0.0) / _chefe.ficha.vida, 1.0 - exp(-3.0 * delta))
	_sangue = maxf(_sangue - delta * 1.1, 0.0)
	# em combate a legenda sai depressa da frente
	_titulo[2] += delta * (4.0 if jogo.heroi.preso or jogo.heroi.estado == HeroiJogo.E.GOLPE else 1.0)
	_aviso[1] += delta
	_letras += delta * 42.0
	for n in _numeros:
		n[2] += delta
	while not _numeros.is_empty() and _numeros[0][2] > 0.8:
		_numeros.pop_front()
	queue_redraw()


# ---------- Desenho ----------

func _draw() -> void:
	if _carga[0] != "":
		draw_rect(Rect2(Vector2.ZERO, size), TINTA)
		_escreve(TITULO, "Oakhaven", Vector2(size.x * 0.5, size.y * 0.46), 76, OSSO, 1)
		_escreve(TEXTO, _carga[0], Vector2(size.x * 0.5, size.y * 0.56), 24, Color(OSSO, 0.7), 1)
		var a := Vector2(size.x * 0.5 - 170, size.y * 0.62)
		draw_line(a, a + Vector2(340, 0), Color(OSSO, 0.18), 2.0)
		draw_line(a, a + Vector2(340 * float(_carga[1]), 0), BRASA, 3.0)
		return
	if not ligado or a_viajar:
		return
	_desenha_mundo()
	if _sangue > 0.0:
		_moldura(Color(0.45, 0.02, 0.02, _sangue * 0.6))
	if no_menu:
		_desenha_menu()
		return
	_desenha_barras()
	if _com:
		_desenha_fala()
		return
	_desenha_comandos()
	# um texto de cada vez: o título da região primeiro, depois os avisos
	if float(_titulo[2]) < 3.4:
		var k := smoothstep(0.0, 0.5, _titulo[2]) * smoothstep(3.4, 2.7, _titulo[2])
		_escreve(TITULO, _titulo[0], Vector2(size.x * 0.5, size.y * 0.30), 62, Color(OSSO, k), 1)
		_losango(Vector2(size.x * 0.5, size.y * 0.335), 5.0, Color(BRASA, k))
		for s: float in [-1.0, 1.0]:
			draw_line(Vector2(size.x * 0.5 + 16 * s, size.y * 0.335), Vector2(size.x * 0.5 + 150 * s, size.y * 0.335), Color(OSSO, k * 0.45), 1.5)
		_escreve(TEXTO, _titulo[1], Vector2(size.x * 0.5, size.y * 0.385), 24, Color(OSSO, k * 0.85), 1)
	elif float(_aviso[1]) < 1.3:
		var k := smoothstep(0.0, 0.1, _aviso[1]) * smoothstep(1.3, 0.9, _aviso[1])
		_escreve(TITULO, _aviso[0], Vector2(size.x * 0.5, size.y * 0.27), 38, Color(OSSO, k), 1)


func _escreve(f: Font, t: String, p: Vector2, tam: int, cor: Color, alinha := 0, largo := -1.0) -> void:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var o := p - Vector2([0.0, w * 0.5, w][alinha], 0)
	draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, largo, tam, 6, Color(TINTA, cor.a * 0.85))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, largo, tam, cor)


func _losango(c: Vector2, r: float, cor: Color, cheio := true) -> void:
	var p := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	if cheio:
		draw_colored_polygon(p, cor)
	else:
		p.append(p[0])
		draw_polyline(p, cor, 1.5, true)


func _moldura(cor: Color) -> void:
	var v := Color(cor, 0.0)
	var l := size.y * 0.30
	var s := size
	for q: Array in [[Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, l), Vector2(0, l)], [Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x, s.y - l), Vector2(0, s.y - l)], [Vector2.ZERO, Vector2(0, s.y), Vector2(l, s.y), Vector2(l, 0)], [Vector2(s.x, 0), Vector2(s.x, s.y), Vector2(s.x - l, s.y), Vector2(s.x - l, 0)]]:
		draw_polygon(PackedVector2Array(q), PackedColorArray([cor, cor, v, v]))


func _barra(p: Vector2, w: float, h: float, k: float, lenta: float, cor: Color) -> void:
	var corte := h * 0.7
	var forma := func(x: float) -> PackedVector2Array:
		var c := minf(corte, x)
		return PackedVector2Array([p, p + Vector2(x, 0), p + Vector2(maxf(x - c, 0.0), h), p + Vector2(0, h)])
	draw_colored_polygon(forma.call(w), Color(TINTA, 0.72))
	if lenta > k + 0.004:
		draw_colored_polygon(forma.call(w * lenta), Color(OSSO, 0.55))
	if k > 0.01:
		draw_colored_polygon(forma.call(w * k), cor)
	var b: PackedVector2Array = forma.call(w)
	b.append(b[0])
	draw_polyline(b, Color(OSSO, 0.5), 1.2, true)


func _desenha_barras() -> void:
	var h := jogo.heroi
	var p := _margem.position
	_escreve(TITULO, HeroiJogo.NOMES[h.quem], p + Vector2(2, 26), 28, OSSO)
	_barra(p + Vector2(0, 38), 290, 13, h.vida / h.vida_max, _vida_lenta, Color(0.60, 0.10, 0.08))
	_barra(p + Vector2(0, 56), 215, 7, h.folego / 100.0, 0.0, Color(0.52, 0.55, 0.36))
	if _chefe and _chefe.ativo and _chefe.estado != Inimigo.E.RONDA and _chefe.longe_de(h) < 40.0:
		var w := minf(520.0, size.x * 0.42)
		var o := Vector2((size.x - w) * 0.5, _margem.position.y + 34)
		_escreve(TITULO, _chefe.ficha.nome, Vector2(size.x * 0.5, o.y - 8), 28, OSSO, 1)
		_barra(o, w, 10, maxf(_chefe.vida, 0.0) / _chefe.ficha.vida, _chefe_lento, Color(0.25, 0.52, 0.62))


func _desenha_mundo() -> void:
	var c := jogo.camara.lente
	for i in jogo.mestre.vivos():
		if i.ficha.chefe or i.longe_de(jogo.heroi) > 22.0 or (i.vida >= i.ficha.vida and jogo.heroi.alvo != i):
			continue
		var p := i.global_position + Vector3(0, i.ficha.altura + 0.3, 0)
		if c.is_position_behind(p):
			continue
		var q := c.unproject_position(p)
		draw_rect(Rect2(q - Vector2(33, 2), Vector2(66, 5)), Color(TINTA, 0.75))
		draw_rect(Rect2(q - Vector2(32, 1), Vector2(64.0 * i.vida / i.ficha.vida, 3)), Color(0.72, 0.16, 0.10))
	var h := jogo.heroi
	if h.preso and h.alvo:
		var p := h.alvo.global_position + Vector3(0, h.alvo.ficha.altura * 0.6, 0)
		if not c.is_position_behind(p):
			_losango(c.unproject_position(p), 7.0, Color(1, 0.95, 0.85, 0.9))
			_losango(c.unproject_position(p), 13.0, Color(1, 0.95, 0.85, 0.5), false)
	for n in _numeros:
		if c.is_position_behind(n[0]):
			continue
		var k: float = n[2] / 0.8
		var q := c.unproject_position(n[0]) - Vector2(0, 44.0 * (1.0 - pow(1.0 - k, 2.0)))
		_escreve(FORTE, n[1], q, 32 if n[3] else 24, Color(BRASA if n[3] else OSSO, smoothstep(1.0, 0.55, k)), 1)


func _desenha_comandos() -> void:
	# vara
	var ativo := _vara != Vector2.ZERO
	draw_arc(_base, 78, 0, TAU, 48, Color(OSSO, 0.4 if ativo else 0.22), 2.0, true)
	for i in 4:
		var d := Vector2.from_angle(i * PI * 0.5)
		_losango(_base + d * 78, 4.0, Color(OSSO, 0.5))
	draw_circle(_base + _vara.limit_length(1.0) * 78, 30, Color(BRASA if a_disparar else OSSO, 0.5 if ativo else 0.25))
	for n: String in _cmd:
		if n == "falar":
			continue
		_botao(n)
	if _pode_falar():
		_botao("falar")


func _botao(n: String) -> void:
	var c: Vector2 = _cmd[n][0]
	var r: float = _cmd[n][1]
	var vivo: bool = _apertado.has(n) or (n == "defesa" and jogo.heroi.defende) or (n == "mira" and jogo.heroi.preso)
	draw_circle(c, r, Color(TINTA, 0.62 if vivo else 0.42))
	draw_arc(c, r, 0, TAU, 40, Color(BRASA if vivo else OSSO, 0.9 if vivo else 0.5), 2.0, true)
	var cor := Color(OSSO, 0.95)
	var e := r / 44.0
	var l := func(pts: Array, w := 3.0) -> void:
		var q := PackedVector2Array()
		for v: Vector2 in pts:
			q.append(c + v * e)
		draw_polyline(q, cor, w * maxf(e, 0.8), true)
	match n:
		"golpe":
			l.call([Vector2(-16, 18), Vector2(17, -19), Vector2(20, -24), Vector2(14, -21), Vector2(-18, 14)])
			l.call([Vector2(-20, 5), Vector2(-6, 19)])
			l.call([Vector2(-17, 17), Vector2(-24, 24)], 4.5)
		"pesado":
			l.call([Vector2(0, 24), Vector2(0, -8)], 4.5)
			l.call([Vector2(-17, -22), Vector2(17, -22), Vector2(17, -8), Vector2(-17, -8), Vector2(-17, -22)])
		"esquiva":
			l.call([Vector2(16, -12), Vector2(4, -20), Vector2(-12, -14), Vector2(-18, 2), Vector2(-10, 16), Vector2(8, 18), Vector2(19, 8)])
			l.call([Vector2(6, 2), Vector2(19, 8), Vector2(23, -6)])
		"salto":
			l.call([Vector2(-15, 0), Vector2(0, -17), Vector2(15, 0)])
			l.call([Vector2(-15, 15), Vector2(0, -2), Vector2(15, 15)])
		"defesa":
			l.call([Vector2(-17, -18), Vector2(0, -23), Vector2(17, -18), Vector2(15, 6), Vector2(0, 23), Vector2(-15, 6), Vector2(-17, -18)])
			l.call([Vector2(0, -23), Vector2(0, 23)], 1.5)
		"poder":
			var d := jogo.descanso()
			if d > 0.0:
				cor = Color(OSSO, 0.4)
				draw_arc(c, r - 5, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - d), 40, BRASA, 4.0, true)
			else:
				draw_arc(c, r - 5, 0, TAU, 40, Color(BRASA, 0.75), 2.5, true)
			l.call([Vector2(0, 22), Vector2(-14, 10), Vector2(-12, -4), Vector2(-4, -12), Vector2(-2, -25), Vector2(9, -11), Vector2(14, 4), Vector2(9, 17), Vector2(0, 22)])
			l.call([Vector2(0, 21), Vector2(-5, 11), Vector2(1, 1), Vector2(6, 11), Vector2(0, 21)], 2.0)
			_escreve(FORTE, jogo.nome_poder(jogo.poder), c - Vector2(0, r + 9), 17, Color(OSSO, 0.9), 1)
		"troca":
			l.call([Vector2(-8, -18), Vector2(12, 0), Vector2(-8, 18)], 4.0)
		"mira":
			_losango(c, 6.0, cor)
			_losango(c, 16.0, cor, false)
		"menu":
			for y: float in [-12.0, 0.0, 12.0]:
				l.call([Vector2(-18, y), Vector2(18, y)], 3.5)
		"falar":
			l.call([Vector2(-22, -16), Vector2(22, -16), Vector2(22, 10), Vector2(-2, 10), Vector2(-12, 21), Vector2(-12, 10), Vector2(-22, 10), Vector2(-22, -16)])
			_escreve(FORTE, "Falar com " + String(jogo.perto_de_falar().ficha.nome).get_slice(",", 0), c + Vector2(0, r + 24), 20, OSSO, 1)


func _desenha_fala() -> void:
	var w := minf(820.0, _margem.size.x - 60.0)
	var q := Rect2(Vector2((size.x - w) * 0.5, _margem.end.y - 138), Vector2(w, 128))
	draw_rect(q, Color(TINTA, 0.86))
	draw_line(q.position, q.position + Vector2(w, 0), Color(BRASA, 0.8), 2.0)
	_escreve(TITULO, _com.ficha.nome, q.position + Vector2(26, 38), 30, BRASA)
	var f: String = _com.ficha.falas[_frase]
	draw_multiline_string(TEXTO, q.position + Vector2(26, 72), f.left(int(_letras)), HORIZONTAL_ALIGNMENT_LEFT, w - 80, 25, 3, OSSO)
	if _letras >= f.length():
		_losango(q.end - Vector2(26, 24 + 3.0 * sin(Time.get_ticks_msec() * 0.006)), 6.0, BRASA)


func _desenha_menu() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.012, 0.6))
	var q := _quadro_menu()
	draw_rect(q, Color(TINTA, 0.95))
	draw_rect(q, Color(OSSO, 0.35), false, 1.5)
	for c: Vector2 in [q.position, q.end, Vector2(q.position.x, q.end.y), Vector2(q.end.x, q.position.y)]:
		_losango(c, 7.0, BRASA)
	for i in ABAS.size():
		var a := _rect_aba(q, i)
		_escreve(TITULO, ABAS[i], a.get_center() + Vector2(0, 10), 30, OSSO if i == _aba else Color(OSSO, 0.45), 1)
		if i == _aba:
			draw_line(Vector2(a.position.x + 24, a.end.y - 6), Vector2(a.end.x - 24, a.end.y - 6), BRASA, 3.0)
	draw_line(q.position + Vector2(0, 70), q.position + Vector2(q.size.x, 70), Color(OSSO, 0.2), 1.0)
	var it := _itens()
	_linhas.clear()
	var col := 2 if it.size() > 6 else 1
	var por := ceili(float(it.size()) / col)
	var topo := q.position.y + 84
	var alto := minf((q.size.y - 100) / por, 84.0)
	for i in it.size():
		var w := (q.size.x - 40) / col
		var r := Rect2(q.position.x + 20 + w * (i / por), topo + alto * (i % por), w - 8, alto - 8)
		_linhas.append(r)
		var tem: bool = it[i][1] == "em uso"
		draw_rect(r, Color(BRASA, 0.18) if i == _escolha and (Input.get_connected_joypads().size() > 0) or tem else Color(OSSO, 0.055))
		_losango(Vector2(r.position.x + 24, r.get_center().y), 5.0, BRASA if tem else Color(OSSO, 0.6), tem)
		var duas: bool = it[i][1] != "" and col == 1
		_escreve(FORTE, it[i][0], Vector2(r.position.x + 46, r.get_center().y + (-3 if duas else 9)), 26, OSSO)
		if duas:
			_escreve(TEXTO, it[i][1], Vector2(r.position.x + 46, r.get_center().y + 23), 20, Color(OSSO, 0.65))
	if ABAS[_aba] == "Ajuda":
		var y := topo + 110
		for t: String in ["Lado esquerdo: andar. Empurre até ao fim para disparar.", "Lado direito: arraste para olhar.", "Golpe três vezes para o combo; Pesado a correr faz a investida.", "Esquiva atravessa golpes. Defesa no instante certo apara.", "A seta ao lado do poder troca de poder.", "O brilho em cruz no inimigo avisa o golpe."]:
			_escreve(TEXTO, t, Vector2(q.position.x + 40, y), 22, Color(OSSO, 0.85))
			y += 36
