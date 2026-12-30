class_name VigiliaCalcada
extends Node
## O relógio do jogo: dia, tarde, noite e manhã. Regras da calçada, do portão e da gente.

signal fase_mudou(fase: String)
signal amanheceu(livro: Array)

const PORTAO_Z := 124.6
const POSTOS: Array[Vector3] = [Vector3(-2.3, 0, 130.5), Vector3(2.3, 0, 130.5), Vector3(0.0, 0, 128.0)]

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
		p().fase = "tarde"
		p().relogio = 0.0
	jogo.mundo.atmosfera.muda(1 if p().fase == "tarde" else 0, 0.0)
	jogo.mundo.grade(false, 0.0)
	for f in jogo.mundo.fogos:
		f.acende(false)
	_tempo_do_dia()
	arma_defesas()
	fase_mudou.emit(p().fase)


func _tempo_do_dia() -> void:
	var chove := p().dia in [2, 4, 6]
	jogo.mundo.chove(0.55 if chove and p().fase == "dia" and p().relogio > DadosCalcada.DIA_SEG * 0.45 else 0.0)


func _process(delta: float) -> void:
	if jogo == null or not jogo.a_correr or p().acabou or p().treino:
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
	p().fase = "tarde"
	p().relogio = 0.0
	jogo.mundo.atmosfera.muda(1, 14.0)
	jogo.sons.diz("sino")
	jogo.sons.musica("tarde")
	jogo.hud.titulo("Entardecer", "Acende os cinco fogos da calçada.")
	p().grava()
	fase_mudou.emit("tarde")


func fogos_acesos() -> int:
	return jogo.mundo.fogos.reduce(func(n: int, f: FogoCalcada) -> int: return n + int(f.aceso), 0)


func anoitece() -> void:
	var n: Dictionary = DadosCalcada.NOITES[mini(p().dia, 7) - 1]
	p().fase = "noite"
	p().relogio = 0.0
	noite_t = 0.0
	_gente_antes = p().gente
	jogo.hud.esquece()
	_livro.clear()
	_fila.clear()
	jogo.sons.diz("trompa")
	jogo.sons.musica("noite")
	var longe := Vector2(jogo.heroi.global_position.x, jogo.heroi.global_position.z - 170.0).length() > 95.0
	if longe:
		await jogo.muda_para(Vector3(0, 0, 134), PI, func() -> void: _cai_noite(n, 0.0))
	else:
		_cai_noite(n, 8.0)
	jogo.hud.titulo("Noite %d: %s" % [p().dia, n.nome], n.frase)
	var escuros := 5 - fogos_acesos()
	for v: Array in n.vagas:
		var quantos: int = v[2]
		if v[1] == "afogado":
			quantos += ceili(escuros * 0.5) + (1 if p().dificuldade == 2 else 0)
		for i in quantos:
			_fila.append([float(v[0]) + i * 2.6, v[1]])
	_fila.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_soltos = 0
	fase_mudou.emit("noite")


func _cai_noite(n: Dictionary, seg: float) -> void:
	jogo.mundo.atmosfera.muda(3 if n.get("lua", false) else 2, seg)
	jogo.mundo.chove(n.chuva)
	jogo.mundo.grade(true)
	jogo.sons.toca("portao", Vector3(0, 6, 122))
	jogo.mestre.recolhe_tudo()


func _quadro_noite(delta: float) -> void:
	noite_t += delta
	while _soltos < _fila.size() and noite_t >= float(_fila[_soltos][0]):
		if not _sobe(_fila[_soltos][1]):
			break # lotação cheia: espera que caia um
		_soltos += 1
	_quadro_defesas(delta)
	if _soltos >= _fila.size() and not _fila.is_empty():
		var restam := jogo.mestre.marcham()
		if restam == 0 or (noite_t > float(_fila[-1][0]) + 200.0 and not jogo.mestre.vivos().any(func(i: InimigoCalcada) -> bool: return i.ficha.chefe)):
			_amanhece()


