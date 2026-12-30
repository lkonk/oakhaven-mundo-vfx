class_name TracoCalcada
extends Control
## Base do HUD e dos painéis: letras, tintas, ícones e a margem segura do ecrã.

const OSSO := Color(0.86, 0.80, 0.68)
const BRASA := Color(0.93, 0.50, 0.20)
const TINTA := Color(0.040, 0.038, 0.044)
const SANGUE := Color(0.60, 0.10, 0.08)
const MAR := Color(0.30, 0.58, 0.60)
const TITULO := preload("res://mundo_vfx/fontes/GrenzeGotisch.ttf")
const TEXTO := preload("res://mundo_vfx/fontes/AlegreyaSans-Medium.ttf")
const FORTE := preload("res://mundo_vfx/fontes/AlegreyaSans-Bold.ttf")
const MAPA := preload("res://data/mapa.png")

var jogo: JogoCalcada
var margem := Rect2()


func prende(j: JogoCalcada) -> void:
	jogo = j
	set_anchors_preset(PRESET_FULL_RECT)
	resized.connect(arruma)
	arruma()


## Margem que foge do entalhe, dos cantos redondos e da barra de baixo.
func arruma() -> void:
	var w := Vector2(DisplayServer.window_get_size())
	var s := DisplayServer.get_display_safe_area()
	var e := size / Vector2(maxf(w.x, 1), maxf(w.y, 1))
	var a := Vector2(24, 16)
	var b := Vector2(24, 16)
	if OS.has_feature("mobile") and s.size.x > 0:
		a = a.max(Vector2(s.position) * e)
		b = b.max((w - Vector2(s.end)) * e)
	margem = Rect2(a, size - a - b)
	queue_redraw()


func de_pe() -> bool:
	return size.y > size.x


func escreve(f: Font, t: String, p: Vector2, tam: int, cor: Color, alinha := 0, borda := true) -> void:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var o := p - Vector2([0.0, w * 0.5, w][alinha], 0)
	if borda:
		draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(TINTA, cor.a * 0.8))
	draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


## Letra que encolhe até caber em `largo`.
func cabe(f: Font, t: String, tam: int, largo: float) -> int:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	return tam if w <= largo else maxi(int(tam * largo / w), 12)


