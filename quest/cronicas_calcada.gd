class_name CronicasCalcada
extends Node3D
## As doze histórias: em que passo vai cada uma, quem está onde, o que se pode tocar e o que muda com cada escolha.
## Os textos e os passos vêm da versão web (data/regras.json). O que se decide fica em `partida.cron`.

const PEDE := {
	"lumes": {"nivel": 3}, "reis": {"nivel": 4, "badalos": 1}, "roxo": {"nivel": 4, "fogo": "mina"}, "brasa": {"nivel": 5},
	"papoila": {"nivel": 6, "fogo": "reis"}, "neve": {"nivel": 6, "badalos": 2}, "azul": {"nivel": 7},
	"lua": {"nivel": 8, "fogo": "corvos"}, "outono": {"nivel": 9, "grande": true}}
const TRAJE := {"violante": "moca", "leonor": "moca", "mago": "anciao", "setimo": "guarda", "brizida": "taberneira", "regedor": "anciao", "brasia": "cinzeira", "lia": "moca", "tome": "guarda", "martim": "ferreiro", "simao": "anciao", "damiao": "guarda", "zeferino": "anciao", "eufemia": "taberneira", "lopa": "moca"}
const POSE := {"brasia": "ajoelhado", "simao": "sentado", "zeferino": "sentado", "damiao": "bracos_cruzados", "setimo": "guarda", "regedor": "parado", "lia": "parado"}
const TAMANHO := {"lia": 0.68, "tome": 0.80}
## O que diz quem não tem nada a pedir agora.
const ESPERA := {
	"violante": "Não durmo desde que a levaram. Vai com cuidado.", "leonor": "Baixo. Ela dorme com um olho.", "mago": "Continuo sem saber como me chamo. É muito maçador.",
	"setimo": "Ainda não nos renderam. Aguentamos.", "brizida": "Sem a lente, isto é só pedra a girar.", "regedor": "Devagar. Aqui tudo tem raízes.",
	"damiao": "Finge que falamos do tempo.", "eufemia": "A roupa não seca com esta maré.", "martim": "Está quente aqui dentro."}
const FINAIS := {
	"volta": ["A volta", "Lia disse o nome dela em voz alta. O mar respondeu com a voz da mãe. Foram as duas pela calçada fora, a correr, e a água deixou passar.\n\nDe manhã havia nomes escritos na areia, todos legíveis. A Portagem leu-os um por um."],
	"lista": ["O nome trocado", "Disseste o teu nome, e o mar escreveu-o. Lia entrou pela porta, sentou-se ao lume e pediu pão.\n\nNinguém na Portagem se lembra de como te chamas. Mas guardam-te sempre lugar à mesa, sem saberem porquê."],
	"sino": ["O sino é teu", "Cantaste a nota de Brásia e o sino calou-se na tua mão. O mar está à escuta, do lado de fora, à espera de ordens.\n\nLia olhou para ti e deu um passo atrás. Depois outro."]}

var jogo: JogoCalcada
var _gente := {} # quem -> MoradorCalcada
var _cenas := {} # história -> {i, nos, pontos, onde}
var _corre := {} # o que está a acontecer agora: escolta, emboscada, chefe, corrida, luz
var _levada: SeguidorCalcada
var _t := 0.0
var _livres := {}


func prepara(j: JogoCalcada) -> void:
	jogo = j


func p() -> Partida:
	return jogo.partida


## Ao começar ou trocar de partida: recolhe tudo e deixa que o caminho volte a pôr as coisas.
func retoma() -> void:
	_larga()
	for q: String in _gente:
		_gente[q].queue_free()
	_gente.clear()
	for id: String in _cenas.keys():
		_apaga(id)
	if _levada:
		_levada.queue_free()
		_levada = null
	if p().cron.segue == "" and (p().cron.i as Dictionary).is_empty():
		p().cron.segue = "porta"


# ---------- Estado ----------

func todas() -> Array:
	return RegrasCalcada.t("cronicas").keys()


func _h(id: String) -> Dictionary:
	return RegrasCalcada.t("cronicas")[id]


func passo(id: String) -> int:
	return int(p().cron.i.get(id, 0))


## O passo em curso, ou nada se a história acabou.
func agora(id: String) -> Dictionary:
	var l: Array = _h(id).passos
	return l[passo(id)] if passo(id) < l.size() else {}


func _feitos(id: String) -> Array:
	return p().cron.n.get(id, [])


