class_name ComandosCalcada
extends Node
## Teclado e controle, num só sítio. O toque está no HUD e chama `manda`.
## O controle lê-se pela posição do botão; a marca escolhida só muda os letreiros
## e, nos da família Switch, qual dos dois confirma nos menus.

signal acao(nome: String, desce: bool)

const TECLAS := {KEY_J: "golpe", KEY_K: "pesado", KEY_SHIFT: "esquiva", KEY_SPACE: "salto", KEY_L: "defesa", KEY_F: "poder", KEY_E: "troca", KEY_Q: "troca_tras", KEY_H: "frasco", KEY_R: "usar", KEY_TAB: "mira", KEY_ESCAPE: "menu", KEY_M: "mapa", KEY_CTRL: "correr"}
const BOTOES := {JOY_BUTTON_X: "golpe", JOY_BUTTON_Y: "pesado", JOY_BUTTON_B: "esquiva", JOY_BUTTON_A: "salto", JOY_BUTTON_LEFT_SHOULDER: "defesa", JOY_BUTTON_RIGHT_SHOULDER: "poder", JOY_BUTTON_DPAD_RIGHT: "troca", JOY_BUTTON_DPAD_LEFT: "troca_tras", JOY_BUTTON_DPAD_DOWN: "frasco", JOY_BUTTON_DPAD_UP: "usar", JOY_BUTTON_RIGHT_STICK: "mira", JOY_BUTTON_LEFT_STICK: "correr", JOY_BUTTON_START: "menu", JOY_BUTTON_BACK: "mapa"}
const LETRAS := {
	"golpe": ["J", "Y", "X", "□"], "pesado": ["K", "X", "Y", "△"], "esquiva": ["Shift", "A", "B", "○"], "salto": ["Espaço", "B", "A", "✕"],
	"defesa": ["L", "L", "LB", "L1"], "poder": ["F", "R", "RB", "R1"], "troca": ["E", "→", "→", "→"], "frasco": ["H", "↓", "↓", "↓"],
	"usar": ["R", "↑", "↑", "↑"], "mira": ["Tab", "R3", "RS", "R3"], "menu": ["Esc", "+", "☰", "☰"]}

## Vara do teclado ou do controle; o HUD junta a do toque.
var vara := Vector2.ZERO
var olhar := Vector2.ZERO
## A correr a sério. O HUD também escreve aqui.
var disparar := false
## Há um controle ou teclado em uso: mostra letreiros em vez de botões de toque.
var fisico := false
var com_controle := false

var _aparelho := -1
var _corre := false
var _gatilho := {}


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


## Lê uma tecla ou botão num menu: "sobe", "desce", "esq", "dir", "aceita", "volta", "aba-", "aba+" ou "".
func no_menu(e: InputEvent) -> String:
	if e is InputEventKey and e.pressed:
		return {KEY_UP: "sobe", KEY_W: "sobe", KEY_DOWN: "desce", KEY_S: "desce", KEY_LEFT: "esq", KEY_A: "esq", KEY_RIGHT: "dir", KEY_D: "dir", KEY_ENTER: "aceita", KEY_SPACE: "aceita", KEY_J: "aceita", KEY_R: "aceita", KEY_ESCAPE: "volta", KEY_BACKSPACE: "volta", KEY_Q: "aba-", KEY_E: "aba+"}.get((e as InputEventKey).keycode, "")
	if e is InputEventJoypadButton and e.pressed:
		var troca := marca() == 1
		return {JOY_BUTTON_DPAD_UP: "sobe", JOY_BUTTON_DPAD_DOWN: "desce", JOY_BUTTON_DPAD_LEFT: "esq", JOY_BUTTON_DPAD_RIGHT: "dir", JOY_BUTTON_A: "volta" if troca else "aceita", JOY_BUTTON_B: "aceita" if troca else "volta", JOY_BUTTON_START: "volta", JOY_BUTTON_LEFT_SHOULDER: "aba-", JOY_BUTTON_RIGHT_SHOULDER: "aba+"}.get((e as InputEventJoypadButton).button_index, "")
	return ""


## Nos menus só interessa saber de onde veio a mão.
func escuta_marca(e: InputEvent) -> void:
	if e is InputEventKey:
		fisico = true
		com_controle = false
	elif e is InputEventJoypadButton:
		fisico = true
		com_controle = true


func escuta(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		fisico = false
	elif e is InputEventKey and not e.echo:
		fisico = true
		com_controle = false
		_da(TECLAS.get((e as InputEventKey).keycode, ""), e.pressed)
	elif e is InputEventJoypadButton:
		fisico = true
		com_controle = true
		_da(BOTOES.get((e as InputEventJoypadButton).button_index, ""), e.pressed)
	elif e is InputEventJoypadMotion:
		_aparelho = e.device


func _da(nome: String, desce: bool) -> void:
	if nome == "correr":
		_corre = desce if not com_controle else (not _corre if desce else _corre)
	elif nome != "":
		acao.emit(nome, desce)


func limpa() -> void:
	_corre = false
	vara = Vector2.ZERO
	olhar = Vector2.ZERO


func _process(_delta: float) -> void:
	var d := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	olhar = Vector2.ZERO
	var l: Array = Input.get_connected_joypads()
	if l.is_empty() and _aparelho >= 0: # há celulares que mandam os eixos sem anunciar o controle
		l = [_aparelho]
	if not l.is_empty():
		var j := _eixo(l[0], JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
		if j != Vector2.ZERO:
			d = j
			fisico = true
			com_controle = true
		olhar = _eixo(l[0], JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
		for g: Array in [[JOY_AXIS_TRIGGER_RIGHT, "pesado"], [JOY_AXIS_TRIGGER_LEFT, "defesa"]]:
			var sim := Input.get_joy_axis(l[0], g[0]) > (0.35 if _gatilho.get(g[1], false) else 0.55)
			if sim != _gatilho.get(g[1], false):
				_gatilho[g[1]] = sim
				acao.emit(g[1], sim)
	vara = d.limit_length(1.0)
	if vara == Vector2.ZERO and com_controle:
		_corre = false


## Zona morta redonda, com o resto do curso a recomeçar do zero.
func _eixo(i: int, x: JoyAxis, y: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(i, x), Input.get_joy_axis(i, y))
	var z := OpcoesCalcada.zona_morta
	if v.length() < z:
		return Vector2.ZERO
	return v.normalized() * minf((v.length() - z) / (0.94 - z), 1.0)


func a_correr() -> bool:
	return _corre
