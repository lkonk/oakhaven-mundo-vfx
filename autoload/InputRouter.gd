extends Node
## Toque, teclado, rato e controle, num só sítio. Tudo passa pelo InputMap; o toque chama `manda`.
## O controle lê-se pela posição do botão. O desenho escolhido em Definições só muda os letreiros
## e, na família Switch, qual dos dois botões confirma nos menus.

signal acao(nome: String, desce: bool)
## Mudou o que se deve desenhar nos letreiros (0 teclado, 1 Switch, 2 Xbox, 3 PlayStation; -1 toque).
signal glyphs_changed(marca: int)

## Automático decide pelo nome do aparelho; os outros ficam guardados em Definições.
const LAYOUTS: Array[String] = ["Automático", "Switch / GameSir Nova Lite", "Xbox", "PlayStation"]
## ação: [teclas, botões do controle, eixos [eixo, sentido]]
const ACOES := {
	"golpe": [[KEY_J], [JOY_BUTTON_X], []],
	"pesado": [[KEY_K], [JOY_BUTTON_Y], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]]],
	"esquiva": [[KEY_SHIFT], [JOY_BUTTON_B], []],
	"salto": [[KEY_SPACE], [JOY_BUTTON_A], []],
	"defesa": [[KEY_L], [JOY_BUTTON_LEFT_SHOULDER], []],
	"forma": [[KEY_C], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]]],
	"poder": [[KEY_F], [JOY_BUTTON_RIGHT_SHOULDER], []],
	"casa1": [[KEY_1], [], []],
	"casa2": [[KEY_2], [], []],
	"casa3": [[KEY_3], [], []],
	"casa4": [[KEY_4], [], []],
	"troca": [[KEY_E], [JOY_BUTTON_DPAD_RIGHT], []],
	"troca_tras": [[KEY_Q], [], []],
	"arma": [[KEY_X], [JOY_BUTTON_DPAD_LEFT], []],
	"frasco": [[KEY_H], [JOY_BUTTON_DPAD_DOWN], []],
	"usar": [[KEY_R], [JOY_BUTTON_DPAD_UP], []],
	"mira": [[KEY_TAB], [JOY_BUTTON_RIGHT_STICK], []],
	"correr": [[KEY_CTRL], [JOY_BUTTON_LEFT_STICK], []],
	"cavalo": [[KEY_G], [], []],
	"menu": [[KEY_ESCAPE], [JOY_BUTTON_START], []],
	"mapa": [[KEY_M], [JOY_BUTTON_BACK], []],
}
const EIXOS := {
	"anda_esq": [[KEY_A], [], [[JOY_AXIS_LEFT_X, -1.0]]], "anda_dir": [[KEY_D], [], [[JOY_AXIS_LEFT_X, 1.0]]],
	"anda_cima": [[KEY_W], [], [[JOY_AXIS_LEFT_Y, -1.0]]], "anda_baixo": [[KEY_S], [], [[JOY_AXIS_LEFT_Y, 1.0]]],
	"olha_esq": [[KEY_LEFT], [], [[JOY_AXIS_RIGHT_X, -1.0]]], "olha_dir": [[KEY_RIGHT], [], [[JOY_AXIS_RIGHT_X, 1.0]]],
	"olha_cima": [[KEY_UP], [], [[JOY_AXIS_RIGHT_Y, -1.0]]], "olha_baixo": [[KEY_DOWN], [], [[JOY_AXIS_RIGHT_Y, 1.0]]],
}
const MENUS := {
	"menu_sobe": [[KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]]], "menu_desce": [[KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]]],
	"menu_esq": [[KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]]], "menu_dir": [[KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]]],
	"menu_baixo": [[KEY_ENTER, KEY_SPACE, KEY_J, KEY_R], [JOY_BUTTON_A], []], "menu_lado": [[KEY_ESCAPE, KEY_BACKSPACE], [JOY_BUTTON_B, JOY_BUTTON_START], []],
	"menu_aba_tras": [[KEY_Q], [JOY_BUTTON_LEFT_SHOULDER], []], "menu_aba_frente": [[KEY_E], [JOY_BUTTON_RIGHT_SHOULDER], []],
}
## teclado, Switch, Xbox, PlayStation. Os símbolos (seta, forma) desenham-se em TracoCalcada.glifo.
const LETRAS := {
	"golpe": ["J", "Y", "X", "quadrado"], "pesado": ["K", "X", "Y", "triangulo"], "esquiva": ["Shift", "A", "B", "bola"], "salto": ["Espaço", "B", "A", "cruz"],
	"defesa": ["L", "L", "LB", "L1"], "forma": ["C", "ZL", "LT", "L2"], "poder": ["F", "R", "RB", "R1"], "casa1": ["1", "Y", "X", "quadrado"], "casa2": ["2", "X", "Y", "triangulo"], "casa3": ["3", "A", "B", "bola"], "casa4": ["4", "B", "A", "cruz"], "troca": ["E", "seta_dir", "seta_dir", "seta_dir"], "troca_tras": ["Q", "", "", ""], "arma": ["X", "seta_esq", "seta_esq", "seta_esq"], "frasco": ["H", "seta_baixo", "seta_baixo", "seta_baixo"],
	"usar": ["R", "seta_cima", "seta_cima", "seta_cima"], "mira": ["Tab", "RS", "RS", "R3"], "correr": ["Ctrl", "LS", "LS", "L3"], "cavalo": ["G", "seta_cima", "seta_cima", "seta_cima"], "menu": ["Esc", "+", "menu", "menu"], "mapa": ["M", "-", "vista", "vista"],
	"aceita": ["Enter", "A", "A", "cruz"], "volta": ["Esc", "B", "B", "bola"], "aba_tras": ["Q", "L", "LB", "L1"], "aba_frente": ["E", "R", "RB", "R1"]}

