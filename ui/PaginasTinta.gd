class_name PaginasTinta
extends TracoCalcada
## O motor das páginas: guarda a que está aberta, desenha-a e entende o dedo, as teclas e o controle.
## Uma página é um dicionário {tipo, titulo, sub, texto, itens, volta, ...}; um item, {nome, frase, faz, marca, apagado, icone, valor, barra}.
## tipos: "lado" (deixa ver a cena), "folha" (velino ao meio), "fala" (lavagem de tinta em baixo); "mapa" e
## "comandos" são desenhadas por quem herda. O conteúdo das páginas está em painel_calcada.gd.

const ABAS: Array[String] = ["Herói", "Peças", "Árvore", "Poderes", "Diário", "Jornada", "Opções"]
const DICAS: Array[String] = ["No instante certo, a defesa apara e deixa o outro aberto.", "Alternar arma e poder faz crescer o laço: cada elo bate mais 7%.", "O brilho em cruz na cara do inimigo avisa a pancada.",
	"Um fogo aceso na calçada atrasa quem sobe do mar.", "Antes de abrir o portão, repara no pormenor.", "A rebolar atravessam-se os golpes.", "Uma fogueira de vigia guarda a partida e deixa viajar.",
	"Guarda violeta parte-se com Controle, verde com Força, laranja com Dano.", "Quem voa contra uma parede sofre duas vezes.", "Um barril de breu ao pé deles vale um feitiço.", "Uma besta no ar não se defende: segue com a arma."]

var _pag := {}
var _alvos: Array[Array] = [] # [Rect2, índice do item ou Callable]
var _escolha := 0
var _premido := -1
var _rola := 0.0
var _rola_max := 0.0
var _lanco := 0.0 # a folha continua a deslizar depois de a largar
var _letras := 0.0
var _idade := 0.0
var _carga := ["", 0.0]
var _dica := randi() % DICAS.size()
var _aba := 0
var _dedo := Vector2.INF
var _arrasto := 0.0


func carrega(texto: String, quanto: float) -> void:
	_carga = [texto, quanto]
	queue_redraw()


func aberto() -> bool:
	return not _pag.is_empty() or _carga[0] != ""


## O menu de pausa mostra o herói de frente, ao lado da folha: a câmera pergunta aqui.
func mostra_heroi() -> bool:
	return _pag.get("abas", false)


## A página cobre o ecrã todo: o HUD escusa de se desenhar.
func tapa() -> bool:
	return _pag.get("tipo", "") in ["arvore", "folha", "mapa", "lado", "comandos"]


func _abre(p: Dictionary, som := "vira") -> void:
	_pag = p
	_escolha = 0
	for i in (p.get("itens", []) as Array).size():
		if p.itens[i].get("marca", false):
			_escolha = i
	_premido = -1
	_rola = 0.0
	_lanco = 0.0
	_letras = 0.0
	_idade = 0.0
	jogo.a_correr = false
	if som != "":
		AudioBusManager.diz(som)
	queue_redraw()


func item(nome: String, frase := "", faz := Callable(), marca := false, apagado := false, mais := {}) -> Dictionary:
	var d := {"nome": nome, "frase": frase, "faz": faz, "marca": marca, "apagado": apagado, "icone": "", "valor": "", "barra": -1.0}
	d.merge(mais, true)
	return d


# ---------- O que cada página própria responde ----------

func _desenha_mapa() -> void:
	pass


func _desenha_ajuda() -> void:
	pass


func _desenha_arvore() -> void:
	pass


func _desenha_ficha(_c: CharacterClassData, _r: Rect2) -> void:
	pass


func altura_ficha(_c: CharacterClassData, _w: float) -> float:
	return 0.0


func _vizinho(_dir: Vector2) -> void:
	pass


func _aceita_no_mapa() -> void:
	pass


func _arrasta_mapa(_quanto: Vector2) -> void:
	pass


func _afasta_mapa() -> void:
	pass


func _muda_aba(_i: int) -> void:
	pass


# ---------- Entrada ----------

