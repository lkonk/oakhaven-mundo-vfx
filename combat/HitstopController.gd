class_name HitstopController
extends Node
## Peso das pancadas: a pausa do golpe e o tremor da câmera, contados no relógio de verdade.
## É o único que mexe em Engine.time_scale. A interface divide o seu delta pela escala, por isso nunca para.
##   para(0.085)         congela o mundo por 85 ms
##   abana(0.4)          junta trauma (0 a 1); o tremor é trauma² vezes um ruído macio
##   tremor()            Vector3(x, y, rotação) para a câmera ler em cada quadro

signal parou(segundos: float)

## O mundo não para de todo: a 5% ainda se vê o corpo a ceder.
const ESCALA := 0.05
const LONGA := 0.14 # nenhuma pausa passa disto
const CANSA := 0.16 # intervalo em que pausas seguidas encolhem, para os golpes em cadeia não engasgarem
const DECAI := 1.35 # trauma perdido por segundo

var ligado := true
## O tremor pode ser desligado nas Opções; a pausa não.
var com_tremor := true
var trauma := 0.0

var _falta := 0.0
var _escala := 1.0
var _desde := 9.0
var _antes := 0
var _t := 0.0
var _ruido := FastNoiseLite.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100 # antes de quem lê a escala neste quadro
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ruido.frequency = 1.0


func para(segundos: float, escala := ESCALA) -> void:
	if not ligado:
		return
	segundos = minf(segundos, LONGA)
	if _desde < CANSA:
		segundos *= 0.5
	if segundos <= _falta:
		return
	_falta = segundos
	_escala = escala
	Engine.time_scale = escala
	parou.emit(segundos)


func abana(q: float) -> void:
	if com_tremor:
		trauma = clampf(maxf(trauma, q) + 0.25 * minf(trauma, q), 0.0, 1.0)


func parado() -> bool:
	return _falta > 0.0


func solta() -> void:
	_falta = 0.0
	trauma = 0.0
	Engine.time_scale = 1.0


func tremor() -> Vector3:
	if trauma <= 0.001:
		return Vector3.ZERO
	var s := trauma * trauma
	return Vector3(_ruido.get_noise_2d(_t * 11.0, 0.0), _ruido.get_noise_2d(_t * 11.0, 40.0), _ruido.get_noise_2d(_t * 9.0, 80.0) * 0.12) * s * 0.55


func _process(_delta: float) -> void:
	var agora := Time.get_ticks_usec()
	var real := clampf((agora - _antes) / 1e6, 0.0, 0.1) if _antes else 0.0
	_antes = agora
	_t += real
	trauma = maxf(trauma - real * DECAI, 0.0)
	if _falta <= 0.0:
		_desde += real
		return
	_falta -= real
	if _falta <= 0.0:
		_desde = 0.0
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0
