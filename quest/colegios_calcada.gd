class_name ColegiosCalcada
extends Node3D
## Os treze colégios: um mestre, uma prova e uma lição que fica para sempre. Tudo o que é texto e medida vem da web.

const TRAJE := {"fundo": "anciao", "monja": "cinzeira", "luar": "anciao", "camponesa": "moca", "brasa": "ferreiro", "campones": "taberneira", "geada": "anciao"}
const HOMEM := {"campones": "ferreiro"}
const PECA := {"sino": "sino", "olho": "olho", "comporta": "alavanca", "flor": "flor", "peso": "peso", "lanterna": "lanterna"}

var jogo: JogoCalcada
var _mestres := {}
var _prova := {} # a prova em curso
var _t := 0.0


func prepara(j: JogoCalcada) -> void:
	jogo = j


func p() -> Partida:
	return jogo.partida


func retoma() -> void:
	_larga()


func _q(k: String) -> Dictionary:
	for q: Dictionary in RegrasCalcada.t("colegios"):
		if q.k == k:
			return q
	return {}


## De metros dentro do colégio para o mundo.
func _em(q: Dictionary, l: Array) -> Vector3:
	return Vector3(q.x, q.y, q.z) + Vector3(l[0], l[1], l[2]).rotated(Vector3.UP, q.ry)


func onde(k: String) -> Vector2:
	var o := _em(_q(k), RegrasCalcada.t("mestres")[k])
	return Vector2(o.x, o.z)


# ---------- Mestres ----------

func _process(delta: float) -> void:
	if jogo == null or not jogo.pronto or not jogo.a_correr:
		return
	if not _prova.is_empty():
		_quadro(delta)
	_t += delta
	if _t < 0.5:
		return
	_t = 0.0
	var h := jogo.heroi.global_position
	for q: Dictionary in RegrasCalcada.t("colegios"):
		var d := Vector2(h.x, h.z).distance_to(Vector2(q.x, q.z))
		if d < 95.0 and not _mestres.has(q.k):
			_nasce(q)
			return
		elif d > 120.0 and _mestres.has(q.k):
			_mestres[q.k].queue_free()
			_mestres.erase(q.k)
		if d < 34.0 and not GameState.is_training_area and p().fase != "noite" and not p().viu("col_" + q.k):
			p().vistos.append("col_" + q.k)
			jogo.hud.titulo(q.nome, q.sub)


func _nasce(q: Dictionary) -> void:
	var o := _em(q, RegrasCalcada.t("mestres")[q.k])
	var m := MoradorCalcada.new()
	var traje: String = q.mestre.traje
	var quem: String = TRAJE.get(traje, "anciao")
	if not q.mestre.f.get("mulher", false):
		quem = HOMEM.get(traje, quem)
	m.ficha = {"quem": quem, "id": q.k, "nome": q.mestre.nome, "servico": "", "y": o.y, "rotina": [[o.x, o.z, "bracos_cruzados" if quem != "cinzeira" else "parado", 60.0, rad_to_deg(q.ry) + 180.0]], "falas": [q.mestre.ola]}
	add_child(m)
	m.prepara(jogo)
	_mestres[q.k] = m


func usaveis(prova: Callable) -> void:
	if not _prova.is_empty() or p().fase == "noite":
		return
	for k: String in _mestres:
		var m: MoradorCalcada = _mestres[k]
		prova.call(m.global_position, "Falar com " + String(m.ficha.nome).get_slice(",", 0), conversa.bind(k), 3.0)


