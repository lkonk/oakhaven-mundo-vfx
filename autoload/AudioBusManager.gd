extends Node
## Som do jogo em barramentos separados, com três travões contra o barulho a mais:
## descanso por acontecimento (ms), vozes contadas por barramento (o perfil do celular manda)
## e um limitador no fim. Cada golpe sai com tom e volume um pouco diferentes.

const PASTAS: Array[String] = ["res://assets/sons/", "res://mundo_vfx/sons/"]
const COMBATE := &"combate"
const PASSOS := &"passos"
const AMBIENTE := &"ambiente"
const UI := &"ui"
const NARRATIVA := &"narrativa"
const MUSICA := &"musica"
const BARRAS: Array[StringName] = [COMBATE, PASSOS, AMBIENTE, UI, NARRATIVA, MUSICA]
## Os quatro volumes de Definições: qual manda em cada barramento, e a afinação de cada um (dB).
const VOLUMES := {COMBATE: ["efeitos", 0.0], PASSOS: ["efeitos", -4.0], UI: ["efeitos", -5.0], AMBIENTE: ["ambiente", -3.0], NARRATIVA: ["ambiente", 0.0], MUSICA: ["musica", 0.0]}
## acontecimento: [barramento, descanso (ms), iguais ao mesmo tempo, tom ±, volume ± (dB)]
const REGRAS := {
	"passo_terra": [PASSOS, 70, 3, 0.09, 1.5], "passo_erva": [PASSOS, 70, 3, 0.09, 1.5], "passo_pedra": [PASSOS, 70, 3, 0.07, 1.5], "passo_agua": [PASSOS, 70, 3, 0.08, 1.5], "passo_madeira": [PASSOS, 70, 3, 0.06, 1.5], "passo_lama": [PASSOS, 80, 3, 0.10, 1.5], "passo_cinza": [PASSOS, 80, 3, 0.10, 1.5], "passo_pesado": [PASSOS, 160, 2, 0.08, 1.5],
	"casco_terra": [PASSOS, 45, 5, 0.08, 1.5], "casco_pedra": [PASSOS, 45, 5, 0.06, 1.5], "casco_madeira": [PASSOS, 45, 5, 0.06, 1.5], "casco_agua": [PASSOS, 60, 4, 0.08, 1.5],
	"relincho": [COMBATE, 1200, 1, 0.07, 1.0], "assobio": [COMBATE, 600, 1, 0.02, 0.0], "derrapa": [PASSOS, 500, 1, 0.06, 1.0], "espora": [PASSOS, 400, 1, 0.05, 1.0],
	"carne": [COMBATE, 50, 3, 0.08, 1.5], "metal": [COMBATE, 50, 3, 0.08, 1.5], "alma": [COMBATE, 50, 3, 0.08, 1.5], "corta": [COMBATE, 60, 3, 0.09, 1.5], "aviso": [COMBATE, 150, 2, 0.04, 0.5], "sussurro": [COMBATE, 400, 2, 0.06, 1.0],
	"aparo": [COMBATE, 60, 2, 0.05, 1.0], "aparo_perfeito": [COMBATE, 120, 1, 0.02, 0.0], "transforma": [COMBATE, 150, 1, 0.03, 0.5], "transforma_fecha": [COMBATE, 150, 1, 0.03, 0.5], "executa": [COMBATE, 200, 1, 0.03, 0.5], "passo_seco": [COMBATE, 90, 2, 0.06, 1.0],
	"rosna": [COMBATE, 700, 2, 0.07, 1.0], "geme": [COMBATE, 900, 1, 0.06, 1.0], "morte": [COMBATE, 200, 2, 0.06, 1.0],
	"agua": [AMBIENTE, 200, 2, 0.08, 1.5], "badalada": [NARRATIVA, 800, 1, 0.0, 0.0], "sino": [NARRATIVA, 1500, 1, 0.0, 0.0], "canto": [NARRATIVA, 3000, 1, 0.0, 0.0], "trompa": [NARRATIVA, 3000, 1, 0.0, 0.0],
	"toque": [UI, 40, 1, 0.02, 0.0], "vira": [UI, 100, 1, 0.03, 0.0], "moeda": [UI, 100, 1, 0.03, 0.0], "nivel": [UI, 500, 1, 0.0, 0.0], "folha": [UI, 300, 1, 0.03, 0.0]}