func _input(e: InputEvent) -> void:
	if _pag.is_empty():
		return
	if e is InputEventScreenTouch:
		var p: Vector2 = e.position * (size / get_viewport().get_visible_rect().size)
		InputRouter.escuta_marca(e)
		if e.pressed:
			_dedo = p
			_arrasto = 0.0
			_lanco = 0.0
			var a := _alvo_em(p)
			_premido = a if a >= 0 and _alvos[a][1] is int else -1
			_premido = _alvos[_premido][1] if _premido >= 0 else -1
		elif _dedo != Vector2.INF:
			_dedo = Vector2.INF
			_premido = -1
			if _arrasto < 14.0:
				_toca(p)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenDrag:
		_arrasto += absf(e.relative.y) + absf(e.relative.x)
		if _arrasto >= 14.0:
			_premido = -1
			if _pag.tipo == "mapa":
				_arrasta_mapa(e.relative * (size / get_viewport().get_visible_rect().size))
				return
			_rola = clampf(_rola - e.relative.y, 0.0, _rola_max)
			_lanco = lerpf(_lanco, -e.velocity.y, 0.5)
		return
	InputRouter.escuta_marca(e)
	var o := InputRouter.no_menu(e)
	if o == "":
		return
	get_viewport().set_input_as_handled()
	var l: Array = _pag.get("itens", [])
	match o:
		"sobe", "desce", "esq", "dir":
			var d: Vector2 = {"sobe": Vector2(0, -1), "desce": Vector2(0, 1), "esq": Vector2(-1, 0), "dir": Vector2(1, 0)}[o]
			if _pag.tipo == "mapa":
				_vizinho(d)
			elif not l.is_empty():
				_escolha = _ao_lado(d, l.size())
				if _pag.has("heroi") and _escolha < 4:
					(l[_escolha].faz as Callable).call()
			AudioBusManager.diz("toque")
		"aceita":
			if _pag.tipo == "mapa":
				_aceita_no_mapa()
			elif _pag.tipo == "fala" and _letras < String(_pag.texto).length():
				_letras = 9999.0
			elif not l.is_empty():
				_faz(_escolha if not (_pag.has("heroi") and _escolha < 4) else 4)
		"volta":
			if _pag.get("volta", Callable()).is_valid():
				(_pag.volta as Callable).call()
		"aba-", "aba+":
			if _pag.tipo == "mapa":
				_afasta_mapa()
			elif _pag.get("abas", false):
				_muda_aba(_aba + (1 if o == "aba+" else -1))


## O item seguinte na direção pedida, pelo lugar que ocupa no ecrã. Sem nenhum nesse lado, dá a volta.
func _ao_lado(d: Vector2, quantos: int) -> int:
	var eu := Rect2()
	for a in _alvos:
		if a[1] is int and a[1] == _escolha:
			eu = a[0]
	var melhor := -1
	var nota := INF
	if eu.has_area():
		for a in _alvos:
			if not a[1] is int or a[1] == _escolha:
				continue
			var v: Vector2 = (a[0] as Rect2).get_center() - eu.get_center()
			var longe := v.dot(d)
			if longe > 6.0 and longe + absf(v.dot(d.orthogonal())) * 2.2 < nota:
				nota = longe + absf(v.dot(d.orthogonal())) * 2.2
				melhor = a[1]
	if melhor >= 0:
		return melhor
	return posmod(_escolha + int(d.x + d.y), quantos) # fora da vista (a folha rola) ou no fim


func _faz(i: int) -> void:
	var q: Dictionary = _pag.itens[i]
	if q.apagado or not (q.faz as Callable).is_valid():
		AudioBusManager.diz("toque", -8.0)
		return
	AudioBusManager.diz("toque")
	(q.faz as Callable).call()


func _alvo_em(p: Vector2) -> int:
	for i in range(_alvos.size() - 1, -1, -1):
		if (_alvos[i][0] as Rect2).has_point(p):
			return i
	return -1


func _toca(p: Vector2) -> void:
	if _pag.tipo == "fala" and _letras < String(_pag.texto).length():
		_letras = 9999.0
		return
	var a := _alvo_em(p)
	if a < 0:
		return
	if _alvos[a][1] is int:
		_escolha = _alvos[a][1]
		if _pag.tipo == "arvore": # o dedo escolhe; quem acende é o botão
			AudioBusManager.diz("toque")
		else:
			_faz(_escolha)
	else:
		AudioBusManager.diz("toque")
		(_alvos[a][1] as Callable).call()


# ---------- Desenho ----------