## Porque é que uma história ainda não abriu. Vazio se está aberta.
func falta(id: String) -> String:
	var q: Dictionary = PEDE.get(_h(id).get("terra", ""), {})
	var l := PackedStringArray()
	if p().nivel() < int(q.get("nivel", 0)):
		l.append("nível %d" % int(q.nivel))
	if p().badalos.size() < int(q.get("badalos", 0)):
		l.append("%d badalo%s da Sé" % [int(q.badalos), "" if int(q.badalos) == 1 else "s"])
	if q.has("fogo") and q.fogo not in p().fogueiras:
		l.append("a fogueira de " + String(LugaresCalcada.de(q.fogo).get("nome", q.fogo)))
	if q.has("grande") and not p().decidiu("grande"):
		l.append("acabar a história da princesa ou a do mago")
	return "" if l.is_empty() else "Pede " + ", ".join(l) + "."


func estado(id: String) -> Dictionary:
	var h := _h(id)
	var d := {"nome": h.nome, "frase": "", "estado": "aberta"}
	if h.has("heroi") and h.heroi != p().heroi:
		d.estado = "escondida"
	elif agora(id).is_empty():
		d.estado = "feita"
		d.frase = "Está contada."
	else:
		var f := falta(id)
		if f != "" and passo(id) == 0:
			d.estado = "fechada"
			d.frase = f
		else:
			var s := agora(id)
			d.frase = s.t
			var n: int = s.pontos.size() if s.has("pontos") else 0
			if n > 1:
				d.frase += " (%d de %d)" % [_feitos(id).size(), n]
	return d


func aberta(id: String) -> bool:
	return estado(id).estado == "aberta"


# ---------- Onde ----------

func _xz(q: Dictionary) -> Vector2:
	return Vector2(q.x, q.z)


## O sítio que a história pede agora, para o mapa.
func alvo() -> Variant:
	var id: String = p().cron.segue
	if id.begins_with("col_"):
		return jogo.colegios.onde(id.trim_prefix("col_"))
	if id.begins_with("boca_"):
		return jogo.fundos.onde(id.trim_prefix("boca_"))
	if id == "" or not RegrasCalcada.t("cronicas").has(id) or not aberta(id):
		return null
	if _corre.get("id", "") == id and _corre.has("lider"):
		return Vector2(_corre.lider.global_position.x, _corre.lider.global_position.z)
	var s := agora(id)
	match String(s.tipo):
		"fala":
			if _gente.has(s.quem):
				return Vector2(_gente[s.quem].global_position.x, _gente[s.quem].global_position.z)
			var o := _onde(s.quem)
			return null if o == Vector2.INF else o
		"usa", "serpe":
			return _ponto_perto(id, s)
		"vence", "limpa":
			return LugaresCalcada.de(s.id).get("em", null)
		"espera":
			return _xz(s.onde)
		"escolta":
			return _xz(s.de)
		"siga":
			return Vector2(s.via[0][0], s.via[0][1])
	return _xz(s.p) if s.has("p") else null


func _ponto_perto(id: String, s: Dictionary) -> Variant:
	var h := Vector2(jogo.heroi.global_position.x, jogo.heroi.global_position.z)
	var melhor: Variant = null
	var l := _feitos(id)
	for i in (s.pontos as Array).size():
		if l.has(float(i)) or l.has(i):
			continue
		var q := _xz(s.pontos[i])
		for c: Array in _cenas.get(id, {}).get("pontos", []): # já posto: conta o sítio certo
			if int(c[0]) == i:
				q = Vector2((c[1] as Node3D).global_position.x, (c[1] as Node3D).global_position.z)
		if s.get("ordem", false):
			return q
		if melhor == null or q.distance_to(h) < (melhor as Vector2).distance_to(h):
			melhor = q
	return melhor


## Onde está uma pessoa das histórias neste momento, ou INF se não está em lado nenhum.
func _onde(quem: String) -> Vector2:
	var d := p()
	var g: Dictionary = RegrasCalcada.t("gente")[quem]
	match quem:
		"leonor":
			if d.decidiu("princesa") == "viva":
				return LugaresCalcada.na_portagem(7.6, -14.0)
			if passo("princesa") > 4:
				return Vector2.INF
		"mago":
			if d.decidiu("mago") == "livre":
				return LugaresCalcada.na_portagem(-7.8, -17.0)
		"zeferino":
			if d.decidiu("porta") == "errado":
				return Vector2.INF
		"eufemia":
			if d.decidiu("tadeu") == "expulsa":
				return Vector2.INF
		"brasia":
			if d.decidiu("brasia") == "perdoada":
				return Vector2.INF
		"setimo":
			if d.decidiu("planos") and not d.decidiu("legiao"):
				return Vector2.INF
		"lia":
			if d.decidiu("fim") == "lista":
				return LugaresCalcada.na_portagem(4.2, -46.0)
			if d.decidiu("fim"):
				return Vector2.INF
		"tome":
			if d.decidiu("tome") == "vigia":
				return LugaresCalcada.na_portagem(-2.6, 14.0)
	if g.has("p") and quem != "martim":
		return _xz(g.p)
	for id: String in todas():
		if not aberta(id):
			continue
		var s := agora(id)
		if s.tipo == "fala" and s.quem == quem:
			return _xz(g.p) if g.has("p") else _sitio_do_passo(id)
	return Vector2.INF