const REGRA: Array = [COMBATE, 60, 3, 0.07, 1.2]
## Vozes que usam um som de outro, mais grave ou mais agudo.
const OUTROS := {"rosna_afogado": ["rosna", 1.25], "rosna_rastejo": ["rosna", 1.6], "rosna_lanceiro": ["rosna", 1.05], "rosna_casco": ["rosna", 0.7], "rosna_sineiro": ["rosna", 0.9], "rosna_vulto": ["geme", 1.0], "rosna_alcaide": ["rosna", 0.55], "rosna_mae": ["rosna", 0.45], "rosna_abade": ["geme", 0.7], "rosna_cantora": ["canto", 1.0],
	"morte_afogado": ["rosna", 0.9], "morte_rastejo": ["rosna", 1.3], "morte_lanceiro": ["morte", 1.1], "morte_casco": ["rosna", 0.5], "morte_sineiro": ["badalada", 0.8], "morte_vulto": ["geme", 0.75], "morte_alcaide": ["morte", 0.7], "morte_mae": ["rosna", 0.38], "morte_abade": ["geme", 0.55], "morte_cantora": ["canto", 0.8], "morte_heroi": ["morte", 1.0], "rosna_bruxa": ["geme", 1.3], "morte_bruxa": ["geme", 0.98], "rosna_vela": ["geme", 0.95], "morte_vela": ["geme", 0.71], "rosna_guizo": ["rosna", 1.2], "morte_guizo": ["rosna", 0.9], "rosna_palido": ["rosna", 0.8], "morte_palido": ["rosna", 0.6], "rosna_rimado": ["rosna", 1.0], "morte_rimado": ["rosna", 0.75], "rosna_glacia": ["canto", 1.2], "morte_glacia": ["canto", 0.9], "rosna_sentinela_gelo": ["rosna", 0.6], "morte_sentinela_gelo": ["rosna", 0.45], "rosna_senhor_geada": ["rosna", 0.5], "morte_senhor_geada": ["rosna", 0.38], "rosna_colosso_gelo": ["rosna", 0.4], "morte_colosso_gelo": ["rosna", 0.3], "rosna_cornuda": ["rosna", 1.4], "morte_cornuda": ["rosna", 1.05], "rosna_forjadeira": ["rosna", 1.1], "morte_forjadeira": ["rosna", 0.83], "rosna_farao_fogo": ["geme", 0.7], "morte_farao_fogo": ["geme", 0.52], "rosna_guarda_areia": ["rosna", 0.85], "morte_guarda_areia": ["rosna", 0.64], "rosna_muralha_areia": ["rosna", 0.45], "morte_muralha_areia": ["rosna", 0.34], "rosna_rainha_areia": ["canto", 0.9], "morte_rainha_areia": ["canto", 0.68], "rosna_dama_lago": ["canto", 1.1], "morte_dama_lago": ["canto", 0.83], "rosna_mare_viva": ["geme", 0.55], "morte_mare_viva": ["geme", 0.41], "rosna_aurea": ["canto", 1.3], "morte_aurea": ["canto", 0.98], "rosna_ceifador_alado": ["geme", 0.8], "morte_ceifador_alado": ["geme", 0.6], "rosna_vazio_roxo": ["geme", 1.15], "morte_vazio_roxo": ["geme", 0.86], "rosna_abissal": ["rosna", 0.42], "morte_abissal": ["rosna", 0.32]}

## Contas para os testes: quantos tocaram, quantos foram calados, e o pico de vozes por barramento.
var contas := {"tocou": 0, "descanso": 0, "cheio": 0, "pico": {}}

var _livro := {}
var _vozes := {} # barramento -> Array[AudioStreamPlayer3D]
var _planas: Array[AudioStreamPlayer] = []
var _nome := {} # voz -> acontecimento
var _ultimo := {}
var _faixas := {}
var _tocar := ""


func _ready() -> void:
	for b in BARRAS:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
		_vozes[b] = []
	if AudioServer.get_bus_effect_count(0) == 0:
		var c := AudioEffectCompressor.new()
		c.threshold = -12.0
		c.ratio = 3.0
		c.attack_us = 8000.0
		c.release_ms = 180.0
		AudioServer.add_bus_effect(0, c)
		var l := AudioEffectLimiter.new()
		l.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, l)
	for i in 4:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_planas.append(v)


## Carrega a música e os fundos. Chamar uma vez, com o jogo já aberto.
func prepara() -> void:
	ajusta()
	for f: String in ["dia", "tarde", "noite", "chefe", "vento", "mar", "chuva"]:
		if _faixas.has(f):
			continue
		var s := acha(f)
		if s == null:
			continue
		if s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
		elif s is AudioStreamOggVorbis:
			s.loop = true
		var v := AudioStreamPlayer.new()
		v.stream = s
		v.bus = MUSICA if f in ["dia", "tarde", "noite", "chefe"] else AMBIENTE
		v.volume_db = -60.0
		add_child(v)
		_faixas[f] = [v, 0.0]


## Volumes de Definições para dentro dos barramentos.
func ajusta() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(OpcoesCalcada.volumes.geral, 0.0001)))
	for b in BARRAS:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), linear_to_db(maxf(OpcoesCalcada.volumes[VOLUMES[b][0]], 0.0001)) + float(VOLUMES[b][1]))


func vozes_por_barra() -> int:
	return int(QualityProfiles.agora().vozes)


func acha(nome: String) -> AudioStream:
	if not _livro.has(nome):
		_livro[nome] = null
		for p in PASTAS:
			for e: String in [".ogg", ".wav"]:
				if _livro[nome] == null and ResourceLoader.exists(p + nome + e):
					_livro[nome] = load(p + nome + e)
	return _livro[nome]