func _process(delta: float) -> void:
	if not aberto():
		return
	delta /= maxf(Engine.time_scale, 0.05)
	_letras += delta * 55.0
	_idade += delta
	if _dedo == Vector2.INF and absf(_lanco) > 8.0:
		_rola = clampf(_rola + _lanco * delta, 0.0, _rola_max)
		_lanco *= exp(-4.5 * delta)
	queue_redraw()


func _draw() -> void:
	if _carga[0] != "":
		_desenha_carga()
		return
	if _pag.is_empty():
		return
	_alvos.clear()
	match _pag.tipo:
		"mapa":
			_desenha_mapa()
		"lado":
			_desenha_lado()
		"fala":
			_desenha_fala()
		"comandos":
			_desenha_ajuda()
		"arvore":
			_desenha_arvore()
		_:
			_desenha_folha()


func _desenha_carga() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.030, 0.028, 0.032))
	var c := size * Vector2(0.5, 0.46)
	var tam := cabe(TITULO, "A Calçada dos Afogados", 80, margem.size.x - 40)
	mancha(c, Vector2(size.x * 0.46, 220), Color(BRASA, 0.07))
	icone("calcada", c - Vector2(0, tam + 44), 38, Color(BRASA, 0.9))
	escreve(TITULO, "A Calçada dos Afogados", c, tam, OSSO, 1)
	filete(c + Vector2(0, 30), 190, Color(OSSO, 0.6))
	var r := Rect2(c + Vector2(-190, 62), Vector2(380, 12))
	barra(r, _carga[1], BRASA)
	escreve(TEXTO, _carga[0], c + Vector2(0, 106), 22, Color(OSSO, 0.72), 1)
	escreve(TEXTO, DICAS[_dica], Vector2(c.x, margem.end.y - 22), cabe(TEXTO, DICAS[_dica], 22, margem.size.x - 20), Color(OSSO, 0.56), 1)