## Quem não tem casa espera onde a história parou: no fim da escolta anterior, ou no começo da seguinte.
func _sitio_do_passo(id: String) -> Vector2:
	var l: Array = _h(id).passos
	for i in range(passo(id) - 1, -1, -1):
		if l[i].has("via"):
			return Vector2(l[i].via[-1][0], l[i].via[-1][1]) + Vector2(1.6, 0.8)
		if l[i].has("p"):
			return _xz(l[i].p) + Vector2(1.6, 0.8)
	for i in range(passo(id) + 1, l.size()):
		if l[i].has("de"):
			return _xz(l[i].de) + Vector2(1.8, 1.4)
	return Vector2.INF


# ---------- Gente ----------

func gente() -> Array:
	return _gente.values()


func _poe_gente() -> void:
	var h := Vector2(jogo.heroi.global_position.x, jogo.heroi.global_position.z)
	for quem: String in TRAJE:
		var o := _onde(quem)
		var perto := o != Vector2.INF and o.distance_to(h) < 90.0
		if _gente.has(quem):
			var m: MoradorCalcada = _gente[quem]
			if m.a_falar:
				continue
			if not perto and (o == Vector2.INF or o.distance_to(h) > 110.0) or o != Vector2.INF and o.distance_to(m.get_meta("em")) > 3.0:
				m.queue_free()
				_gente.erase(quem)
		elif perto:
			_nasce_gente(quem, o)
			return # uma por vez, para não prender o quadro


func _nasce_gente(quem: String, o: Vector2) -> void:
	var g: Dictionary = RegrasCalcada.t("gente")[quem]
	var q := jogo.mundo.pousa(o.x, o.y, 0.7)
	var olha := rad_to_deg(atan2(-(jogo.heroi.global_position.x - q.x), -(jogo.heroi.global_position.z - q.z)))
	var m := MoradorCalcada.new()
	m.ficha = {"quem": TRAJE[quem], "id": quem, "nome": g.nome, "servico": "", "rotina": [[q.x, q.z, POSE.get(quem, "parado"), 60.0, olha]], "falas": [g.get("sobra", ESPERA.get(quem, "…"))]}
	m.set_meta("em", o)
	add_child(m)
	m.prepara(jogo)
	m.figura.scale *= float(TAMANHO.get(quem, 1.0))
	if g.get("alma", false):
		m.figura.tinge(Color(0.45, 0.80, 1.0, 0.55))
	_gente[quem] = m


## A história que tem alguma coisa a dizer por esta pessoa.
func _de_quem(quem: String) -> String:
	for id: String in todas():
		if aberta(id) and agora(id).tipo == "fala" and agora(id).quem == quem:
			return id
	return ""


func tem_que_dizer(m: MoradorCalcada) -> bool:
	return _de_quem(m.ficha.get("id", "")) != ""


func conversa(m: MoradorCalcada) -> void:
	var id := _de_quem(m.ficha.id)
	jogo.painel.com = m
	m.fala(true)
	jogo.heroi.mover = Vector2.ZERO
	if id == "":
		jogo.painel._fala(m, 0)
		return
	var s := agora(id)
	var texto: String = s.texto
	if s.has("texto_se") and p().decidiu(s.texto_se[0]) == s.texto_se[1]:
		texto = s.texto_se[2]
	_pergunta(id, m.ficha.nome, texto, s.o)


## Uma página com fala e escolhas.
func _pergunta(id: String, nome: String, texto: String, opcoes: Array) -> void:
	var painel := jogo.painel
	var l := []
	for o: Dictionary in opcoes:
		var pode: bool = not o.has("se") or p().decidiu(o["se"][0]) == o["se"][1]
		l.append(painel.item(o.t, o.get("sub", "") if pode else "Só quem aprendeu a nota com Brásia.", _escolhe.bind(id, nome, o), false, not pode, {"icone": "fala"}))
	l.append(painel.item("Depois", "", painel._retoma, false, false, {"icone": "sair"}))
	painel._abre(painel._quem_fala(nome).merged({"texto": texto, "itens": l}), "")


