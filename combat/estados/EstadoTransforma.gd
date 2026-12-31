class_name EstadoTransforma
extends EstadoHeroi
## Muda a forma da arma sem bater. A meio de uma série quem trata disso é o EstadoGolpe, com o golpe de troca.

const MUDA := 0.15
const DURA := 0.44

var _mudou := false


func comeca() -> void:
	h.fsm.gasta()
	h.estado = estado
	_mudou = false
	h.figura.faz("golpe_1", {"torso": h.mover.length() > 0.1, "ritmo": 0.8, "entra": 0.08, "sai": 0.2})
	acel = 14.0


func quadro(_delta: float, rumo: Vector3, _forca: float, _no_chao: bool) -> Vector3:
	if not _mudou and h.fsm.t > MUDA:
		_mudou = true
		h.transforma()
	if h.fsm.t > DURA or _mudou and h.fsm.corta():
		acaba()
	return rumo * h.ANDA


func sai() -> void:
	if not _mudou and not h.morto: # cortado antes do estalo: a forma muda na mesma
		_mudou = true
		h.transforma()
