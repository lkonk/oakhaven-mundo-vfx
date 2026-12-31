class_name VigiliaCalcada
extends Node
## O relógio do jogo: dia, tarde, noite e manhã. Regras da calçada, do portão e da gente.

signal amanheceu(livro: Array)

const PORTAO_Z := 0.4
const POSTOS: Array[Vector3] = [Vector3(-2.3, 0, 7.9), Vector3(2.3, 0, 7.9), Vector3(0.0, 0, 5.4)]

var jogo: JogoCalcada
## Segundos de noite já passados.
var noite_t := 0.0
var _fila: Array[Array] = [] # [quando, espécie]
var _soltos := 0
var _gente_antes := 0
var _livro: Array[String] = []
var _soldados: Array[SoldadoCalcada] = []
var _estacas: Array[Node3D] = []
var _balistas: Array[Node3D] = []
var _tiro := 0.0
var _picos := 0.0
var _tocha := 0.0
var _leonor := 0.0
var _gelo := 0.0


func prepara(j: JogoCalcada) -> void:
	jogo = j


func p() -> Partida:
	return jogo.partida


## Quanto falta, de 0 a 1, para a fase acabar.
func andamento() -> float:
	match p().fase:
		"dia":
			return p().relogio / DadosCalcada.DIA_SEG
		"tarde":
			return p().relogio / DadosCalcada.TARDE_SEG
	var fim: float = _fila[-1][0] if not _fila.is_empty() else noite_t
	return clampf(noite_t / maxf(fim + 40.0, 1.0), 0.0, 1.0)


## Põe o mundo de acordo com a partida, ao começar ou ao carregar. Uma noite a meio recomeça à tarde.
func retoma() -> void:
	if p().fase != "dia":
		GameState.muda_fase(GameState.TARDE)
	jogo.mundo.atmosfera.muda(1 if p().fase == "tarde" else 0, 0.0)
	jogo.mundo.grade(false, 0.0)
	for f in jogo.mundo.fogos:
		f.acende(false)
	_tempo_do_dia()
	arma_defesas()


func _tempo_do_dia() -> void:
	var chove := p().dia in [2, 4, 6]
	jogo.mundo.chove(0.55 if chove and p().fase == "dia" and p().relogio > DadosCalcada.DIA_SEG * 0.45 else 0.0)


func _process(delta: float) -> void:
	if jogo == null or not jogo.a_correr or p().acabou or GameState.is_training_area:
		return
	if jogo.fundos.ativo(): # lá em baixo o dia espera
		return
	match p().fase:
		"dia":
			var antes := p().relogio
			p().relogio += delta
			if antes < DadosCalcada.DIA_SEG * 0.45 and p().relogio >= DadosCalcada.DIA_SEG * 0.45:
				_tempo_do_dia()
			if p().relogio > DadosCalcada.DIA_SEG:
				entardece()
		"tarde":
			p().relogio += delta
			if p().relogio > DadosCalcada.TARDE_SEG:
				anoitece()
		"noite":
			_quadro_noite(delta)


func entardece() -> void:
	GameState.muda_fase(GameState.TARDE)
	jogo.mundo.atmosfera.muda(1, 14.0)
	AudioBusManager.diz("sino")
	AudioBusManager.musica("tarde")
	jogo.hud.titulo("Entardecer", "Acende os cinco fogos da calçada.")
	SaveManager.grava()


func fogos_acesos() -> int:
	return jogo.mundo.fogos.reduce(func(n: int, f: FogoCalcada) -> int: return n + int(f.aceso), 0)


func anoitece() -> void:
	var n: Dictionary = DadosCalcada.NOITES[mini(p().dia, 7) - 1]
	GameState.muda_fase(GameState.NOITE)
	noite_t = 0.0
	_gente_antes = p().gente
	jogo.hud.esquece()
	_livro.clear()
	_fila.clear()
	AudioBusManager.diz("trompa")
	AudioBusManager.musica("noite")
	var longe := Vector2(jogo.heroi.global_position.x, jogo.heroi.global_position.z - 40.0).length() > 95.0
	if longe:
		await jogo.muda_para(Vector3(0, 0, 11.4), PI, func() -> void: _cai_noite(n, 0.0))
	else:
		_cai_noite(n, 8.0)
	jogo.hud.titulo("Noite %d: %s" % [p().dia, n.nome], n.frase)
	var escuros := 5 - fogos_acesos()
	for v: Array in n.vagas:
		var quantos: int = v[2]
		if v[1] == "afogado":
			quantos += ceili(escuros * 0.5) + (1 if p().dificuldade == 2 else 0)
		if p().decidiu("fim") == "volta" and quantos > 1:
			quantos = ceili(quantos * 0.7)
		elif p().decidiu("fim") == "sino":
			quantos = ceili(quantos * 1.2)
		if p().dia > 7:
			quantos += (p().dia - 7) / 2
		for i in quantos:
			_fila.append([float(v[0]) + i * 2.6, v[1]])
	_fila.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_soltos = 0