## Sobe da água ao lado da calçada. Quanto mais fogos seguidos acesos, mais longe.
func _sobe(quem: String) -> bool:
	var seguidos := 0
	while seguidos < 5 and jogo.mundo.fogos[seguidos].aceso:
		seguidos += 1
	var z := 184.0 + 15.0 * seguidos + randf() * 14.0
	var h := jogo.heroi.global_position.z
	if absf(z - h) < 13.0: # nunca em cima do herói
		z = h + 16.0
	var x := randf_range(-1.3, 1.3)
	var onde := Vector3(x, jogo.mundo.altura(x, z) + 0.05, z)
	var i := jogo.mestre.solta(quem, onde, 0.0)
	if i == null:
		return false
	i.marchar(x)
	jogo.efeitos.agua(onde)
	jogo.sons.toca("agua", onde, -3.0)
	if i.ficha.chefe:
		jogo.sons.diz("canto", 2.0)
		jogo.sons.musica("chefe")
		jogo.hud.titulo(i.ficha.nome, "Canta um nome, sempre o mesmo.")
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
	if q.z > 100.0:
		return Vector3(clampf(i.fila, -0.8, 0.8), 0, 98.0)
	_leva_gente(i)
	return q


func _leva_gente(i: InimigoCalcada) -> void:
	jogo.efeitos.anel(i.global_position, Color(0.3, 0.8, 0.8), 3.0)
	jogo.sons.toca("geme", i.global_position)
	if i.ficha.chefe:
		_perde(3, "")
		i.global_position = Vector3(0, jogo.mundo.altura(0, 128) + 0.1, 128)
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
	jogo.sons.toca("portao", Vector3(0, 6, 123), -2.0)
	jogo.efeitos.poeira(Vector3(randf_range(-2, 2), 6.5, 123.2), 1.0)
	if p().portao <= 0.0:
		jogo.mundo.grade(false, 0.35)
		jogo.camara.treme(0.8)
		jogo.efeitos.pancada(Vector3(0, 6.1, 123.5), 2.2)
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
	for i in p().obra("estacas") * 2:
		var x := -2.5 if i % 2 == 0 else 2.5
		var z := 140.0 + (i / 2) * 9.0
		_estacas.append(_peca("estacas", Vector3(x, jogo.mundo.altura(x, z), z), 0.55))
		_estacas[-1].rotation.y = PI
	for i in p().obra("balista"):
		_balistas.append(_peca("balista", Vector3(-9.4 if i == 0 else 9.4, MapaCalcada.ALTO_CIDADE + 11.9, 121.4), 1.0))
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
			if i.marcha and i.sobe <= 0.0 and i.global_position.z < 205.0 and (alvo == null or i.vida > alvo.vida):
				alvo = i
		if alvo:
			_tiro = 0.0
			b.look_at(alvo.global_position)
			jogo.atira(b.global_position + Vector3(0, 1.4, 0), alvo, 42.0, "virote", Vector3.BACK)
			jogo.sons.toca("balista", b.global_position, 2.0)
	if not _estacas.is_empty() and _picos > 0.9:
		_picos = 0.0
		for e in _estacas:
			for i in jogo.mestre.vivos():
				if i.marcha and absf(i.global_position.z - e.global_position.z) < 2.0:
					i.leva(6.0, e.global_position + Vector3(0, 0, -2), 1.0)


# ---------- Manhã ----------

func _amanhece() -> void:
	p().fase = "manha"
	jogo.mundo.atmosfera.muda(0, 9.0)
	jogo.mundo.chove(0.0)
	jogo.mundo.grade(false, 2.4)
	jogo.sons.diz("sino")
	jogo.sons.musica("dia")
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
	if p().dia >= DadosCalcada.DIAS:
		jogo.acaba("triste" if p().gente < DadosCalcada.GENTE_VITORIA else "verdadeiro" if p().badalos.size() >= 3 else "bom")
		return
	var faltam := DadosCalcada.GENTE_VITORIA - p().gente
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
	p().dia += 1
	p().fase = "dia"
	p().relogio = 0.0
	p().caravana = {}
	p().colhidos.clear()
	if p().recado.get("pago", false):
		p().recado = {}
	arma_defesas()
	jogo.dia_novo()
	jogo.heroi.cura_tudo()
	p().grava()
	fase_mudou.emit("dia")
	jogo.hud.titulo("Dia %d" % p().dia, "%d pessoas na Portagem." % p().gente)


func heroi_caiu() -> void:
	_perde(2, "Tiveram de te ir buscar: dois não voltaram")