## Texto em várias linhas; devolve a altura que ocupou.
func paragrafo(t: String, p: Vector2, largo: float, tam: int, cor: Color, letras := -1) -> float:
	var l := parte(t, largo, tam)
	var y := p.y
	for q in l:
		var s := q
		if letras >= 0:
			s = q.left(letras)
			letras = maxi(letras - q.length() - 1, 0)
		draw_string(TEXTO, Vector2(p.x, y + tam), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
		y += tam * 1.32
	return y - p.y


func parte(t: String, largo: float, tam: int) -> PackedStringArray:
	var l := PackedStringArray()
	for trecho in t.split("\n"):
		var linha := ""
		for q in trecho.split(" "):
			var nova := q if linha == "" else linha + " " + q
			if linha != "" and TEXTO.get_string_size(nova, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > largo:
				l.append(linha)
				linha = q
			else:
				linha = nova
		l.append(linha)
	return l


func losango(c: Vector2, r: float, cor: Color, cheio := true) -> void:
	var p := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	if cheio:
		draw_colored_polygon(p, cor)
	else:
		p.append(p[0])
		draw_polyline(p, cor, 1.5, true)


## Um filete com losango ao meio, das cercaduras de livro.
func filete(c: Vector2, meio: float, cor: Color) -> void:
	losango(c, 4.5, Color(BRASA, cor.a))
	for s: float in [-1.0, 1.0]:
		draw_line(c + Vector2(14 * s, 0), c + Vector2(meio * s, 0), cor, 1.2)
		losango(c + Vector2(meio * s, 0), 2.2, cor)


func quadro(r: Rect2, forca := 0.95) -> void:
	draw_rect(r, Color(TINTA, forca))
	draw_rect(r, Color(OSSO, 0.30), false, 1.2)
	draw_rect(r.grow(-6), Color(OSSO, 0.10), false, 1.0)
	for c: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		losango(c, 6.0, TINTA)
		losango(c, 6.0, Color(BRASA, 0.9), false)


func risco(c: Vector2, e: float, pts: Array, cor: Color, w := 2.6) -> void:
	var q := PackedVector2Array()
	for v: Vector2 in pts:
		q.append(c + v * e)
	draw_polyline(q, cor, w, true)


## Ícones de um traço, numa caixa de -24 a 24.
func icone(n: String, c: Vector2, r: float, cor: Color) -> void:
	var e := r / 24.0
	var w := maxf(1.6, r * 0.10)
	match n:
		"golpe":
			risco(c, e, [Vector2(-10, 11), Vector2(11, -13), Vector2(14, -18), Vector2(8, -15), Vector2(-13, 7)], cor, w)
			risco(c, e, [Vector2(-15, 1), Vector2(-3, 13)], cor, w)
			risco(c, e, [Vector2(-11, 10), Vector2(-18, 17)], cor, w * 1.6)
		"pesado":
			risco(c, e, [Vector2(0, 18), Vector2(0, -5)], cor, w * 1.5)
			risco(c, e, [Vector2(-13, -17), Vector2(13, -17), Vector2(13, -5), Vector2(-13, -5), Vector2(-13, -17)], cor, w)
		"esquiva":
			risco(c, e, [Vector2(12, -9), Vector2(3, -15), Vector2(-9, -11), Vector2(-14, 1), Vector2(-8, 12), Vector2(6, 14), Vector2(14, 6)], cor, w)
			risco(c, e, [Vector2(5, 1), Vector2(14, 6), Vector2(17, -5)], cor, w)
		"salto":
			risco(c, e, [Vector2(-12, 1), Vector2(0, -13), Vector2(12, 1)], cor, w)
			risco(c, e, [Vector2(-12, 13), Vector2(0, -1), Vector2(12, 13)], cor, w)
		"defesa":
			risco(c, e, [Vector2(-13, -14), Vector2(0, -18), Vector2(13, -14), Vector2(12, 4), Vector2(0, 18), Vector2(-12, 4), Vector2(-13, -14)], cor, w)
			risco(c, e, [Vector2(0, -18), Vector2(0, 18)], cor, w * 0.6)
		"poder":
			risco(c, e, [Vector2(0, 17), Vector2(-11, 8), Vector2(-9, -3), Vector2(-3, -9), Vector2(-2, -19), Vector2(7, -8), Vector2(11, 3), Vector2(7, 13), Vector2(0, 17)], cor, w)
			risco(c, e, [Vector2(0, 16), Vector2(-4, 8), Vector2(1, 1), Vector2(5, 8), Vector2(0, 16)], cor, w * 0.7)
		"frasco":
			risco(c, e, [Vector2(-4, -17), Vector2(-4, -6), Vector2(-11, 6), Vector2(-9, 16), Vector2(9, 16), Vector2(11, 6), Vector2(4, -6), Vector2(4, -17)], cor, w)
			risco(c, e, [Vector2(-7, -17), Vector2(7, -17)], cor, w)
			risco(c, e, [Vector2(-10, 5), Vector2(10, 5)], cor, w * 0.7)
		"troca":
			risco(c, e, [Vector2(-6, -13), Vector2(9, 0), Vector2(-6, 13)], cor, w * 1.2)
		"mira":
			losango(c, 5.0 * e, cor)
			losango(c, 15.0 * e, cor, false)
		"menu":
			for y: float in [-9.0, 0.0, 9.0]:
				risco(c, e, [Vector2(-13, y), Vector2(13, y)], cor, w)
		"usar":
			risco(c, e, [Vector2(-8, 16), Vector2(-14, 0), Vector2(-10, -3), Vector2(-5, 4), Vector2(-5, -16), Vector2(0, -16), Vector2(1, -3), Vector2(12, 0), Vector2(11, 16)], cor, w)
		"gente":
			draw_arc(c + Vector2(0, -8) * e, 6.5 * e, 0, TAU, 14, cor, w, true)
			risco(c, e, [Vector2(-12, 16), Vector2(-9, 4), Vector2(9, 4), Vector2(12, 16)], cor, w)
		"moedas":
			draw_arc(c, 13 * e, 0, TAU, 18, cor, w, true)
			losango(c, 6 * e, cor, false)
		"ferro":
			risco(c, e, [Vector2(-15, 9), Vector2(-9, -7), Vector2(9, -7), Vector2(15, 9), Vector2(-15, 9)], cor, w)
		"turfa":
			risco(c, e, [Vector2(-14, 12), Vector2(-14, 2), Vector2(14, 2), Vector2(14, 12), Vector2(-14, 12)], cor, w)
			risco(c, e, [Vector2(-8, 2), Vector2(-8, -8), Vector2(9, -8), Vector2(9, 2)], cor, w)
		"portao":
			risco(c, e, [Vector2(-13, 15), Vector2(-13, -5), Vector2(0, -17), Vector2(13, -5), Vector2(13, 15)], cor, w)
			for x: float in [-6.0, 0.0, 6.0]:
				risco(c, e, [Vector2(x, 15), Vector2(x, -9 + absf(x) * 0.6)], cor, w * 0.7)
		"xp":
			losango(c, 12 * e, cor, false)
			losango(c, 5 * e, cor)


const COR_XBOX := {"A": Color(0.42, 0.72, 0.30), "B": Color(0.80, 0.28, 0.22), "X": Color(0.30, 0.52, 0.82), "Y": Color(0.86, 0.68, 0.22)}
const COR_PS := {"cruz": Color(0.56, 0.68, 0.92), "bola": Color(0.88, 0.40, 0.38), "quadrado": Color(0.86, 0.56, 0.76), "triangulo": Color(0.42, 0.78, 0.66)}
static var _capa_tecla: StyleBoxFlat


## A tecla ou o botão que faz `acao`, desenhado como está no aparelho em uso. Devolve meia largura.
func glifo(acao: String, c: Vector2, r: float, marca := -1, forca := 1.0) -> float:
	if marca < 0:
		marca = InputRouter.marca()
	var t: String = InputRouter.LETRAS[acao][marca] if InputRouter.LETRAS.has(acao) else "?"
	var fundo := Color(0.10, 0.098, 0.108, 0.95 * forca)
	var tinta := Color(OSSO, forca)
	var w := maxf(1.4, r * 0.13)
	if t.begins_with("seta_"):
		var qual := ["seta_cima", "seta_dir", "seta_baixo", "seta_esq"].find(t)
		var a := r * 0.36
		draw_colored_polygon(PackedVector2Array([c + Vector2(-a, -r), c + Vector2(a, -r), c + Vector2(a, -a), c + Vector2(r, -a), c + Vector2(r, a), c + Vector2(a, a), c + Vector2(a, r), c + Vector2(-a, r), c + Vector2(-a, a), c + Vector2(-r, a), c + Vector2(-r, -a), c + Vector2(-a, -a)]), fundo)
		draw_polyline(PackedVector2Array([c + Vector2(-a, -r), c + Vector2(a, -r), c + Vector2(a, -a), c + Vector2(r, -a), c + Vector2(r, a), c + Vector2(a, a), c + Vector2(a, r), c + Vector2(-a, r), c + Vector2(-a, a), c + Vector2(-r, a), c + Vector2(-r, -a), c + Vector2(-a, -a), c + Vector2(-a, -r)]), Color(OSSO, 0.45 * forca), 1.2, true)
		var g := qual * PI * 0.5
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.94).rotated(g), c + Vector2(a * 0.95, -a * 0.9).rotated(g), c + Vector2(-a * 0.95, -a * 0.9).rotated(g)]), Color(BRASA, forca))
		return r
	if marca == 0 or t in ["L", "R", "LB", "RB", "L1", "R1"]:
		var tam := int(r * (1.18 if t.length() < 3 else 0.98))
		var m := maxf(FORTE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x * 0.5 + r * 0.42, r)
		if _capa_tecla == null:
			_capa_tecla = StyleBoxFlat.new()
			_capa_tecla.set_border_width_all(1)
		_capa_tecla.bg_color = fundo
		_capa_tecla.border_color = Color(OSSO, 0.5 * forca)
		_capa_tecla.set_corner_radius_all(int(r * 0.34))
		if marca == 0: # tecla: o rebordo de baixo é mais grosso
			_capa_tecla.border_width_bottom = int(maxf(2.0, r * 0.2))
		else: # gatilho: arredondado do lado de fora
			_capa_tecla.border_width_bottom = 1
			_capa_tecla.corner_radius_top_left = int(r * (0.9 if t.begins_with("L") else 0.35))
			_capa_tecla.corner_radius_top_right = int(r * (0.9 if t.begins_with("R") else 0.35))
		draw_style_box(_capa_tecla, Rect2(c - Vector2(m, r * 0.86), Vector2(m * 2.0, r * 1.72)))
		escreve(FORTE, t, c + Vector2(0, tam * 0.33 - (r * 0.06 if marca == 0 else 0.0)), tam, tinta, 1, false)
		return m
	draw_circle(c, r, fundo)
	draw_arc(c, r, 0, TAU, 32, Color(OSSO, 0.5 * forca), 1.3, true)
	var e := r / 24.0
	if marca == 3 and COR_PS.has(t):
		var cor := Color(COR_PS[t], forca)
		match t:
			"cruz":
				draw_line(c + Vector2(-9, -9) * e, c + Vector2(9, 9) * e, cor, w, true)
				draw_line(c + Vector2(9, -9) * e, c + Vector2(-9, 9) * e, cor, w, true)
			"bola":
				draw_arc(c, 11 * e, 0, TAU, 28, cor, w, true)
			"quadrado":
				risco(c, e, [Vector2(-9, -9), Vector2(9, -9), Vector2(9, 9), Vector2(-9, 9), Vector2(-9, -9)], cor, w)
			"triangulo":
				risco(c, e, [Vector2(0, -12), Vector2(11, 8), Vector2(-11, 8), Vector2(0, -12)], cor, w)
		return r
	match t:
		"menu":
			for y: float in [-7.0, 0.0, 7.0]:
				draw_line(c + Vector2(-9, y) * e, c + Vector2(9, y) * e, tinta, w, true)
		"vista":
			risco(c, e, [Vector2(-10, -9), Vector2(4, -9), Vector2(4, 4), Vector2(-10, 4), Vector2(-10, -9)], tinta, w * 0.8)
			risco(c, e, [Vector2(8, -4), Vector2(10, -4), Vector2(10, 10), Vector2(-4, 10), Vector2(-4, 8)], tinta, w * 0.8)
		"+", "-":
			draw_line(c + Vector2(-10, 0) * e, c + Vector2(10, 0) * e, tinta, w * 1.2, true)
			if t == "+":
				draw_line(c + Vector2(0, -10) * e, c + Vector2(0, 10) * e, tinta, w * 1.2, true)
		"LS", "RS", "L3", "R3":
			draw_arc(c, r * 0.72, 0, TAU, 28, Color(OSSO, 0.35 * forca), 1.2, true)
			escreve(FORTE, t, c + Vector2(0, r * 0.32), int(r * 0.95), tinta, 1, false)
		_:
			var cor: Color = Color(COR_XBOX[t], forca) if marca == 2 and COR_XBOX.has(t) else tinta
			escreve(FORTE, t, c + Vector2(0, r * 0.46), int(r * 1.35), cor, 1, false)
	return r


## Um pedaço redondo do mapa. `meio` e `raio_mundo` em metros.
func rodela_do_mapa(c: Vector2, r: float, meio: Vector2, raio_mundo: float) -> void:
	var p := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 40:
		var d := Vector2.from_angle(TAU * i / 40)
		p.append(c + d * r)
		uv.append((meio + d * raio_mundo) / TerrainGenerator.LADO + Vector2(0.5, 0.5))
	draw_colored_polygon(p, Color(0.94, 0.92, 0.88), uv, MAPA)