func _cai_noite(n: Dictionary, seg: float) -> void:
	jogo.mundo.atmosfera.muda(3 if n.get("lua", false) else 2, seg)
	jogo.mundo.chove(n.chuva)
	jogo.mundo.grade(true)
	AudioBusManager.toca("portao", Vector3(0, 2, -0.5))
	jogo.mestre.recolhe_tudo()


func _quadro_noite(delta: float) -> void:
	noite_t += delta
	while _soltos < _fila.size() and noite_t >= float(_fila[_soltos][0]):
		if not _sobe(_fila[_soltos][1]):
			break # lotação cheia: espera que caia um
		_soltos += 1
	_quadro_defesas(delta)
	_quadro_aliados(delta)
	if _soltos >= _fila.size() and not _fila.is_empty():
		var restam := jogo.mestre.marcham()
		if restam == 0 or (noite_t > float(_fila[-1][0]) + 200.0 and not jogo.mestre.vivos().any(func(i: InimigoCalcada) -> bool: return i.ficha.chefe)):
			_amanhece()


## Sobe da água ao lado da calçada. Quanto mais fogos seguidos acesos, mais longe.
func _sobe(quem: String) -> bool:
	var seguidos := 0
	while seguidos < 5 and jogo.mundo.fogos[seguidos].aceso:
		seguidos += 1
	var z := 36.0 + 6.0 * seguidos + randf() * 12.0
	var h := jogo.heroi.global_position.z
	if absf(z - h) < 13.0: # nunca em cima do herói
		z = h + 16.0
	var x := randf_range(-1.3, 1.3)
	var onde := Vector3(x, jogo.mundo.altura(x, z) + 0.05, z)
	var i := jogo.mestre.solta(quem, onde, 0.0)
	if i == null:
		return false
	i.marchar(x)
	if p().decidiu("sal") and quem in ["afogado", "rastejo", "lanceiro"]:
		i.vida *= 0.8
	if p().decidiu("fim") == "sino":
		i.vida *= 1.1
	jogo.efeitos.agua(onde)
	AudioBusManager.toca("agua", onde, -3.0)
	if i.ficha.chefe:
		AudioBusManager.diz("canto", 2.0)
		AudioBusManager.musica("chefe")
		jogo.hud.titulo(i.chama_se(), "Canta um nome, sempre o mesmo.")
	return true


## O próximo ponto de quem marcha: o portão e, se caiu, a praça.
func passo(i: InimigoCalcada) -> Vector3:
	var q := i.global_position
	if q.z > PORTAO_Z + 1.4:
		i.chegou_ao_portao(false)
		return Vector3(i.fila, 0, PORTAO_Z + 0.6)
	if p().portao > 0.0:
		i.chegou_ao_portao(true)
		return q
	i.chegou_ao_portao(false)
	if q.z > -8.0:
		return Vector3(clampf(i.fila, -0.8, 0.8), 0, -9.5)
	_leva_gente(i)
	return q


func _leva_gente(i: InimigoCalcada) -> void:
	jogo.efeitos.anel(i.global_position, Color(0.3, 0.8, 0.8), 3.0)
	AudioBusManager.toca("geme", i.global_position)
	if i.ficha.chefe:
		_perde(3, "")
		i.global_position = Vector3(0, jogo.mundo.altura(0, 6) + 0.1, 6)
		return
	i.recolhe()
	_perde(1, "Levaram alguém da praça")


func _perde(n: int, texto: String) -> void:
	p().ganha("gente", -n)
	if texto != "":
		jogo.hud.nota(texto, "gente")
	if p().gente <= 0:
		jogo.acaba("caiu")