## Uma linha que se escolhe. `sobre_cena` põe tinta por trás, para se ler por cima do mundo.
func _linha(r: Rect2, i: int, q: Dictionary, sobre_cena := false) -> void:
	var a: float = 0.60 if q.apagado else 1.0
	var premida: bool = i == _premido and not q.apagado
	var escolhida: bool = i == _escolha and InputRouter.fisico
	var pincel := r.grow_individual(8, -1, 14, -1)
	if premida:
		faixa(pincel, Color(BRASA, 0.86))
	elif escolhida:
		faixa(pincel, Color(BRASA, 0.40))
	elif q.marca:
		faixa(pincel, Color(BRASA, 0.22))
	elif sobre_cena:
		faixa(pincel, Color(TINTA, 0.62))
	if not premida:
		fio(Vector2(r.get_center().x, r.end.y - 1), r.size.x * 0.5, Color(BRASA if q.marca or escolhida else OSSO, 0.60 if q.marca or escolhida else 0.20), 6.0)
	var cor: Color = TINTA if premida else q.get("cor", OSSO)
	var meio := r.get_center().y
	var x := r.position.x + 42
	if q.icone != "":
		icone(q.icone, Vector2(r.position.x + 24, meio), 15, Color(TINTA if premida else BRASA if q.marca or escolhida else OSSO, 0.95 * a))
		x += 6
	else:
		losango(Vector2(r.position.x + 20, meio), 5.0, Color(TINTA if premida else BRASA if q.marca else OSSO, 0.8 * a), q.marca or premida)
	var largo := r.end.x - x - 8
	if q.valor != "":
		var w := FORTE.get_string_size(q.valor, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		escreve(FORTE, q.valor, Vector2(r.end.x - 8, meio + 7), 22, Color(TINTA if premida else BRASA, a), 2, false)
		largo -= w + 14
	elif q.barra >= 0.0:
		var w := minf(96.0, largo * 0.34)
		barra(Rect2(r.end.x - w - 8, meio - 4, w, 8), q.barra, Color(TINTA if premida else BRASA, a))
		largo -= w + 18
	var duas: bool = q.frase != ""
	escreve(FORTE, q.nome, Vector2(x, meio + (-3 if duas else 8)), cabe(FORTE, q.nome, 24, largo), Color(cor, a), 0, sobre_cena and not premida)
	if duas:
		escreve(TEXTO, q.frase, Vector2(x, meio + 19), cabe(TEXTO, q.frase, 19, largo), Color(cor, 0.72 * a), 0, sobre_cena and not premida)
	_alvos.append([r, i])


## Um botão solto. `forte` é o que se espera que se carregue.
func _tecla(r: Rect2, t: String, faz: Callable, forte: bool, acao := "") -> void:
	var vivo := _dedo != Vector2.INF and _arrasto < 14.0 and r.has_point(_dedo)
	faixa(r.grow_individual(8, 0, 16, 0), Color(BRASA, 0.92 if vivo else 0.72) if forte or vivo else Color(TINTA, 0.72))
	if not forte and not vivo:
		fio(Vector2(r.get_center().x, r.end.y - 2), r.size.x * 0.5, Color(OSSO, 0.55), 7.0)
	var x := 0.0
	if acao != "" and InputRouter.fisico:
		x = glifo(acao, Vector2(r.position.x + 28, r.get_center().y), 14)
	escreve(FORTE, t, r.get_center() + Vector2(x, 8), cabe(FORTE, t, 23, r.size.x - 30), Color(0.09, 0.05, 0.03) if forte or vivo else OSSO, 1, false)
	_alvos.append([r, faz])


## Véu de tinta que entra pelo lado esquerdo (ou por baixo, em pé), a escorrer para a cena.
func _lavagem(de: float, forca := 0.94) -> void:
	var cor := Color(0.022, 0.020, 0.024, forca)
	if de_pe():
		tinta(LAVAGEM, Rect2(0, de, size.x, size.y - de), cor)
		return
	draw_set_transform(Vector2(de, 0), PI * 0.5)
	tinta(LAVAGEM, Rect2(0, 0, size.y, de), cor)
	draw_set_transform(Vector2.ZERO)


func _desenha_lado() -> void:
	var pe := de_pe()
	var w := margem.size.x if pe else minf(500.0, margem.size.x * 0.42)
	var l: Array = _pag.itens
	var alto := 60.0
	var x := margem.position.x + (4 if pe else 14)
	var texto: String = _pag.get("texto", "")
	var alto_texto := altura_capitular(texto, w - 20, 22) + 16 if texto != "" else 0.0
	var cartas: bool = _pag.has("heroi")
	var nomes := (_pag.titulo as String).split("\n")
	var tam := 0
	for n in nomes:
		var t := cabe(TITULO, n, 92 if _pag.has("grande") else 66, w if pe or not _pag.has("grande") else w * 1.15)
		tam = t if tam == 0 else mini(tam, t)
	var cabeca := nomes.size() * tam * 0.92 + 62.0
	var alto_ficha := altura_ficha(_pag.classe, w - 20) + 10.0 if cartas and pe else 0.0
	var corpo := cabeca + alto_texto + alto_ficha + (l.size() * (alto + 6) if not cartas else 3 * (alto + 6) + 12.0)
	var y := margem.end.y - corpo if pe else margem.position.y + maxf(6.0, (margem.size.y - corpo) * 0.5)
	_lavagem(y - (260.0 if cartas else 150.0) if pe else w * 1.5 + margem.position.x)
	for n in nomes:
		y += tam * 0.92
		escreve(TITULO, n, Vector2(x, y), tam, OSSO)
	fio(Vector2(x + w * 0.34, y + 21), w * 0.36, Color(BRASA, 0.9), 11.0)
	escreve(TEXTO, _pag.get("sub", ""), Vector2(x, y + 50), cabe(TEXTO, _pag.get("sub", ""), 23, w - 10), Color(OSSO, 0.86))
	y += 62
	if texto != "":
		y += capitular(texto, Vector2(x, y), w - 20, 22, Color(OSSO, 0.94)) + 16
	if cartas:
		var fw := 330.0
		var fh := altura_ficha(_pag.classe, fw)
		_desenha_ficha(_pag.classe, Rect2(x, y, w - 20, alto_ficha) if pe else Rect2(margem.end.x - fw - 6, maxf(margem.end.y - fh - 10.0, margem.position.y + 62.0), fw, fh))
		y += alto_ficha
	for i in l.size():
		var r := Rect2(x, y, w - 14, alto)
		if cartas and i < 4: # duas a duas
			r = Rect2(x + (i % 2) * (w - 14) * 0.5, y + (i / 2) * (alto + 6), (w - 14) * 0.5 - 8, alto)
			if i == 3:
				y += 2 * (alto + 6) + 12
		elif cartas:
			_tecla(r.grow_individual(0, -2, 0, -2), l[i].nome, _faz.bind(i), true, "aceita")
			y += alto + 6
			continue
		else:
			y += alto + 6
		_linha(r, i, l[i], true)
	if _pag.get("volta", Callable()).is_valid():
		_tecla(Rect2(margem.end.x - 150, margem.position.y + 4, 142, 48), "Voltar", _pag.volta, false, "volta")


## A conversa: a tinta sobe do fundo do ecrã, o nome à cabeça, a fala com capitular e as respostas ao lado
## (por baixo, em pé). A cena fica inteira na metade de cima.
func _desenha_fala() -> void:
	var l: Array = _pag.itens
	var pe := de_pe()
	var alto := 58.0
	var w := margem.size.x - 24.0 if pe else minf(margem.size.x * 0.54, 780.0)
	var x := margem.position.x + 12.0
	var tam := 26
	var alto_fala := altura_capitular(_pag.texto, w, tam)
	var alto_itens := l.size() * (alto + 5)
	var corpo := 74.0 + (alto_fala + 22.0 + alto_itens if pe else maxf(alto_fala, alto_itens - 46.0))
	var y := margem.end.y - corpo
	var sobe := 26.0 * (1.0 - smoothstep(0.0, 0.28, _idade))
	var topo := y - (190.0 if pe else 150.0) + sobe
	tinta(LAVAGEM, Rect2(0, topo, size.x, size.y - topo), Color(0.022, 0.020, 0.024, 0.97))
	var nome: String = _pag.titulo
	var cargo: String = _pag.get("sub", "")
	var tn := cabe(TITULO, nome, 56, w - (0.0 if cargo == "" else 150.0))
	escreve(TITULO, nome, Vector2(x, y + 34), tn, OSSO)
	if cargo != "":
		var xn := x + TITULO.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tn).x + 20
		losango(Vector2(xn, y + 24), 4.5, BRASA)
		escreve(FORTE, _espacado(cargo), Vector2(xn + 14, y + 31), 18, Color(BRASA, 0.95))
	fio(Vector2(x + w * 0.5, y + 52), w * 0.52, Color(OSSO, 0.42), 8.0)
	y += 64
	capitular(_pag.texto, Vector2(x, y), w, tam, OSSO, int(_letras))
	if _letras < String(_pag.texto).length():
		return
	var k := smoothstep(0.0, 0.2, _idade - String(_pag.texto).length() / 55.0) if _letras < 9000.0 else 1.0
	var xi := x if pe else x + w + 56.0
	var wi := w if pe else margem.end.x - xi - 12.0
	var yi := y + alto_fala + 22.0 if pe else margem.end.y - alto_itens
	for i in l.size():
		_linha(Rect2(xi + 18.0 * (1.0 - k), yi + i * (alto + 5), wi, alto), i, l[i])