## Vara do teclado ou do controle; o HUD junta a do toque.
var vara := Vector2.ZERO
var olhar := Vector2.ZERO
## A correr a sério. O HUD também escreve aqui.
var disparar := false
## Há um controle ou teclado em uso: mostra letreiros em vez de botões de toque.
var fisico := false
var com_controle := false

## No controle, com R / RB apertado os quatro botões da direita são as quatro casas.
const COM_R := {"golpe": "casa1", "pesado": "casa2", "esquiva": "casa3", "salto": "casa4"}
var casas_abertas := false

var _usou_casa := false
var _corre := false
var _premido := {}
var _marca := -2


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for l: Dictionary in [ACOES, EIXOS, MENUS]:
		for nome: String in l:
			_regista(nome, l[nome])
	Input.joy_connection_changed.connect(func(_i: int, _sim: bool) -> void: _ve_marca())


func _regista(nome: String, d: Array) -> void:
	if InputMap.has_action(nome):
		return
	InputMap.add_action(nome, 0.5)
	for t: Key in d[0]:
		var e := InputEventKey.new()
		e.physical_keycode = t
		InputMap.action_add_event(nome, e)
	for b: JoyButton in d[1]:
		var e := InputEventJoypadButton.new()
		e.device = -1
		e.button_index = b
		InputMap.action_add_event(nome, e)
	for x: Array in d[2]:
		var e := InputEventJoypadMotion.new()
		e.device = -1
		e.axis = x[0]
		e.axis_value = x[1]
		InputMap.action_add_event(nome, e)


func manda(nome: String, desce := true) -> void:
	acao.emit(nome, desce)


## 0 teclado, 1 Switch, 2 Xbox, 3 PlayStation
func marca() -> int:
	if not com_controle:
		return 0
	if OpcoesCalcada.controle > 0:
		return OpcoesCalcada.controle
	var l := Input.get_connected_joypads()
	var n := Input.get_joy_name(l[0]).to_lower() if not l.is_empty() else ""
	for q: String in ["switch", "nintendo", "pro controller", "nova", "gamesir", "joy-con"]:
		if q in n:
			return 1
	for q: String in ["ps4", "ps5", "dualsense", "dualshock", "playstation", "sony"]:
		if q in n:
			return 3
	return 2