func bate_portao(dano: float) -> void:
	if p().portao <= 0.0:
		return
	p().portao = maxf(p().portao - dano * float(DadosCalcada.DIFICULDADES[p().dificuldade].dano), 0.0)
	AudioBusManager.toca("portao", Vector3(0, 2, 0.2), -2.0)
	jogo.efeitos.poeira(Vector3(randf_range(-2, 2), 0.6, 0.3), 1.0)
	if p().portao <= 0.0:
		jogo.mundo.grade(false, 0.35)
		jogo.camara.treme(0.8)
		jogo.efeitos.pancada(Vector3(0, 0.1, 0.8), 2.2)
		jogo.hud.titulo("O portão cedeu", "Não os deixes chegar à praça.")


# ---------- Defesas ----------

func arma_defesas() -> void:
	for l: Array in [_soldados, _estacas, _balistas]:
		for n: Node in l:
			n.queue_free()
		l.clear()
	for i in mini(p().obra("soldado"), 3):
		var s := SoldadoCalcada.new()
		jogo.add_child(s)
		var o := POSTOS[i]
		s.prepara(jogo, Vector3(o.x, jogo.mundo.altura(o.x, o.z), o.z))
		_soldados.append(s)
	if p().decidiu("legiao"):
		for i in 3:
			var s := SoldadoCalcada.new()
			jogo.add_child(s)
			var o := Vector3([-1.6, 0.0, 1.6][i], 0, 22.0 + i * 1.4)
			s.prepara(jogo, Vector3(o.x, jogo.mundo.altura(o.x, o.z), o.z))
			s.figura.tinge(Color(0.45, 0.80, 1.0, 0.6))
			_soldados.append(s)
	for i in p().obra("estacas") * 2:
		var x := -2.5 if i % 2 == 0 else 2.5
		var z := 17.4 + (i / 2) * 9.0
		_estacas.append(_peca("estacas", Vector3(x, jogo.mundo.altura(x, z), z), 0.55))
		_estacas[-1].rotation.y = PI
	for i in p().obra("balista"):
		_balistas.append(_peca("balista", Vector3(-18.4 if i == 0 else 18.4, 8.4, -1.3), 1.0))
		_balistas[-1].rotation.y = PI


func _peca(nome: String, onde: Vector3, tam: float) -> Node3D:
	var m := MeshInstance3D.new()
	m.mesh = PecasCalcada.da(nome)
	jogo.add_child(m)
	m.global_position = onde
	m.scale = Vector3.ONE * tam
	return m


func _quadro_defesas(delta: float) -> void:
	_tiro += delta
	_picos += delta
	if not _balistas.is_empty() and _tiro > 4.2 / _balistas.size():
		var b: Node3D = _balistas.pick_random()
		var alvo: InimigoCalcada = null
		for i in jogo.mestre.vivos():
			if i.marcha and i.sobe <= 0.0 and i.global_position.z < 85.0 and (alvo == null or i.vida > alvo.vida):
				alvo = i
		if alvo:
			_tiro = 0.0
			b.look_at(alvo.global_position)
			jogo.atira(b.global_position + Vector3(0, 1.4, 0), alvo, 42.0, "virote", Vector3.BACK)
			AudioBusManager.toca("balista", b.global_position, 2.0)
	if not _estacas.is_empty() and _picos > 0.9:
		_picos = 0.0
		for e in _estacas:
			for i in jogo.mestre.vivos():
				if i.marcha and absf(i.global_position.z - e.global_position.z) < 2.0:
					i.leva(6.0, e.global_position + Vector3(0, 0, -2), 1.0)


## Quem as histórias trouxeram para a muralha.
func _quadro_aliados(delta: float) -> void:
	_leonor += delta
	_gelo += delta
	if p().decidiu("carvalho") and jogo.heroi.vida > 0.0:
		jogo.heroi.vida = minf(jogo.heroi.vida + delta * 1.4, jogo.heroi.vida_max)
	if p().decidiu("princesa") == "viva" and _leonor > 3.2:
		var a := _mais_perto_da_porta()
		if a:
			_leonor = 0.0
			jogo.atira(Vector3(-4.6, 9.2, -0.6), a, 24.0, "seta", Vector3.BACK)
	if (p().decidiu("mago") == "livre" or p().decidiu("lente")) and _gelo > 9.0:
		var a := _mais_perto_da_porta()
		if a:
			_gelo = 0.0
			a.sofre("gela", 3.0, 1.0)
			a.leva(18.0, a.global_position + Vector3.BACK, 0.5, "poder")
			jogo.efeitos.brilho(a.global_position + Vector3(0, 1.0, 0), 2.6, Color(0.6, 0.85, 1.0))


