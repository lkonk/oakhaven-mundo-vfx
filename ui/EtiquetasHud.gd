class_name EtiquetasHud
extends PecaHud
## O que se cola ao mundo: vida dos inimigos, mira, números de dano e o sangue nas bordas.

const DURA := 0.8

var _numeros: Array[Array] = [] # [onde, texto, idade, forte]
var _sangue := 0.0
var _havia := false
## Inimigo de guarda partida ao alcance da execução. O botão do golpe acende-se por ele.
var executavel: InimigoCalcada


func recomeca() -> void:
	_numeros.clear()
	_sangue = 0.0
	super()


func numero(onde: Vector3, dano: float) -> void:
	_numeros.append([onde + Vector3(randf_range(-0.2, 0.2), 0, 0), str(int(round(dano))), 0.0, dano > 34.0])
	if _numeros.size() > 14:
		_numeros.pop_front()


func sangra(q: float) -> void:
	_sangue = clampf(_sangue + 0.35 + q, 0.0, 1.0)


func avanca(delta: float) -> void:
	_sangue = maxf(_sangue - delta * 1.1, 0.0)
	for n in _numeros:
		n[2] += delta
	while not _numeros.is_empty() and _numeros[0][2] > DURA:
		_numeros.pop_front()
	executavel = jogo.heroi.execucao.procura() if jogo.heroi.is_on_floor() and jogo.heroi.estado != CombatFSM.E.EXECUTE else null
	var ha := _sangue > 0.0 or not _numeros.is_empty() or _fraco() or jogo.heroi.preso or jogo.mestre.vivos().any(func(i: InimigoCalcada) -> bool: return _mostra(i) or i.exposto > 0.0)
	if ha or _havia: # segue a câmera: enquanto houver algo colado ao mundo, desenha sempre
		queue_redraw()
	_havia = ha


func _fraco() -> bool:
	return jogo.heroi.vida < jogo.heroi.vida_max * 0.28 and not jogo.heroi.morto


func _mostra(i: InimigoCalcada) -> bool:
	return not i.ficha.chefe and i.longe_de(jogo.heroi) < 22.0 and (i.vida < i.vida_cheia or jogo.heroi.alvo == i or i.guarda != "")


func _draw() -> void:
	if not jogo or not hud.ligado:
		return
	if _sangue > 0.0:
		_moldura(Color(0.42, 0.02, 0.02, _sangue * 0.6))
	elif _fraco():
		_moldura(Color(0.35, 0.02, 0.02, 0.22 + 0.08 * sin(Time.get_ticks_msec() * 0.004)))
	var c := jogo.camara.lente
	for i in jogo.mestre.vivos():
		if not _mostra(i):
			continue
		var p := i.global_position + Vector3(0, i.ficha.altura + 0.3, 0)
		if c.is_position_behind(p):
			continue
		var q := c.unproject_position(p)
		var forca := 1.0 if jogo.heroi.alvo == i else smoothstep(22.0, 14.0, i.longe_de(jogo.heroi))
		barra(Rect2(q - Vector2(31, 3), Vector2(62, 6)), i.vida / i.vida_cheia, Color(0.80, 0.17, 0.11, forca))
		if i._abalo > 0.0:
			barra(Rect2(q + Vector2(-31, 5), Vector2(62, 3)), i._abalo / i.ficha.firmeza, Color(0.92, 0.74, 0.38, forca))
		if i.guarda != "":
			_marca_guarda(i, q + Vector2(-46, 0), forca)
	var h := jogo.heroi
	if h.preso and h.alvo:
		var p := h.alvo.global_position + Vector3(0, h.alvo.ficha.altura * 0.6, 0)
		if not c.is_position_behind(p):
			var q := c.unproject_position(p)
			icone("mira", q, 17, Color(TINTA, 0.55))
			icone("mira", q, 15, Color(1, 0.95, 0.85, 0.92))
	for i in jogo.mestre.vivos():
		if i.exposto > 0.0 and h.estado != CombatFSM.E.EXECUTE:
			_marca_execucao(i, c)
	for n in _numeros:
		if c.is_position_behind(n[0]):
			continue
		var k: float = n[2] / DURA
		var q := c.unproject_position(n[0]) - Vector2(0, 40.0 * (1.0 - pow(1.0 - k, 2.0)))
		escreve(FORTE, n[1], q, int((31.0 if n[3] else 23.0) * (1.0 + 0.35 * smoothstep(0.16, 0.0, k))), Color(BRASA if n[3] else OSSO, smoothstep(1.0, 0.55, k)), 1)


const SINAL_GUARDA := {"controle": "prumo", "forca": "vento", "dano": "fogo"}


## A guarda mágica: a cor e o sinal dizem que categoria a parte; o arco, quanto lhe resta.
func _marca_guarda(i: InimigoCalcada, q: Vector2, forca: float) -> void:
	var cor: Color = InimigoCalcada.COR_GUARDA[i.guarda]
	disco(q, 13, Color(TINTA, 0.78 * forca))
	draw_arc(q, 13, -PI * 0.5, -PI * 0.5 + TAU * i.guarda_q, 24, Color(cor, forca), 2.6, true)
	icone(SINAL_GUARDA[i.guarda], q, 8, Color(cor.lightened(0.35), forca))


## Guarda partida: um losango no peito que se fecha com o tempo que resta. Ao alcance, acende e diz a tecla.
func _marca_execucao(i: InimigoCalcada, c: Camera3D) -> void:
	var p := i.global_position + Vector3(0, i.ficha.altura * 0.62, 0)
	if c.is_position_behind(p):
		return
	var q := c.unproject_position(p)
	var perto := i == executavel
	var cheio := jogo.heroi.dados.exposto_chefe if i.ficha.chefe else jogo.heroi.dados.exposto
	var r := lerpf(13.0, 30.0, clampf(i.exposto / cheio, 0.0, 1.0)) * (1.0 + (0.07 * sin(Time.get_ticks_msec() * 0.018) if perto else 0.0))
	losango(q, r + 2.5, Color(TINTA, 0.65), false)
	losango(q, r, Color(BRASA if perto else OSSO, 0.98 if perto else 0.6), false)
	losango(q, 5.0, Color(BRASA if perto else OSSO, 0.95))
	if perto and InputRouter.fisico:
		glifo("golpe", q + Vector2(0, r + 22.0), 15)


func _moldura(cor: Color) -> void:
	var v := Color(cor, 0.0)
	var s := size
	var l := minf(s.y, s.x) * 0.30
	for q: Array in [[Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, l), Vector2(0, l)], [Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x, s.y - l), Vector2(0, s.y - l)], [Vector2.ZERO, Vector2(0, s.y), Vector2(l, s.y), Vector2(l, 0)], [Vector2(s.x, 0), Vector2(s.x, s.y), Vector2(s.x - l, s.y), Vector2(s.x - l, 0)]]:
		draw_polygon(PackedVector2Array(q), PackedColorArray([cor, cor, v, v]))