func _escolhe(id: String, nome: String, o: Dictionary) -> void:
	if o.has("vai"):
		_pergunta(id, nome, o.vai.texto, o.vai.o)
		return
	if o.has("erra"):
		_diz(nome, o.erra)
		for v: Array in o.get("vem", []):
			_cerca(v[0], int(v[1]), jogo.heroi.global_position, 9.0, id)
		return
	var fim: String = o.get("fim", "")
	_da(o)
	if o.has("resp"):
		_diz(nome, o.resp)
	elif fim == "":
		jogo.painel._retoma()
	avanca(id)
	if fim != "":
		jogo.painel._abre({"tipo": "folha", "titulo": FINAIS[fim][0], "texto": FINAIS[fim][1], "itens": [jogo.painel.item("Seguir caminho", "", jogo.painel._retoma)], "volta": jogo.painel._retoma}, "sino")


func _diz(nome: String, texto: String) -> void:
	jogo.painel._abre(jogo.painel._quem_fala(nome).merged({"texto": texto, "itens": [jogo.painel.item("Seguir", "", jogo.painel._retoma, false, false, {"icone": "sair"})]}), "")


## Dá o que uma escolha promete.
func _da(o: Dictionary) -> void:
	var d := p()
	for k: String in o.get("feito", {}):
		d.cron.feito[k] = o.feito[k]
	for k: String in o.get("da", {}):
		d.ganha("moedas" if k == "ouro" else k, int(o.da[k]))
	if o.has("gente"):
		d.ganha("gente", int(o.gente))
	if o.has("pontos"):
		d.pontos += int(o.pontos)
	if o.has("lume"):
		d.lumes += int(o.lume)
	if o.has("xp"):
		d.ganha("xp", int(o.xp))
	for i in int(o.get("runas", 0)):
		for r in RegrasCalcada.RUNAS:
			d.runas[r] = int(d.runas.get(r, 0)) + 1
	if o.has("reliquia"):
		jogo._deixa_peca(RegrasCalcada.tesouro(d, o.reliquia, clampi(d.nivel() / 2 + 2, 3, 6)))


# ---------- Andar para a frente ----------

func avanca(id: String, diz := "") -> void:
	var s := agora(id)
	if s.is_empty():
		return
	_apaga(id)
	p().cron.i[id] = passo(id) + 1
	p().cron.n.erase(id)
	p().ganha("xp", 45)
	AudioBusManager.diz("folha")
	if diz != "":
		jogo.hud.titulo(_h(id).nome, diz)
	var a := agora(id)
	if a.is_empty():
		p().ganha("xp", 260)
		p().conta("cronicas")
		jogo._deixa_peca(RegrasCalcada.gera(p(), clampi(p().nivel() / 2 + 1, 2, 6), {"min": 2}))
		jogo.hud.titulo(_h(id).nome, "Esta história está contada.")
		if p().cron.segue == id:
			p().cron.segue = ""
	else:
		if p().cron.segue == "":
			p().cron.segue = id
		jogo.hud.nota(a.t, "livro")
	SaveManager.grava()


func _apaga(id: String) -> void:
	if not _cenas.has(id):
		return
	for n: Variant in _cenas[id].nos: # pode já ter saído do mundo
		if is_instance_valid(n):
			(n as Node).queue_free()
	_cenas.erase(id)


## Põe no mundo as coisas do passo em curso, quando o herói se aproxima.
func _poe_cena(id: String) -> void:
	var s := agora(id)
	var l: Array[Node] = []
	var pontos: Array = []
	var feitos := _feitos(id)
	for i in (s.get("pontos", []) as Array).size():
		if feitos.has(float(i)) or feitos.has(i):
			continue
		var q := _xz(s.pontos[i])
		var onde := jogo.mundo.pousa(q.x, q.y, 0.7)
		var m := ObjetosQuest.poe(self, s.obj, onde, q.x * 0.7)
		l.append(m)
		pontos.append([i, m])
	match String(s.tipo):
		"emboscada":
			var q := _xz(s.p)
			var m := ObjetosQuest.poe(self, "marca", jogo.mundo.pousa(q.x, q.y, 0.7), 0.0)
			l.append(m)
		"corre", "diz", "chefe":
			var q := _xz(s.p)
			l.append(ObjetosQuest.poe(self, "campa" if s.tipo == "diz" else "bigorna" if s.tipo == "chefe" else "marca", jogo.mundo.pousa(q.x, q.y, 0.7), 0.0))
	_cenas[id] = {"i": passo(id), "nos": l, "pontos": pontos}


