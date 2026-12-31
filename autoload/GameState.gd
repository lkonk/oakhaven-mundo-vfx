extends Node
## Estado da campanha: a hora do mundo e o trinco da área de ensaio. Não conhece cenas nem ecrãs.
## Dia, tarde e noite são só ambiente: nada acaba quando mudam. O modo do jogo está em WorldModeConfig.
## Ordem dos singletons: GameState, SaveManager, InputRouter, AudioBusManager, PoolManager.

signal phase_changed(fase: String)
signal day_changed(dia: int)
signal training_changed(ligado: bool)

const DIA := "dia"
const TARDE := "tarde"
const NOITE := "noite"

var partida := Partida.new()
## Enquanto for verdade nada se escreve no disco: o SaveManager recusa.
## Só se muda por comeca_campanha, entra_no_ensaio, volta_a_campanha e larga: de fora é só de leitura.
var is_training_area: bool:
	get:
		return _treino
	set(_v):
		push_error("is_training_area só se muda por entra_no_ensaio() e volta_a_campanha()")
## Há uma campanha a decorrer (no título não há).
var em_campanha := false

var _treino := false
var _guardada := {} # a campanha, tal como estava ao entrar no ensaio


func comeca_campanha(p: Partida) -> void:
	_guardada = {}
	em_campanha = true
	partida = p
	_ensaio(false)
	day_changed.emit(p.dia)


## Volta ao título: larga a campanha, sem lhe tocar no disco.
func larga() -> void:
	_guardada = {}
	em_campanha = false
	partida = Partida.new()
	_ensaio(false)


## Entra no ensaio com uma partida de brincar. `sitio` leva o que não vai no ficheiro (lugar, vida, frascos).
func entra_no_ensaio(p: Partida, sitio := {}) -> void:
	if em_campanha and not is_training_area:
		_guardada = {"campanha": partida.para_dicionario(), "sitio": sitio}
	partida = p
	_ensaio(true)


## Pode sair-se do ensaio de volta à campanha?
func tem_volta() -> bool:
	return is_training_area and not _guardada.is_empty()


## Repõe a campanha exatamente como estava. Devolve o `sitio` que se entregou à entrada.
func volta_a_campanha() -> Dictionary:
	var g := _guardada
	_guardada = {}
	var p := Partida.de_dicionario(g.get("campanha", {}))
	partida = p if p else Partida.new()
	em_campanha = p != null
	_ensaio(false)
	return g.get("sitio", {})


func muda_fase(fase: String) -> void:
	partida.fase = fase
	partida.relogio = 0.0
	phase_changed.emit(fase)


## Nasce outro dia. Conta-se para a loja e para o tempo, nunca para um prazo.
func proximo_dia() -> void:
	partida.dia += 1
	day_changed.emit(partida.dia)
	muda_fase(DIA)


func _ensaio(sim: bool) -> void:
	if sim == _treino:
		return
	_treino = sim
	training_changed.emit(sim)