func conversa(k: String) -> void:
	var q := _q(k)
	var m: MoradorCalcada = _mestres[k]
	var painel := jogo.painel
	painel.com = m
	m.fala(true)
	jogo.heroi.mover = Vector2.ZERO
	var l := []
	var texto: String = String(q.mestre.ola) + "\n\n" + String(q.mestre.prova)
	if k in p().licoes:
		texto = String(RegrasCalcada.t("lia").get(k, q.mestre.ola)) if k not in p().lia else String(q.mestre.ola)
		if k not in p().lia:
			p().lia.append(k)
	else:
		l.append(painel.item("Fazer a prova", String(q.prova.diz) + (". %d segundos." % int(q.prova.s) if q.prova.has("s") else "."), _comeca.bind(k), true, false, {"icone": "roda"}))
		l.append(painel.item("O que se aprende aqui?", "%s: %s E a arma da casa: %s." % [q.licao.nome, RegrasCalcada.DIZ_AQUI.get(k, q.licao.diz), q.arma[1]], Callable(), false, true, {"icone": "livro"}))
	l.append(painel.item("Até logo", "", painel._retoma, false, false, {"icone": "sair"}))
	painel._abre(painel._quem_fala(q.mestre.nome).merged({"texto": texto, "itens": l}), "")


# ---------- Provas ----------

func _comeca(k: String) -> void:
	var q := _q(k)
	jogo.painel._retoma()
	if jogo.heroi.estado == CombatFSM.E.RIDE:
		jogo.heroi.cavalo()
	_prova = {"k": k, "q": q, "tipo": q.prova.t, "t": float(q.prova.get("s", 0.0)), "n": 0, "marcas": [], "vaga": 0, "idade": 0.0}
	jogo.hud.titulo(q.prova.diz, "")
	AudioBusManager.diz("sino")
	if q.prova.t == "vagas":
		_vaga()
		return
	var l: Array = RegrasCalcada.t("marcas")[k]
	for i in l.size():
		var o := jogo.no_chao(_em(q, l[i]) + Vector3(0, 1.2, 0)) # assenta no soalho que lá houver
		var peca: String = "marca" if q.prova.t == "corrida" else PECA[q.prova.peca]
		var m := ObjetosQuest.poe(self, peca, o, q.ry, false)
		var lume := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.12
		s.height = 0.34
		lume.mesh = s
		lume.material_override = ObjetosQuest.luz(Color(1.0, 0.80, 0.4), 3.4)
		m.add_child(lume)
		lume.position.y = maxf(m.mesh.get_aabb().end.y, 1.0) + 0.45
		if peca == "peso":
			lume.position.y = 1.2
		_prova.marcas.append({"no": m, "p": o, "feito": false, "lume": lume, "aberto": true})
	_acende()


## Mostra só o que se pode tocar agora.
func _acende() -> void:
	var em_ordem: bool = _prova.tipo == "corrida" or _prova.q.prova.get("ordem", false)
	for i in _prova.marcas.size():
		var m: Dictionary = _prova.marcas[i]
		m.agora = not m.feito and (not em_ordem or i == _prova.n)
		(m.lume as Node3D).visible = m.agora
		if _prova.tipo == "corrida":
			(m.no as Node3D).visible = not m.feito
			(m.no as Node3D).scale = Vector3.ONE * (1.35 if m.agora else 0.6)


func _vaga() -> void:
	var q: Dictionary = _prova.q
	var w: Array = q.prova.w
	if _prova.vaga >= w.size():
		_ganha()
		return
	jogo.hud.aviso("Leva %d de %d" % [_prova.vaga + 1, w.size()])
	var perigo := clampi(p().nivel() / 2, 1, 4)
	for v: Array in w[_prova.vaga]:
		for i in int(v[1]):
			var a := randf() * TAU
			var i2 := jogo._nasce(v[0], q.x + cos(a) * 12.0, q.z + sin(a) * 12.0, "prova", {"perigo": perigo})
			if i2:
				i2.furia = true
	_prova.vaga += 1


## Chamado por cada pancada do herói: conta se apanhou uma peça da prova.
func bate(onde: Vector3, raio: float) -> void:
	if _prova.get("tipo", "") != "alvos":
		return
	for m: Dictionary in _prova.marcas:
		var d := ((m.no as Node3D).global_position - onde) * Vector3(1, 0, 1)
		if m.agora and d.length() < raio + 0.9 and absf((m.no as Node3D).global_position.y - onde.y) < 4.0:
			if not m.aberto:
				jogo.efeitos.fagulhas((m.no as Node3D).global_position + Vector3(0, 1.4, 0))
				continue
			_certa(m)
			return