func _sitio(id: String) -> Vector2:
	var s := agora(id)
	if s.has("pontos"):
		var q: Variant = _ponto_perto(id, s)
		return q if q != null else Vector2.INF
	if s.has("p"):
		return _xz(s.p)
	if s.has("de"):
		return _xz(s.de)
	return Vector2.INF


func _process(delta: float) -> void:
	if jogo == null or not jogo.pronto or not jogo.a_correr or GameState.is_training_area:
		return
	if not _corre.is_empty():
		_quadro_corre(delta)
	if _levada:
		_quadro_leva(delta)
	_t += delta
	if _t < 0.4:
		return
	_t = 0.0
	_poe_gente()
	var h := Vector2(jogo.heroi.global_position.x, jogo.heroi.global_position.z)
	for id: String in todas():
		if not aberta(id):
			continue
		var s := agora(id)
		if s.tipo in ["vence", "limpa", "espera"]:
			if _cumprido(s):
				avanca(id, s.get("diz", ""))
			continue
		if s.tipo == "serpe" and p().caidos.has("castelo:serpe"):
			if not p().cron.feito.has("serpe"):
				p().cron.feito.serpe = "morta"
			avanca(id, "Urrasca caiu. As correntes já não prendem ninguém.")
			continue
		if s.tipo == "leva":
			if _levada == null:
				_nasce_levada(s)
			continue
		var o := _sitio(id)
		var d := o.distance_to(h) if o != Vector2.INF else INF
		if d < 100.0 and not _cenas.has(id):
			_poe_cena(id)
		elif d > 130.0 and _cenas.has(id):
			_apaga(id)


func _cumprido(s: Dictionary) -> bool:
	match String(s.tipo):
		"vence":
			return p().caidos.any(func(q: String) -> bool: return q.begins_with(String(s.id) + ":") and not q.ends_with(":veterano"))
		"limpa":
			return p().limpos.has(s.id)
	return int(p().contas.get("cantora", 0)) > 0


# ---------- O que se pode tocar ----------

## `prova` é a função do jogo que escolhe o mais próximo: prova.call(onde, texto, faz, raio).
func usaveis(prova: Callable) -> void:
	if GameState.is_training_area:
		return
	for m: MoradorCalcada in gente():
		prova.call(m.global_position, "Falar com " + String(m.ficha.nome).get_slice(",", 0), conversa.bind(m), 2.8)
	if not _corre.is_empty():
		return
	for id: String in _cenas:
		var s := agora(id)
		for q: Array in _cenas[id].pontos:
			var texto: String = s.acao if s.acao is String else s.acao[q[0]]
			prova.call((q[1] as Node3D).global_position, texto, _toca.bind(id, int(q[0])), 2.7)
	for id: String in todas():
		if not aberta(id):
			continue
		var s := agora(id)
		if s.tipo in ["diz", "chefe", "emboscada", "corre"]:
			var q := _xz(s.p)
			prova.call(_livre(q), s.acao, _comeca.bind(id), 3.0)
		elif s.tipo == "escolta":
			var q := _xz(s.de)
			prova.call(_livre(q), s.acao, _comeca.bind(id), 3.0)
		elif s.tipo == "siga":
			var q: Array = s.via[0]
			prova.call(_livre(Vector2(q[0], q[1])), "Seguir a luz pequena", _comeca.bind(id), 9.0)


## O chão livre mais perto de um sítio, com a mesma folga com que lá se põem as coisas.
func _livre(q: Vector2) -> Vector3:
	if not _livres.has(q):
		_livres[q] = jogo.mundo.pousa(q.x, q.y, 0.7)
	return _livres[q]


func _ha_guardas(lugar: String) -> bool:
	return jogo.mestre.vivos().any(func(i: InimigoCalcada) -> bool: return i.lugar == lugar)


