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
const MAPA := preload("res://assets/ui/mapa_canto.webp")
const PERGAMINHO := preload("res://assets/ui/pergaminho.webp")
const VELINO := preload("res://assets/ui/velino.webp")
## Pinceladas e lavagens, brancas: a cor dá-se ao desenhar. As casas estão em ferramentas/ui_tinta.py.
const TINTAS := preload("res://assets/ui/tinta.png")
const BARRA := Rect2(0, 130, 1024, 60)
const LINHA := Rect2(0, 192, 1024, 32)
const DISCO := Rect2(0, 256, 256, 256)
const ANEL := Rect2(256, 256, 256, 256)
const MANCHA := Rect2(512, 256, 256, 256)
const ANEL_LARGO := Rect2(768, 256, 256, 256)
const LAVAGEM := Rect2(0, 512, 1024, 256)
const CANTO := Rect2(0, 768, 256, 256)

var jogo: JogoCalcada
var margem := Rect2()
static var _folha_velino: StyleBoxTexture


func prende(j: JogoCalcada) -> void:
	jogo = j
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_preset(PRESET_FULL_RECT)
	resized.connect(arruma)
	arruma()


func arruma() -> void:
	margem = AreaSegura.margem(size)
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


## Parte o texto em linhas. As primeiras `quantas` são mais curtas em `recuo`.
func parte(t: String, largo: float, tam: int, recuo := 0.0, quantas := 0) -> PackedStringArray:
	var l := PackedStringArray()
	for trecho in t.split("\n"):
		var linha := ""
		for q in trecho.split(" "):
			var nova := q if linha == "" else linha + " " + q
			if linha != "" and TEXTO.get_string_size(nova, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > largo - (recuo if l.size() < quantas else 0.0):
				l.append(linha)
				linha = q
			else:
				linha = nova
		l.append(linha)
	return l


## Abre com uma capitular à altura de duas linhas, como num livro. Devolve a altura que ocupou.
func capitular(t: String, p: Vector2, largo: float, tam: int, cor: Color, letras := -1, forca := 1.0) -> float:
	if t.length() < 60 or not t.unicode_at(0) > 64: # curto, ou a começar por aspas: sem capitular
		return paragrafo(t, p, largo, tam, cor, letras)
	var alto := tam * 1.32
	var gt := int(tam * 2.9)
	var w := TITULO.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, gt).x + tam * 0.34
	var l := parte(t.substr(1), largo, tam, w, 2)
	var y := p.y
	if letras != 0:
		draw_string(TITULO, Vector2(p.x, y + tam + alto * 0.94), t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, gt, Color(BRASA, forca))
	letras = maxi(letras - 1, 0) if letras >= 0 else -1
	for i in l.size():
		var s := l[i]
		if letras >= 0:
			s = s.left(letras)
			letras = maxi(letras - l[i].length() - 1, 0)
		draw_string(TEXTO, Vector2(p.x + (w if i < 2 else 0.0), y + tam), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
		y += alto
	return maxf(y - p.y, alto * 2.0)


## A mesma conta sem desenhar, para saber a altura antes.
func altura_capitular(t: String, largo: float, tam: int) -> float:
	if t.length() < 60 or not t.unicode_at(0) > 64:
		return parte(t, largo, tam).size() * tam * 1.32
	var w := TITULO.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam * 2.9)).x + tam * 0.34
	return maxf(parte(t.substr(1), largo, tam, w, 2).size(), 2.0) * tam * 1.32


func losango(c: Vector2, r: float, cor: Color, cheio := true) -> void:
	var p := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	if cheio:
		draw_colored_polygon(p, cor)
	else:
		p.append(p[0])
		draw_polyline(p, cor, 1.5, true)


# ---------- Tinta ----------

func tinta(qual: Rect2, onde: Rect2, cor: Color) -> void:
	draw_texture_rect_region(TINTAS, onde, qual, cor)


## Uma pincelada ao comprido. As pontas secas não esticam; `vira` põe a ponta comprida à esquerda.
func faixa(r: Rect2, cor: Color, vira := false) -> void:
	var k := r.size.y / 128.0
	var e := minf(80.0 * k, r.size.x * 0.25)
	var d := minf(260.0 * k, r.size.x * 0.45)
	var partes: Array[Vector3] = [Vector3(0, 80, e), Vector3(80, 684, r.size.x - e - d), Vector3(764, 260, d)] # x, largura, largura no ecrã
	if vira:
		partes.reverse()
	var x := r.position.x
	for q in partes:
		tinta(Rect2(q.x, 0, -q.y if vira else q.y, 128), Rect2(x, r.position.y, q.z, r.size.y), cor)
		x += q.z


func disco(c: Vector2, r: float, cor: Color) -> void:
	tinta(DISCO, Rect2(c - Vector2.ONE * r * 1.10, Vector2.ONE * r * 2.20), cor)