func _certa(m: Dictionary) -> void:
	m.feito = true
	_prova.n += 1
	jogo.efeitos.brilho((m.no as Node3D).global_position + Vector3(0, 1.4, 0), 2.2, Color(1.0, 0.82, 0.45))
	AudioBusManager.toca("metal", (m.no as Node3D).global_position, 2.0)
	if _prova.n >= _prova.marcas.size():
		_ganha()
	else:
		_acende()


func marca() -> Array:
	if _prova.is_empty():
		return []
	if _prova.tipo == "vagas":
		return ["golpe", "%d de %d" % [_prova.vaga, _prova.q.prova.w.size()], false]
	return ["roda", "%d de %d · %d s" % [_prova.n, _prova.marcas.size(), ceili(_prova.t)], _prova.t < 10.0]


func _quadro(delta: float) -> void:
	var q: Dictionary = _prova.q
	var h := jogo.heroi.global_position
	_prova.idade += delta
	if Vector2(h.x, h.z).distance_to(Vector2(q.x, q.z)) > 46.0 or p().fase == "noite":
		_perde("Saíste do colégio.")
		return
	if _prova.tipo == "vagas":
		if not jogo.mestre.vivos().any(func(i: InimigoCalcada) -> bool: return i.lugar == "prova"):
			_vaga()
		return
	_prova.t -= delta
	if _prova.t <= 0.0:
		_perde("O tempo acabou. Fala com o mestre para tentar outra vez.")
		return
	for i in _prova.marcas.size():
		var m: Dictionary = _prova.marcas[i]
		var no: Node3D = m.no
		if q.prova.get("anda", false):
			no.global_position = m.p + Vector3(sin(_prova.idade * 1.7 + i * 1.3) * 2.0, 0, 0).rotated(Vector3.UP, q.ry + i)
		if q.prova.get("abre", false) and not m.feito:
			var abre := fmod(_prova.idade + i * 1.1, 3.6) < 2.2
			if abre != m.aberto:
				m.aberto = abre
				(no as MeshInstance3D).mesh = ObjetosQuest.da("olho" if abre else "olho_fechado")
				(m.lume as Node3D).visible = abre
		if _prova.tipo == "corrida" and m.agora and Vector2(h.x - m.p.x, h.z - m.p.z).length() < 2.1 and absf(h.y - m.p.y) < 3.0:
			_certa(m)
			return


func _larga() -> void:
	for m: Dictionary in _prova.get("marcas", []):
		(m.no as Node).queue_free()
	_prova = {}


func _perde(porque: String) -> void:
	_larga()
	for i in jogo.mestre.vivos():
		if i.lugar == "prova":
			i.recolhe()
	jogo.hud.titulo("Ainda não", porque)


func _ganha() -> void:
	var q: Dictionary = _prova.q
	_larga()
	if q.k in p().licoes:
		return
	p().licoes.append(q.k)
	p().conta("licoes")
	p().acerta_soma()
	jogo.heroi.mede()
	p().ganha("xp", 110)
	var i := RegrasCalcada.gera(p(), clampi(p().nivel() / 2 + 1, 2, 6), {"min": 2, "tipo": q.arma[0]})
	i.n = q.arma[1]
	jogo.hud.titulo(q.licao.nome, RegrasCalcada.DIZ_AQUI.get(q.k, q.licao.diz))
	AudioBusManager.diz("nivel")
	jogo._deixa_peca(i)
	if p().cron.segue == "col_" + q.k:
		p().cron.segue = ""
	if p().licoes.size() == 13:
		p().ganha("moedas", 400)
		jogo._deixa_peca(RegrasCalcada.gera(p(), 6, {"min": 3}))
		jogo.hud.titulo("As treze casas", "Aprendeste tudo o que elas tinham para ensinar.")
	SaveManager.grava()