static func _espacado(t: String) -> String:
	return " ".join(t.to_upper().split("")).replace("   ", "   ")


func _desenha_folha() -> void:
	var pe := de_pe()
	var l: Array = _pag.itens
	var abas: bool = _pag.get("abas", false)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.012, 0.74 if not abas else 0.16))
	var w := minf(1040.0 if l.size() > 4 else 760.0, margem.size.x)
	if abas and not pe: # ao lado fica o herói, visto de frente
		w = margem.size.x * 0.655
	var borda := 40.0 if not pe else 34.0
	var texto: String = _pag.get("texto", "")
	var historia: bool = not abas and _pag.get("capitular", texto.length() > 90)
	var largo := w - borda * 2.0
	var alto_so_texto := altura_capitular(texto, largo, 23) if historia else parte(texto, largo, 23).size() * 23 * 1.32 if texto != "" else 0.0
	var cab := 74.0 if abas else 92.0
	var sub: String = _pag.get("sub", "")
	var alto_texto := alto_so_texto + (16 if texto != "" else 0) + (36 if sub != "" else 0)
	var col := 2 if l.size() > 4 and not pe and not _pag.get("uma_coluna", false) else 1
	var alto := 60.0
	var alto_itens := ceilf(float(l.size()) / col) * (alto + 6)
	var h := minf(cab + alto_texto + alto_itens + 36, margem.size.y)
	var r := Rect2(Vector2((size.x - w) * 0.5, margem.position.y + (margem.size.y - h) * 0.5), Vector2(w, h))
	if abas:
		h = margem.size.y if not pe else margem.size.y * 0.70
		r = Rect2(margem.position.x, margem.end.y - h, w, h)
	quadro(r, 1.0, not abas)
	_rola_max = maxf(cab + alto_texto + alto_itens + 34 - h, 0.0)
	_rola = clampf(_rola, 0.0, _rola_max)
	var linha := r.position.y + cab
	var y := linha + 8 - _rola
	if sub != "":
		if y + 6 > linha - 4 and y < r.end.y - 30:
			escreve(TEXTO, sub, Vector2(r.position.x + borda, y + 21), cabe(TEXTO, sub, 22, largo), Color(BRASA, 0.98), 0, false)
		y += 36
	if texto != "":
		if historia and _rola_max <= 0.0:
			capitular(texto, Vector2(r.position.x + borda, y), largo, 23, Color(OSSO, 0.95))
		else: # comprido: linha a linha, só o que está à vista
			var yy := y
			for q in parte(texto, largo, 23):
				if yy > linha - 6 and yy < r.end.y - 34:
					draw_string(TEXTO, Vector2(r.position.x + borda, yy + 23), q, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color(OSSO, 0.95))
				yy += 23 * 1.32
		y += alto_so_texto + 16
	for i in l.size():
		var ww := (w - borda * 2.0 + 24) / col
		var a := Rect2(r.position.x + borda - 12 + (i % col) * ww, y + (i / col) * (alto + 6), ww - 18, alto)
		if InputRouter.fisico and i == _escolha and _dedo == Vector2.INF: # acompanha a escolha
			if a.end.y > r.end.y - 14:
				_rola += 9.0
			elif a.position.y < linha:
				_rola -= 9.0
		if a.position.y >= linha - 4 and a.end.y <= r.end.y - 6:
			_linha(a, i, l[i])
	if _rola_max > 0.0:
		var t := (h - cab - 40) * (h / (h + _rola_max))
		var o := linha + 14 + (h - cab - 40 - t) * (_rola / _rola_max)
		draw_line(Vector2(r.end.x - 13, linha + 14), Vector2(r.end.x - 13, r.end.y - 26), Color(OSSO, 0.12), 2.0)
		draw_line(Vector2(r.end.x - 13, o), Vector2(r.end.x - 13, o + t), Color(BRASA, 0.75), 4.0)
	if abas:
		_desenha_abas(r, w, cab)
		return
	escreve(TITULO, _pag.titulo, r.position + Vector2(borda, 58), cabe(TITULO, _pag.titulo, 50, largo), OSSO)
	fio(Vector2(r.position.x + borda + largo * 0.30, r.position.y + 78), largo * 0.32, Color(BRASA, 0.9), 11.0)