func anel(c: Vector2, r: float, cor: Color, largo := false) -> void:
	var e := r * (1.16 if largo else 1.13)
	tinta(ANEL_LARGO if largo else ANEL, Rect2(c - Vector2.ONE * e, Vector2.ONE * e * 2.0), cor)


## Sombra macia por trás do que se lê: escurece o fundo sem desenhar uma caixa.
func mancha(c: Vector2, meia: Vector2, cor: Color) -> void:
	tinta(MANCHA, Rect2(c - meia, meia * 2.0), cor)


## Risco de pena, grosso no meio e fino nas pontas.
func fio(c: Vector2, meio: float, cor: Color, alto := 9.0) -> void:
	tinta(LINHA, Rect2(c - Vector2(meio, alto * 0.5), Vector2(meio * 2.0, alto)), cor)


## Barra fina de pincel: fundo a tinta, o que se perdeu há pouco (`lenta`) e o que resta, em `cor`.
func barra(r: Rect2, k: float, cor: Color, lenta := 0.0) -> void:
	tinta(BARRA, r.grow(1.5), Color(TINTA, 0.78 * cor.a))
	k = clampf(k, 0.0, 1.0)
	lenta = clampf(lenta, 0.0, 1.0)
	if lenta > k + 0.004:
		tinta(Rect2(BARRA.position + Vector2(BARRA.size.x * k, 0), Vector2(BARRA.size.x * (lenta - k), BARRA.size.y)), Rect2(r.position + Vector2(r.size.x * k, 0), Vector2(r.size.x * (lenta - k), r.size.y)), Color(OSSO, 0.62 * cor.a))
	if k > 0.004:
		tinta(Rect2(BARRA.position, Vector2(BARRA.size.x * k, BARRA.size.y)), Rect2(r.position, Vector2(r.size.x * k, r.size.y)), cor)


## Um filete com losango ao meio, das cercaduras de livro.
func filete(c: Vector2, meio: float, cor: Color) -> void:
	for s: float in [-1.0, 1.0]:
		tinta(Rect2(512, 192, 512 * s, 32), Rect2(c + Vector2(12.0 if s > 0.0 else -meio, -4), Vector2(meio - 12.0, 8)), cor)
	losango(c, 5.0, Color(BRASA, cor.a))


## Folha dos menus: velino queimado, com uma cercadura a pena nos cantos.
func quadro(r: Rect2, forca := 1.0, cantos := true) -> void:
	if _folha_velino == null:
		_folha_velino = StyleBoxTexture.new()
		_folha_velino.texture = VELINO
		_folha_velino.set_texture_margin_all(72.0)
	_folha_velino.modulate_color = Color(1, 1, 1, forca)
	draw_style_box(_folha_velino, r.grow(14))
	if not cantos:
		return
	var l := minf(74.0, minf(r.size.x, r.size.y) * 0.2)
	for x: float in [0.0, 1.0]:
		for y: float in [0.0, 1.0]:
			var o := r.position + r.size * Vector2(x, y) - Vector2(l * x, l * y) + Vector2(8.0 - 16.0 * x, 8.0 - 16.0 * y)
			tinta(Rect2(CANTO.position, CANTO.size * Vector2(1.0 - 2.0 * x, 1.0 - 2.0 * y)), Rect2(o, Vector2(l, l)), Color(BRASA, 0.62 * forca))


## Ícone à pena, da folha de ferramentas/ui_tinta.py. `r` é meia altura.
func icone(n: String, c: Vector2, r: float, cor: Color, giro := 0.0) -> void:
	var e := r * 1.0833
	if giro == 0.0:
		draw_texture_rect_region(IconesTinta.FOLHA, Rect2(c - Vector2(e, e), Vector2(e, e) * 2.0), IconesTinta.casa(n), cor)
		return
	draw_set_transform(c, giro)
	draw_texture_rect_region(IconesTinta.FOLHA, Rect2(-e, -e, e * 2.0, e * 2.0), IconesTinta.casa(n), cor)
	draw_set_transform(Vector2.ZERO)


func risco(c: Vector2, e: float, pts: Array, cor: Color, w := 2.6) -> void:
	var q := PackedVector2Array()
	for v: Vector2 in pts:
		q.append(c + v * e)
	draw_polyline(q, cor, w, true)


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
	for i in 48:
		var d := Vector2.from_angle(TAU * i / 48)
		p.append(c + d * r)
		uv.append((meio + d * raio_mundo) / TerrainGenerator.LADO + Vector2(0.5, 0.5))
	draw_colored_polygon(p, Color(0.90, 0.87, 0.82), uv, MAPA)


## O herói visto de cima: ponta de seta a tinta, com um fio claro à volta para se ler em qualquer fundo.
func seta_do_heroi(c: Vector2, r: float, giro: float) -> void:
	icone("seta", c, r * 1.36, Color(0.95, 0.90, 0.78), giro)
	icone("seta", c, r, Color(0.46, 0.07, 0.04), giro)