func _toca(id: String, i: int) -> void:
	var s := agora(id)
	if s.has("limpo") and _ha_guardas(s.limpo):
		jogo.hud.aviso("Ainda há quem guarde isto")
		return
	var feitos := _feitos(id).duplicate()
	var perigo := jogo.perigo_em(_xz(s.pontos[i]))
	if s.get("ordem", false) and i != feitos.size():
		p().cron.n.erase(id)
		_apaga(id)
		jogo.hud.titulo("As runas apagaram-se", s.dica)
		for v: Array in s.get("vem", []):
			_cerca(v[0], int(v[1]), jogo.heroi.global_position, 9.0, "cronica", perigo)
		return
	jogo.heroi.figura.faz("apanhar", {"ritmo": 1.5, "sai": 0.3})
	feitos.append(i)
	p().cron.n[id] = feitos
	for q: Array in _cenas[id].pontos.duplicate():
		if int(q[0]) == i:
			jogo.efeitos.brilho((q[1] as Node3D).global_position + Vector3(0, 0.8, 0), 1.6, Color(1.0, 0.78, 0.4))
			_cenas[id].pontos.erase(q)
			if s.tipo == "serpe" or s.obj in ["lume", "ovo", "chave", "estandarte", "lente", "vara", "apito", "carta", "fita", "vidro", "molde", "sapato", "ardosia"]:
				DissolveCalcada.desfaz(q[1], 0.9)
			else:
				for f in (q[1] as Node3D).get_children():
					f.queue_free()
	AudioBusManager.toca("metal" if s.obj in ["grampo", "chave", "alavanca"] else "acende" if s.obj in ["sinal", "runa"] else "arca", jogo.heroi.global_position)
	var acabou: bool = feitos.size() >= (s.pontos as Array).size()
	if not acabou or s.tipo == "serpe":
		for v: Array in s.get("vem", []):
			_cerca(v[0], int(v[1]), jogo.heroi.global_position, 12.0, "cronica", perigo)
	if s.has("pistas"):
		var fim: String = "\n\n" + String(s.diz) if acabou else ""
		jogo.painel._abre({"tipo": "folha", "titulo": _h(id).nome, "texto": String(s.pistas[i]) + fim, "itens": [jogo.painel.item("Guardar no diário", "", jogo.painel._retoma, false, false, {"icone": "livro"})], "volta": jogo.painel._retoma})
	if acabou and s.tipo == "serpe":
		p().cron.feito.serpe = "livre"
		for b in jogo.mestre.vivos():
			if b.ficha.quem == "serpe":
				jogo.efeitos.poeira(b.global_position, 3.0)
				b.recolhe()
				jogo.mestre.chefe_mudou.emit(null)
		p().caidos.append("castelo:serpe")
		AudioBusManager.diz("badalada")
		avanca(id, "Urrasca abriu as asas, olhou uma vez para trás e foi-se embora por cima do mar.")
	elif acabou:
		avanca(id, "" if s.has("pistas") else s.get("diz", ""))
	else:
		SaveManager.grava()


## Inimigos à volta de um ponto.
func _cerca(quem: String, n: int, onde: Vector3, raio: float, lugar: String, perigo := 1) -> void:
	for k in n:
		var a := randf() * TAU
		var i := jogo._nasce(quem, onde.x + cos(a) * raio, onde.z + sin(a) * raio, lugar, {"perigo": perigo})
		if i:
			i.furia = true
			jogo.efeitos.poeira(i.global_position, 0.8)


# ---------- O que demora: escoltas, emboscadas, chefes, corrida, luz ----------

func _comeca(id: String) -> void:
	var s := agora(id)
	match String(s.tipo):
		"diz":
			jogo.heroi.mover = Vector2.ZERO
			_pergunta_da_pedra(id, s)
		"escolta":
			_parte(id, s)
		"emboscada":
			_corre = {"id": id, "tipo": "emboscada", "grupo": 0, "t": 0.0}
			jogo.hud.titulo(s.t, "")
		"chefe":
			var q := _xz(s.p)
			var i := jogo._nasce(s.b, q.x + 3.0, q.y + 3.0, "cron_" + id, {"nome": s.nome, "vida": float(s.forca) * 0.5, "perigo": jogo.perigo_em(q), "escala": 1.1})
			if i:
				_corre = {"id": id, "tipo": "chefe", "b": i, "reforco": 0, "fala": 0}
				jogo.mestre.chefe_mudou.emit(i)
				AudioBusManager.musica("chefe")
		"corre":
			var onde := LugaresCalcada.na_portagem(1.4, 12.0)
			var l := _segue_novo("lia", Vector3(onde.x, 0, onde.y))
			_corre = {"id": id, "tipo": "corre", "t": 46.0, "foi": false, "lider": l}
			jogo.hud.titulo("Até ao fim da calçada e volta", "Quarenta e cinco segundos. A rir, se conseguires.")
		"siga":
			var l := _segue_novo("luz", Vector3(s.via[0][0], 0, s.via[0][1]))
			_corre = {"id": id, "tipo": "siga", "lider": l, "i": 0}


## Uma decisão tomada junto a uma pedra, sem ninguém do outro lado.
func _pergunta_da_pedra(id: String, s: Dictionary) -> void:
	_pergunta(id, s.nome, s.texto, s.o)