func _mais_perto_da_porta() -> InimigoCalcada:
	var m: InimigoCalcada = null
	for i in jogo.mestre.vivos():
		if i.marcha and i.sobe <= 0.0 and i.global_position.z < 70.0 and (m == null or i.global_position.z < m.global_position.z):
			m = i
	return m


# ---------- Manhã ----------

func _amanhece() -> void:
	GameState.muda_fase(GameState.MANHA)
	jogo.mundo.atmosfera.muda(0, 9.0)
	jogo.mundo.chove(0.0)
	jogo.mundo.grade(false, 2.4)
	AudioBusManager.diz("sino")
	AudioBusManager.musica("dia")
	jogo.mestre.recolhe_tudo()
	for f in jogo.mundo.fogos:
		f.acende(false)
	var c := p().caravana
	if not c.is_empty() and c.get("dentro", false):
		var d := DadosCalcada.CARAVANAS[int(c.i)]
		if d.falso:
			p().ganha("gente", -int(d.perde))
			_livro.append("%s não eram gente. De madrugada havia água nas camas: %d a menos." % [d.nome, int(d.perde)])
		else:
			_livro.append("%s dormiram pela primeira vez em dias. Já perguntam em que podem ajudar." % d.nome)
	elif not c.is_empty() and c.get("feita", false):
		var d := DadosCalcada.CARAVANAS[int(c.i)]
		_livro.append("Quem recusaste ontem desceu à água sem molhar a roupa." if d.falso else "Ao nascer do sol achámos um lenço preso na grade. Não voltaram.")
	var perdidos := _gente_antes - p().gente
	_livro.push_front("Ninguém se perdeu esta noite." if perdidos <= 0 else "Esta noite levou %d pessoa%s." % [perdidos, "" if perdidos == 1 else "s"])
	if p().portao < p().portao_max():
		p().portao = minf(maxf(p().portao, 0.0) + p().portao_max() * 0.35, p().portao_max())
		_livro.append("O Bento remendou a grade: aguenta %d de %d." % [int(p().portao), int(p().portao_max())])
	if p().obra("turfeira") > 0:
		p().ganha("turfa", 3 * p().obra("turfeira"))
		_livro.append("Da turfeira vieram %d turfas." % (3 * p().obra("turfeira")))
	p().ganha("xp", 40 + 15 * p().dia)
	if p().gente <= 0:
		jogo.acaba("caiu")
		return
	if p().dia >= DadosCalcada.DIAS and not p().livre:
		jogo.acaba("triste" if p().gente < DadosCalcada.GENTE_VITORIA else "verdadeiro" if p().badalos.size() >= 3 else "bom")
		return
	var faltam := DadosCalcada.GENTE_VITORIA - p().gente
	if p().livre:
		_livro.append("Somos %d, e já ninguém conta os dias." % p().gente)
		amanheceu.emit(_livro.duplicate())
		return
	_livro.append("Somos %d. Para passar o inverno %s." % [p().gente, "faltam %d" % faltam if faltam > 1 else "falta uma pessoa" if faltam == 1 else "já chega"])
	amanheceu.emit(_livro.duplicate())


## Três obras à escolha, das que ainda não chegaram ao fim.
func obras_a_escolher() -> Array:
	var l := DadosCalcada.OBRAS.filter(func(o: Dictionary) -> bool: return p().obra(o.id) < int(o.max))
	l.shuffle()
	return l.slice(0, 3)


func novo_dia(obra: String) -> void:
	if obra != "":
		p().obras[obra] = p().obra(obra) + 1
		if obra == "grade":
			p().portao += 120.0
	GameState.proximo_dia()
	p().caravana = {}
	p().colhidos.clear()
	if p().recado.get("pago", false):
		p().recado = {}
	arma_defesas()
	jogo.dia_novo()
	jogo.heroi.cura_tudo()
	SaveManager.grava()
	jogo.hud.titulo("Dia %d" % p().dia, "%d pessoas na Portagem." % p().gente)


func heroi_caiu() -> void:
	_perde(2, "Tiveram de te ir buscar: dois não voltaram")
