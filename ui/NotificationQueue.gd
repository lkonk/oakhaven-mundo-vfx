class_name NotificationQueue
extends Node
## Fila única de textos no ecrã: um de cada vez, por ordem de chegada.
## Cada um fica o tempo que leva a ler. O que já não interessa quando chega a sua vez não aparece.

signal mostrou(item: Dictionary)

const TITULO := &"titulo" ## lugar, noite, descoberta: duas linhas
const AVISO := &"aviso" ## resposta a um botão: passa à frente e caduca depressa
const NOTA := &"nota" ## ganhos e perdas: uma linha com ícone

const ENTRA := 0.22
const SAI := 0.35
const CADUCA := {TITULO: 14.0, AVISO: 1.6, NOTA: 12.0}
const LOTACAO := 6

## O que está no ecrã: {tipo, texto, frase, icone, vezes, t, dura}. Vazio = nada.
var agora := {}
var _fila: Array[Dictionary] = []


## Segundos para ler: nunca menos de 1,8; um texto comprido fica mais.
static func leitura(texto: String) -> float:
	return maxf(1.8, 1.0 + 0.055 * texto.length())


func titulo(nome: String, frase := "", icone := "") -> void:
	_junta({"tipo": TITULO, "texto": nome, "frase": frase, "icone": icone, "dura": maxf(2.6, leitura(nome + frase))})


func aviso(texto: String) -> void:
	_junta({"tipo": AVISO, "texto": texto, "frase": "", "icone": "", "dura": leitura(texto)})


func nota(texto: String, icone: String) -> void:
	_junta({"tipo": NOTA, "texto": texto, "frase": "", "icone": icone, "dura": leitura(texto)})


## Quantos esperam vez.
func em_espera() -> int:
	return _fila.size()


## Deita fora o que ainda esperava e despede o que lá está.
func esquece() -> void:
	_fila.clear()
	if not agora.is_empty():
		agora.t = maxf(agora.t, agora.dura + ENTRA)


func limpa() -> void:
	_fila.clear()
	agora = {}


## 0 a 1: quanto se vê do texto atual.
func forca() -> float:
	if agora.is_empty():
		return 0.0
	return smoothstep(0.0, ENTRA, agora.t) * (1.0 - smoothstep(agora.dura + ENTRA, agora.dura + ENTRA + SAI, agora.t))


func _junta(n: Dictionary) -> void:
	n.merge({"t": 0.0, "vezes": 1, "espera": 0.0})
	for o: Dictionary in _fila + ([agora] if not agora.is_empty() else []):
		if o.tipo == n.tipo and o.texto == n.texto: # o mesmo não se repete: conta
			if o.tipo == NOTA:
				o.vezes += 1
			if o == agora:
				o.t = minf(o.t, ENTRA)
			return
	if n.tipo == AVISO:
		_fila = _fila.filter(func(o: Dictionary) -> bool: return o.tipo != AVISO)
		_fila.push_front(n)
	else:
		_fila.append(n)
	while _fila.size() > LOTACAO: # sai a nota mais antiga; um título só se não houver notas
		var i := _fila.find(_fila.filter(func(o: Dictionary) -> bool: return o.tipo == NOTA).front()) if _fila.any(func(o: Dictionary) -> bool: return o.tipo == NOTA) else 0
		_fila.remove_at(i)


## Avança com o relógio da interface, que não pára com a pausa do golpe.
func quadro(delta: float) -> void:
	for o in _fila:
		o.espera += delta
	_fila = _fila.filter(func(o: Dictionary) -> bool: return o.espera < float(CADUCA[o.tipo]))
	if not agora.is_empty():
		agora.t += delta
		# um aviso à espera despede uma nota já lida; nunca corta um título antes do tempo de leitura
		if not _fila.is_empty() and _fila[0].tipo == AVISO and agora.tipo != TITULO and agora.t < agora.dura:
			agora.t = agora.dura + ENTRA
		if agora.t >= agora.dura + ENTRA + SAI:
			agora = {}
	if agora.is_empty() and not _fila.is_empty():
		agora = _fila.pop_front()
		mostrou.emit(agora)
