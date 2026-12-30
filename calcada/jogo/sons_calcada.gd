class_name SonsCalcada
extends Node3D
## Sons em barramentos (combate, passos, ambiente, interface, narrativa, música), com descanso
## por som, tom variado e limite de vozes: o mais fraco cede o lugar.

const PASTAS: Array[String] = ["res://calcada/sons/", "res://mundo_vfx/sons/"]
const BARRAS: Array[String] = ["Combate", "Passos", "Ambiente", "Interface", "Narrativa", "Musica"]
## nome -> [barramento, descanso mínimo (s), vozes ao mesmo tempo]
const REGRAS := {
	"passo_terra": ["Passos", 0.07, 3], "passo_pedra": ["Passos", 0.07, 3], "passo_agua": ["Passos", 0.07, 3], "passo_madeira": ["Passos", 0.07, 3], "passo_pesado": ["Passos", 0.16, 2],
	"carne": ["Combate", 0.05, 3], "metal": ["Combate", 0.05, 3], "alma": ["Combate", 0.05, 3], "corta": ["Combate", 0.06, 3], "aviso": ["Combate", 0.15, 2], "sussurro": ["Combate", 0.4, 2],
	"rosna": ["Combate", 0.7, 2], "geme": ["Combate", 0.9, 1], "morte": ["Combate", 0.2, 2],
	"agua": ["Ambiente", 0.2, 2], "badalada": ["Narrativa", 0.8, 1], "sino": ["Narrativa", 1.5, 1], "canto": ["Narrativa", 3.0, 1], "trompa": ["Narrativa", 3.0, 1],
	"toque": ["Interface", 0.04, 1], "vira": ["Interface", 0.1, 1], "moeda": ["Interface", 0.1, 1], "nivel": ["Interface", 0.5, 1], "folha": ["Interface", 0.3, 1]}
const OUTROS := {"rosna_afogado": ["rosna", 1.25], "rosna_rastejo": ["rosna", 1.6], "rosna_lanceiro": ["rosna", 1.05], "rosna_casco": ["rosna", 0.7], "rosna_sineiro": ["rosna", 0.9], "rosna_vulto": ["geme", 1.0], "rosna_alcaide": ["rosna", 0.55], "rosna_mae": ["rosna", 0.45], "rosna_abade": ["geme", 0.7], "rosna_cantora": ["canto", 1.0],
	"morte_afogado": ["rosna", 0.9], "morte_rastejo": ["rosna", 1.3], "morte_lanceiro": ["morte", 1.1], "morte_casco": ["rosna", 0.5], "morte_sineiro": ["badalada", 0.8], "morte_vulto": ["geme", 0.75], "morte_alcaide": ["morte", 0.7], "morte_mae": ["rosna", 0.38], "morte_abade": ["geme", 0.55], "morte_cantora": ["canto", 0.8], "morte_heroi": ["morte", 1.0]}

var _livro := {}
var _vozes: Array[AudioStreamPlayer3D] = []
var _planas: Array[AudioStreamPlayer] = []
var _nome: Array[String] = []
var _ultimo := {}
var _faixas := {}
var _tocar := ""


func prepara() -> void:
	for b in BARRAS:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_effect_count(0) == 0:
		var l := AudioEffectLimiter.new()
		l.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, l)
	ajusta()
	for i in 16:
		var v := AudioStreamPlayer3D.new()
		v.unit_size = 7.0
		v.max_distance = 60.0
		v.attenuation_filter_cutoff_hz = 9000.0
		add_child(v)
		_vozes.append(v)
		_nome.append("")
	for i in 4:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_planas.append(v)
	for f: String in ["dia", "tarde", "noite", "chefe", "vento", "mar", "chuva"]:
		var s := _acha(f)
		if s == null:
			continue
		if s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
		elif s is AudioStreamOggVorbis:
			s.loop = true
		var v := AudioStreamPlayer.new()
		v.stream = s
		v.bus = "Musica" if f in ["dia", "tarde", "noite", "chefe"] else "Ambiente"
		v.volume_db = -60.0
		add_child(v)
		_faixas[f] = [v, 0.0]


func ajusta() -> void:
	for b in BARRAS:
		var q := OpcoesCalcada.musica if b == "Musica" else OpcoesCalcada.efeitos
		var i := AudioServer.get_bus_index(b)
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(q, 0.0001)) + {"Passos": -4.0, "Ambiente": -3.0, "Interface": -5.0}.get(b, 0.0))


func _acha(nome: String) -> AudioStream:
	if not _livro.has(nome):
		_livro[nome] = null
		for p in PASTAS:
			for e: String in [".ogg", ".wav"]:
				if _livro[nome] == null and ResourceLoader.exists(p + nome + e):
					_livro[nome] = load(p + nome + e)
	return _livro[nome]


func toca(nome: String, onde: Vector3, db := 0.0) -> void:
	var tom := 1.0
	if OUTROS.has(nome):
		tom = OUTROS[nome][1]
		nome = OUTROS[nome][0]
	var s := _acha(nome)
	var regra: Array = REGRAS.get(nome, ["Combate", 0.06, 3])
	var agora := Time.get_ticks_msec() * 0.001
	if s == null or agora - float(_ultimo.get(nome, -9.0)) < float(regra[1]):
		return
	var livre := -1
	var iguais := 0
	var gasto := -1
	for i in _vozes.size():
		if not _vozes[i].playing:
			livre = i
		else:
			if _nome[i] == nome:
				iguais += 1
			if gasto < 0 or _vozes[i].get_playback_position() > _vozes[gasto].get_playback_position():
				gasto = i
	if iguais >= int(regra[2]):
		return
	if livre < 0:
		livre = gasto
	_ultimo[nome] = agora
	_nome[livre] = nome
	var v := _vozes[livre]
	v.stream = s
	v.bus = regra[0]
	v.global_position = onde + Vector3(0, 1, 0)
	v.volume_db = db - 4.0
	v.pitch_scale = tom * randf_range(0.93, 1.07)
	v.play()


## Som sem lugar: interface e acontecimentos.
func diz(nome: String, db := 0.0) -> void:
	var s := _acha(nome)
	if s == null:
		return
	for v in _planas:
		if not v.playing or v == _planas[-1]:
			v.stream = s
			v.bus = REGRAS.get(nome, ["Interface"])[0]
			v.volume_db = db - 3.0
			v.play()
			return


## Escolhe a música; as outras saem devagar.
func musica(nome: String) -> void:
	_tocar = nome


func fundo(nome: String, quanto: float) -> void:
	if _faixas.has(nome):
		_faixas[nome][1] = quanto


func _process(delta: float) -> void:
	for f: String in _faixas:
		var v: AudioStreamPlayer = _faixas[f][0]
		if v.bus == &"Musica":
			_faixas[f][1] = 0.5 if f == _tocar else 0.0
		var quer: float = _faixas[f][1]
		var q := move_toward(db_to_linear(v.volume_db), quer, delta * 0.28)
		v.volume_db = linear_to_db(maxf(q, 0.001))
		if q > 0.002 and not v.playing:
			v.play()
		elif q <= 0.0015 and quer == 0.0 and v.playing:
			v.stop()