func letra(nome: String) -> String:
	return LETRAS[nome][marca()] if LETRAS.has(nome) else ""


## Chamar ao mudar o desenho em Definições: os letreiros trocam no mesmo instante.
func escolhe_layout(i: int) -> void:
	OpcoesCalcada.controle = posmod(i, LAYOUTS.size())
	OpcoesCalcada.grava()
	_ve_marca()


func _ve_marca() -> void:
	var m := marca() if fisico else -1
	if m != _marca:
		_marca = m
		glyphs_changed.emit(m)


## Lê uma tecla ou botão num menu: "sobe", "desce", "esq", "dir", "aceita", "volta", "aba-", "aba+" ou "".
func no_menu(e: InputEvent) -> String:
	for nome: String in MENUS:
		if not e.is_action(nome):
			continue
		var sim := e.is_action_pressed(nome)
		var antes: bool = _premido.get(nome, false)
		_premido[nome] = sim
		if not sim or antes and e is InputEventJoypadMotion or e is InputEventKey and e.echo and nome in ["menu_baixo", "menu_lado"]:
			continue
		var troca: bool = e is InputEventJoypadButton and marca() == 1 and e.button_index != JOY_BUTTON_START
		return {"menu_sobe": "sobe", "menu_desce": "desce", "menu_esq": "esq", "menu_dir": "dir", "menu_aba_tras": "aba-", "menu_aba_frente": "aba+",
			"menu_baixo": "volta" if troca else "aceita", "menu_lado": "aceita" if troca else "volta"}[nome]
	return ""


## Só interessa saber de onde veio a mão: toque, teclado ou controle.
func escuta_marca(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		fisico = false
	elif e is InputEventKey:
		fisico = true
		com_controle = false
	elif e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5:
		fisico = true
		com_controle = true
	_ve_marca()


func escuta(e: InputEvent) -> void:
	escuta_marca(e)
	if e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventKey and e.echo:
		return
	for nome: String in ACOES:
		if not e.is_action(nome):
			continue
		var sim := e.is_action_pressed(nome)
		if sim == _premido.get(nome, false):
			continue # um gatilho manda muitos eventos: só conta a passagem
		_premido[nome] = sim
		if nome == "correr":
			_corre = sim if not com_controle else (not _corre if sim else _corre)
		elif nome == "poder" and com_controle: # tocar e largar é o botão grande; segurar abre as casas
			casas_abertas = sim
			if sim:
				_usou_casa = false
			elif not _usou_casa:
				acao.emit(nome, true)
		elif casas_abertas and COM_R.has(nome) and e is InputEventJoypadButton:
			if sim:
				_usou_casa = true
				acao.emit(COM_R[nome], true)
		else:
			acao.emit(nome, sim)


func limpa() -> void:
	casas_abertas = false
	_corre = false
	vara = Vector2.ZERO
	olhar = Vector2.ZERO
	_premido.clear()


func _process(_delta: float) -> void:
	vara = _eixo("anda_")
	olhar = _eixo("olha_")
	if vara == Vector2.ZERO and com_controle:
		_corre = false


## Zona morta redonda, com o resto do curso a recomeçar do zero. Lê a força crua, sem a do InputMap.
func _eixo(q: String) -> Vector2:
	var v := Vector2(Input.get_action_raw_strength(q + "dir") - Input.get_action_raw_strength(q + "esq"), Input.get_action_raw_strength(q + "baixo") - Input.get_action_raw_strength(q + "cima"))
	var z := OpcoesCalcada.zona_morta
	if v.length() < z:
		return Vector2.ZERO
	return v.normalized() * minf((v.length() - z) / (0.94 - z), 1.0)


func a_correr() -> bool:
	return _corre