func _segue_novo(quem: String, onde: Vector3, alma := false) -> SeguidorCalcada:
	var l := SeguidorCalcada.new()
	add_child(l)
	l.prepara(jogo, quem, jogo.no_chao(onde + Vector3(0, jogo.mundo.altura(onde.x, onde.z) + 0.5, 0)), alma)
	return l


func _parte(id: String, s: Dictionary) -> void:
	var l: Array[SeguidorCalcada] = []
	var q := _xz(s.de)
	for k in (s.quem as Array).size():
		l.append(_segue_novo(s.quem[k], Vector3(q.x + (k % 2) * 1.5, 0, q.y + k * 1.2), id in ["tome", "doze"]))
	_corre = {"id": id, "tipo": "escolta", "lider": l[0], "fila": l, "i": 0, "vida": float(s.vida) * l.size(), "cheia": float(s.vida) * l.size()}
	_marco(s, 0)


## Chegar a um marco do caminho: alguém fala e alguém ataca.
func _marco(s: Dictionary, i: int) -> void:
	var k := str(i)
	if s.falas.has(k):
		jogo.hud.titulo(s.falas[k][0], s.falas[k][1])
	for v: Array in s.get("emb", {}).get(k, []):
		_cerca(v[0], int(v[1]), _corre.lider.global_position, 15.0, "cronica", jogo.perigo_em(Vector2(_corre.lider.global_position.x, _corre.lider.global_position.z)))


## O que o canto do ecrã diz: [ícone, texto, urgente], ou nada.
func marca() -> Array:
	match _corre.get("tipo", ""):
		"escolta":
			var k: float = _corre.vida / _corre.cheia
			return ["gente", "%d%%" % ceili(k * 100.0), k < 0.4]
		"emboscada":
			return ["golpe", "%d de %d" % [_corre.grupo, agora(_corre.id).grupos.size()], false]
		"corre":
			return ["livro", "%d s" % ceili(_corre.t), _corre.t < 10.0]
	return []


func _larga() -> void:
	for l: Variant in _corre.get("fila", [_corre.get("lider", null)]):
		if l != null and is_instance_valid(l):
			(l as Node).queue_free()
	_corre = {}


func _falha(porque: String) -> void:
	_larga()
	for i in jogo.mestre.vivos():
		if i.lugar == "cronica" or i.lugar.begins_with("cron_"):
			i.recolhe()
	jogo.hud.titulo("Outra vez", porque)


func _quadro_corre(delta: float) -> void:
	var id: String = _corre.id
	var s := agora(id)
	var h := jogo.heroi.global_position
	if s.is_empty():
		_larga()
		return
	match String(_corre.tipo):
		"escolta":
			_quadro_escolta(delta, s, h)
		"emboscada": # um grupo de cada vez; o seguinte só vem quando este caiu
			var o := _xz(s.p)
			if Vector2(h.x, h.z).distance_to(o) > float(s.r) + 26.0:
				_falha("Saíste antes de acabar.")
				return
			_corre.t -= delta
			# só contam os daqui: os que sobraram de outra história, longe, não prendem esta
			if _corre.t > 0.0 or jogo.mestre.vivos().any(func(i: InimigoCalcada) -> bool: return i.lugar == "cronica" and Vector2(i.global_position.x, i.global_position.z).distance_to(o) < float(s.r) + 40.0):
				return
			if _corre.grupo >= s.grupos.size():
				_larga()
				avanca(id, s.get("diz", ""))
				return
			var g: Dictionary = s.grupos[_corre.grupo]
			for v: Array in g.vem:
				_cerca(v[0], int(v[1]), Vector3(o.x, 0, o.y), float(s.r) + 5.0, "cronica", jogo.perigo_em(o))
			jogo.hud.titulo(g.fala[0], g.fala[1])
			_corre.grupo += 1
			_corre.t = 1.6 # tempo de nascerem todos antes de se contarem
		"chefe":
			var b: InimigoCalcada = _corre.b
			if b.morto or not b.ativo:
				var venceu := b.morto or b.vida <= 0.0
				_larga()
				jogo.mestre.chefe_mudou.emit(null)
				AudioBusManager.musica(p().fase)
				if venceu:
					avanca(id, s.get("diz", ""))
				return
			if b.global_position.distance_to(h) > 75.0:
				_falha("Voltou para dentro do bronze.")
				jogo.mestre.chefe_mudou.emit(null)
				return
			var k := b.vida / b.vida_cheia
			if _corre.fala < s.falas.size() and k <= float(s.falas[_corre.fala][0]):
				jogo.hud.titulo(s.falas[_corre.fala][1], s.falas[_corre.fala][2])
				_corre.fala += 1
			if _corre.reforco < s.reforcos.size() and k <= float(s.reforcos[_corre.reforco][0]):
				for v: Array in s.reforcos[_corre.reforco][1]:
					_cerca(v[0], int(v[1]), b.global_position, 9.0, "cronica", b.nivel)
				_corre.reforco += 1
		"corre":
			_corre.t -= delta
			var l: SeguidorCalcada = _corre.lider
			# metros para sul da soleira da Portagem: corre-se da porta até aos 60 e volta-se
			var eu := LugaresCalcada.PORTA.y - h.z
			var ela := LugaresCalcada.PORTA.y - l.global_position.z
			var vai := LugaresCalcada.na_portagem(1.2, 62.0 if not _corre.foi else 9.0)
			var d := eu - ela if not _corre.foi else ela - eu
			l.vai(delta, Vector3(vai.x, 0, vai.y), clampf(6.4 + d * 0.35, 3.0, 9.5))
			if eu > 58.0 and not _corre.foi:
				_corre.foi = true
				jogo.hud.titulo("Lia", "Agora para trás! Não vale parar!")
			if _corre.foi and eu < 13.0:
				_larga()
				avanca(id, "Ninguém pagou. Ninguém deu o nome. O mar não soube o que fazer.")
			elif _corre.t <= 0.0:
				_falha("Lia: \"Demoraste muito. Outra vez, outra vez!\"")
		"siga":
			var l: SeguidorCalcada = _corre.lider
			var q: Array = s.via[_corre.i]
			var longe := l.global_position.distance_to(h)
			if longe > 80.0:
				_falha("A luz voltou para onde a encontraste.")
				return
			var chegou := l.vai(delta, Vector3(q[0], 0, q[1]), float(s.vel) if longe < 12.0 else 0.0, 1.0)
			if chegou:
				if s.falas.has(str(_corre.i)):
					var f: Array = s.falas[str(_corre.i)]
					jogo.hud.titulo(f[0], f[1])
				_corre.i += 1
				if _corre.i >= s.via.size():
					_larga()
					avanca(id)