func _desenha_abas(r: Rect2, w: float, cab: float) -> void:
	var glifos := InputRouter.fisico and InputRouter.com_controle
	var folga := 54.0 if glifos else 16.0
	var aw := (w - folga * 2.0 - 50.0) / ABAS.size()
	for i in ABAS.size():
		var a := Rect2(r.position + Vector2(folga + aw * i, 6), Vector2(aw, cab - 12))
		if i == _aba:
			faixa(Rect2(a.position + Vector2(6, 12), Vector2(aw, cab - 34)), Color(BRASA, 0.42))
		escreve(TITULO, ABAS[i], a.get_center() + Vector2(0, 11), cabe(TITULO, ABAS[i], 33, aw - 14), OSSO if i == _aba else Color(OSSO, 0.56), 1, false)
		_alvos.append([a, _muda_aba.bind(i)])
	if glifos:
		glifo("aba_tras", r.position + Vector2(30, cab * 0.5), 15)
		glifo("aba_frente", Vector2(r.end.x - 78, r.position.y + cab * 0.5), 15)
	fio(Vector2(r.get_center().x, r.position.y + cab), w * 0.48, Color(OSSO, 0.40), 7.0)
	var x := Rect2(r.end.x - 60, r.position.y + 8, 54, 58)
	icone("fechar", x.get_center(), 13, OSSO)
	_alvos.append([x.grow(8), _pag.volta])