## Som num ponto do mundo.
func toca(nome: String, onde: Vector3, db := 0.0, tom := 1.0) -> void:
	if OUTROS.has(nome):
		tom *= float(OUTROS[nome][1])
		nome = OUTROS[nome][0]
	var s := acha(nome)
	var regra: Array = REGRAS.get(nome, REGRA)
	if s == null or not _passou(nome, regra[1]):
		return
	var v := _voz(regra[0], nome, regra[2])
	if v == null:
		contas.cheio += 1
		return
	_ultimo[nome] = Time.get_ticks_msec()
	_nome[v] = nome
	v.stream = s
	v.global_position = onde + Vector3(0, 1, 0)
	v.volume_db = db - 4.0 + randf_range(-1.0, 1.0) * float(regra[4])
	v.pitch_scale = tom * (1.0 + randf_range(-1.0, 1.0) * float(regra[3]))
	v.play()
	contas.tocou += 1


## Som sem lugar: interface e acontecimentos.
func diz(nome: String, db := 0.0) -> void:
	var s := acha(nome)
	var regra: Array = REGRAS.get(nome, [UI, 40, 1, 0.0, 0.0])
	if s == null or not _passou(nome, regra[1]):
		return
	_ultimo[nome] = Time.get_ticks_msec()
	for v in _planas:
		if not v.playing or v == _planas[-1]:
			v.stream = s
			v.bus = regra[0]
			v.volume_db = db - 3.0
			v.pitch_scale = 1.0 + randf_range(-1.0, 1.0) * float(regra[3])
			v.play()
			return


## Escolhe a música; as outras saem devagar.
func musica(nome: String) -> void:
	_tocar = nome


func fundo(nome: String, quanto: float) -> void:
	if _faixas.has(nome):
		_faixas[nome][1] = quanto


func _passou(nome: String, ms: int) -> bool:
	if Time.get_ticks_msec() - int(_ultimo.get(nome, -99999)) >= ms:
		return true
	contas.descanso += 1
	return false


## Uma voz livre do barramento. Cheio, cede a que já vai mais adiantada; iguais a mais não entram.
func _voz(barra: StringName, nome: String, iguais: int) -> AudioStreamPlayer3D:
	var l: Array = _vozes[barra]
	var livre: AudioStreamPlayer3D = null
	var gasta: AudioStreamPlayer3D = null
	var ativas := 0
	var mesmas := 0
	for v: AudioStreamPlayer3D in l:
		if not v.playing:
			livre = v
			continue
		ativas += 1
		if _nome.get(v, "") == nome:
			mesmas += 1
		if gasta == null or v.get_playback_position() > gasta.get_playback_position():
			gasta = v
	if mesmas >= iguais:
		return null
	if ativas >= vozes_por_barra():
		return gasta
	contas.pico[barra] = maxi(contas.pico.get(barra, 0), ativas + 1)
	if livre:
		return livre
	livre = AudioStreamPlayer3D.new()
	livre.bus = barra
	livre.unit_size = 7.0
	livre.max_distance = 60.0
	livre.attenuation_filter_cutoff_hz = 9000.0
	add_child(livre)
	l.append(livre)
	return livre


func _process(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.05)
	for f: String in _faixas:
		var v: AudioStreamPlayer = _faixas[f][0]
		if v.bus == MUSICA:
			_faixas[f][1] = 0.5 if f == _tocar else 0.0
		var quer: float = _faixas[f][1]
		var q := move_toward(db_to_linear(v.volume_db), quer, delta * 0.28)
		v.volume_db = linear_to_db(maxf(q, 0.001))
		if q > 0.002 and not v.playing:
			v.play()
		elif q <= 0.0015 and quer == 0.0 and v.playing:
			v.stop()


# ---------- Poderes ----------

## Cada escola tem duas vozes: a que junta (p_) e a que bate (i_). Sem ficheiro próprio, usa-se a comum.
func poder(p: Dictionary, de: Vector3, ate: Vector3) -> void:
	toca("p_" + String(p.escola) if acha_calado("p_" + String(p.escola)) else "poder", de, -2.0)
	# o aviso ouve-se onde vai cair, a acabar no instante do golpe
	var fases: Array = p.fases
	if float(fases[1]) > 0.3 and p.mira in ["alvo", "frente"]:
		get_tree().create_timer(float(fases[0]), false, true).timeout.connect(func() -> void: toca("aviso", ate, -9.0, clampf(0.55 / float(fases[1]), 0.6, 1.2)))


func impacto_de(p: Dictionary, onde: Vector3, dano: float) -> void:
	var n := "i_" + String(p.escola)
	var db := clampf(-7.0 + dano * 0.07, -7.0, 3.0)
	toca(n if acha_calado(n) else "pancada" if dano > 50.0 else "estoura", onde, db, clampf(1.12 - dano * 0.0016, 0.78, 1.12))


func acha_calado(nome: String) -> bool:
	return ResourceLoader.exists("res://assets/sons/%s.ogg" % nome)