func _quadro_escolta(delta: float, s: Dictionary, h: Vector3) -> void:
	var id: String = _corre.id
	var l: SeguidorCalcada = _corre.lider
	var perto := l.global_position.distance_to(h)
	if perto > 90.0:
		_falha(s.cai)
		return
	var ameaca := 0
	for i in jogo.mestre.vivos():
		var d := i.global_position.distance_to(l.global_position)
		if d < 11.0:
			ameaca += 1
		if d < 2.8 and i.a_atacar():
			_corre.vida -= 9.0 * delta
	if _corre.vida <= 0.0:
		_falha(s.cai)
		return
	var q: Array = s.via[_corre.i]
	var v := 0.0 if ameaca > 0 or perto > 20.0 else float(s.vel) * 1.25
	var chegou := l.vai(delta, Vector3(q[0], 0, q[1]), v, 0.8)
	for k in range(1, _corre.fila.size()):
		var a: SeguidorCalcada = _corre.fila[k]
		var f: SeguidorCalcada = _corre.fila[k - 1]
		var folga := 3.0 if f.quem == "carro" else 1.6
		a.vai(delta, f.global_position, v * 1.25 if f.global_position.distance_to(a.global_position) > folga else 0.0, folga)
	if chegou:
		_corre.i += 1
		if _corre.i >= s.via.size():
			_larga()
			avanca(id, s.get("diz", ""))
		else:
			_marco(s, _corre.i)


# ---------- Levar alguém ----------

func _nasce_levada(s: Dictionary) -> void:
	var h := jogo.heroi.global_position
	_levada = _segue_novo(s.quem, h - jogo.heroi.frente() * 2.0)
	jogo.hud.nota(s.diz, "gente")


func _quadro_leva(delta: float) -> void:
	var s := agora("princesa")
	if s.get("tipo", "") != "leva":
		_levada.queue_free()
		_levada = null
		return
	var h := jogo.heroi.global_position
	var na_sela := jogo.heroi.estado == CombatFSM.E.RIDE
	_levada.visible = not na_sela
	if na_sela or _levada.global_position.distance_to(h) > 24.0:
		_levada.global_position = jogo.no_chao(h - jogo.heroi.frente() * 2.0 + Vector3(0, 0.5, 0))
	else:
		_levada.vai(delta, h, clampf(_levada.global_position.distance_to(h) * 1.5, 0.0, 7.5), 2.2)
	if Vector2(h.x, h.z).distance_to(_xz(s.p)) < 11.0:
		_levada.queue_free()
		_levada = null
		avanca("princesa", "Violante já vinha a correr.")
