class_name SonsJogo
extends Node3D
## Sons curtos em fila, com pequena variação de tom. Um nome sem ficheiro fica calado.

const PASTA := "res://mundo_vfx/sons/"
const NOMES: Array[String] = ["corta", "carne", "metal", "aparo", "pancada", "fogo", "estoura", "magia", "poder", "rola", "salto", "pousa", "ferido", "passo_terra", "passo_pedra", "passo_agua", "passo_pesado", "agua", "aviso", "sussurro", "rosna", "geme", "viagem", "morte"]
const OUTROS := {"rosna_carnical": ["rosna", 1.25], "rosna_bruto": ["rosna", 0.7], "rosna_espectro": ["geme", 1.0], "rosna_cavaleiro": ["rosna", 0.55], "morte_carnical": ["rosna", 0.9], "morte_bruto": ["rosna", 0.5], "morte_espectro": ["geme", 0.75], "morte_cavaleiro": ["morte", 0.8], "morte_heroi": ["morte", 1.0]}

var _livro := {}
var _vozes: Array[AudioStreamPlayer3D] = []
var _vez := 0


func prepara() -> void:
	for n in NOMES:
		if ResourceLoader.exists(PASTA + n + ".wav"):
			_livro[n] = load(PASTA + n + ".wav")
	for i in 14:
		var v := AudioStreamPlayer3D.new()
		v.unit_size = 7.0
		v.max_distance = 45.0
		v.attenuation_filter_cutoff_hz = 9000.0
		add_child(v)
		_vozes.append(v)
	if ResourceLoader.exists(PASTA + "vento.wav"):
		var a := AudioStreamPlayer.new()
		var w: AudioStreamWAV = load(PASTA + "vento.wav")
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(w.get_length() * w.mix_rate)
		a.stream = w
		a.volume_db = -18.0
		add_child(a)
		a.play()


func toca(nome: String, onde: Vector3, db := 0.0) -> void:
	var tom := 1.0
	if OUTROS.has(nome):
		tom = OUTROS[nome][1]
		nome = OUTROS[nome][0]
	if not _livro.has(nome):
		return
	_vez = (_vez + 1) % _vozes.size()
	var v := _vozes[_vez]
	v.stream = _livro[nome]
	v.global_position = onde + Vector3(0, 1, 0)
	v.volume_db = db - 4.0 # folga para vários sons juntos não estourarem
	v.pitch_scale = tom * randf_range(0.93, 1.07)
	v.play()
