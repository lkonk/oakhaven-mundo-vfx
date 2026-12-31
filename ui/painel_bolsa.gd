class_name PainelBolsa
extends PaginasTinta
## As páginas do que se traz e do que se segue: peças, runas, talentos, encomendas, loja e diário.
## PainelCalcada herda isto e junta-lhe o resto do menu.

const ICONE_PECA := {"montante": "espadas", "martelo": "malho", "maca": "malho", "gibao": "couraca", "malha": "couraca", "brigantina": "couraca",
	"capuz": "elmo", "ferro": "elmo", "bacinete": "elmo", "celada": "elmo", "coroa": "elmo", "chifres": "elmo"}
const RAMO_ICONE := {"lamina": "espada", "muralha": "defesa", "chama": "fogo", "sangue": "sangue", "verbo": "poder"}
const RUNA_ICONE := {"fogo": "fogo", "gelo": "gelo", "veneno": "breu", "sangue": "sangue"}


# ---------- O que quem herda responde ----------

func _pausa_em(_a: int) -> void:
	pass


func _retoma() -> void:
	pass


func _quem_fala(_nome: String) -> Dictionary:
	return {}


func _responde(_m: MoradorCalcada, _texto: String, _som := "moeda") -> void:
	pass


func aba(nome: String) -> Callable:
	return _pausa_em.bind(ABAS.find(nome))


func _fica(nome: String) -> void:
	var e := _escolha
	var r := _rola
	_pausa_em(ABAS.find(nome))
	_escolha = e
	_rola = r


# ---------- Peças ----------

static func icone_peca(i: Dictionary) -> String:
	var t: String = i.get("t", "")
	return ICONE_PECA.get(t, t if IconesTinta.ONDE.has(t) else "amuleto")


func _linha_peca(i: Dictionary, faz: Callable, marca := false, valor := "") -> Dictionary:
	return item(i.n, RegrasCalcada.resumo(i), faz, marca, false, {"icone": icone_peca(i), "valor": valor, "cor": RegrasCalcada.cor(i)})


func _aba_pecas() -> Dictionary:
	var p := jogo.partida
	var l := []
	for c in RegrasCalcada.CASAS:
		var i: Dictionary = p.eq.get(c, {})
		var na_mao: bool = c == ("seg" if p.outra else "arma")
		if i.is_empty():
			l.append(item(RegrasCalcada.NOME_CASA[c], "Vazio", _casa_aberta.bind(c), false, p.bolsa.all(func(b: Dictionary) -> bool: return RegrasCalcada.casa(b) != c), {"icone": RegrasCalcada.ICONE_CASA[c] if c != "peito" else "couraca"}))
		else:
			l.append(_linha_peca(i, _casa_aberta.bind(c), na_mao, "na mão" if na_mao else ""))
	var postos := ", ".join(p.postos.map(func(a: String) -> String: return DadosCalcada.AMULETOS[a].nome))
	l.append(item("Amuletos", postos if postos != "" else "%d achados" % p.amuletos.size(), _amuletos, false, false, {"icone": "amuleto", "valor": "%d de 2" % p.postos.size()}))
	var mt := p.mont
	l.append(item("Montada", "%s, %s" % ["Geada, a loba" if mt.quem == "loba" else "O cavalo", String(Montaria.BARDAS[int(mt.fato)].nome).to_lower()], _montada, false, false, {"icone": "cavalo"}))
	var b := p.bolsa.duplicate()
	b.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return RegrasCalcada.nota(x) > RegrasCalcada.nota(y))
	for i: Dictionary in b:
		l.append(_linha_peca(i, _peca.bind(i), false, "melhor" if p.e_melhor(i) else ""))
	var h := jogo.heroi
	return {"sub": "Bolsa: %d de %d. Runas: %s." % [p.bolsa.size(), RegrasCalcada.BOLSA, _diz_runas()], "itens": l,
		"texto": "Vida %d, fôlego %d, defesa %d%%, golpe %d%%, poderes %d%%, certeiro %d%%." % [int(h.vida_max), int(h.folego_max), roundi(p.soma("defesa") * 100), roundi(p.forca() * 100), roundi(p.fe() * 100), roundi(p.soma("critico") * 100)]}


func _diz_runas() -> String:
	var l := PackedStringArray()
	for r in RegrasCalcada.RUNAS:
		if int(jogo.partida.runas.get(r, 0)) > 0:
			l.append("%d de %s" % [int(jogo.partida.runas[r]), r])
	return ", ".join(l) if not l.is_empty() else "nenhuma"


## Uma casa do corpo: o que lá está e o que se pode pôr em vez disso.
func _casa_aberta(c: String) -> void:
	var p := jogo.partida
	var tenho: Dictionary = p.eq.get(c, {})
	var l := []
	if not tenho.is_empty():
		l.append(_linha_peca(tenho, _peca.bind(tenho), true, "posta"))
	for i: Dictionary in p.bolsa:
		if RegrasCalcada.casa(i) == c:
			l.append(_linha_peca(i, _peca.bind(i), false, _difere(i)))
	_abre({"tipo": "folha", "titulo": RegrasCalcada.NOME_CASA[c], "sub": "" if l.size() > 1 else "Na bolsa não há mais nada para aqui.", "texto": "", "itens": l, "volta": aba("Peças"), "uma_coluna": true})


func _difere(i: Dictionary) -> String:
	var d := roundi(RegrasCalcada.nota(i) - RegrasCalcada.nota(jogo.partida.eq.get(RegrasCalcada.casa(i), {})))
	return "%s%d" % ["+" if d > 0 else "", d] if d != 0 else "igual"


func _peca(i: Dictionary) -> void:
	var p := jogo.partida
	var posta: bool = p.eq.values().has(i)
	var l := []
	var t := RegrasCalcada.resumo(i)
	var livres: Dictionary = RegrasCalcada.t("livres")
	if livres.has(i.t):
		t += "\n\n%s. %s" % [livres[i.t].nome, livres[i.t].diz]
	if i.has("l"):
		t += "\n\n%s. %s" % [RegrasCalcada.t("linhagens")[i.l].nome, RegrasCalcada.t("linhagens")[i.l].diz]
	if i.has("e"):
		t += "\n\n%s. %s" % [RegrasCalcada.t("runas")[i.e][0], RegrasCalcada.t("runas")[i.e][1]]
	if not posta:
		l.append(item("Usar", "Mudança: " + _difere(i), _veste.bind(i), true, false, {"icone": icone_peca(i)}))
		l.append(item("Vender", "%d moedas" % RegrasCalcada.valor(i), _vende_peca.bind(i), false, false, {"icone": "moedas"}))
	elif RegrasCalcada.casa(i) in ["arma", "seg"]:
		var mao: bool = i == p.na_mao()
		l.append(item("Já está na mão" if mao else "Pegar nesta", "", _pega.bind(i), mao, mao, {"icone": icone_peca(i)}))
	l.append(item("Voltar", "", aba("Peças"), false, false, {"icone": "fechar"}))
	_abre({"tipo": "folha", "titulo": i.n, "sub": "%s, nível %d" % [RegrasCalcada.raridade(i), int(i.nv)], "texto": t, "capitular": false, "itens": l, "volta": aba("Peças")})


func _veste(i: Dictionary) -> void:
	jogo.partida.veste(i)
	jogo.heroi.pega_arma()
	jogo.heroi.mede()
	AudioBusManager.diz("metal")
	SaveManager.grava()
	aba("Peças").call()


func _pega(_i: Dictionary) -> void:
	jogo.heroi.troca_arma()
	aba("Peças").call()


func _vende_peca(i: Dictionary) -> void:
	jogo.partida.vende(i)
	AudioBusManager.diz("moeda")
	SaveManager.grava()
	aba("Peças").call()


func _amuletos() -> void:
	var p := jogo.partida
	var l := []
	for id: String in p.amuletos:
		l.append(item(DadosCalcada.AMULETOS[id].nome, DadosCalcada.AMULETOS[id].frase, _usa_amuleto.bind(id), id in p.postos, false, {"icone": "amuleto", "valor": "posto" if id in p.postos else ""}))
	for i in DadosCalcada.AMULETOS.size() - p.amuletos.size():
		l.append(item("?", "Por achar", Callable(), false, true, {"icone": "cadeado"}))
	_abre({"tipo": "folha", "titulo": "Amuletos", "sub": "Usam-se dois ao mesmo tempo.", "texto": "", "itens": l, "volta": aba("Peças")})


func _usa_amuleto(id: String) -> void:
	var p := jogo.partida
	if id in p.postos:
		p.postos.erase(id)
	else:
		p.postos.append(id)
		if p.postos.size() > 2:
			p.postos.pop_front()
	var e := _escolha
	_amuletos()
	_escolha = e


# ---------- Talentos ----------

func _aba_talentos() -> Dictionary:
	var p := jogo.partida
	var l := []
	var ramos: Dictionary = RegrasCalcada.t("ramos")
	var todos: Dictionary = RegrasCalcada.t("talentos")
	for r: String in ramos:
		for id: String in todos:
			if todos[id].ramo != r:
				continue
			var tenho: bool = id in p.talentos
			var abre := RegrasCalcada.abre_talento(p.talentos, id)
			l.append(item(todos[id].nome, RegrasCalcada.diz_talento(id), _aprende_talento.bind(id), tenho, not tenho and not (abre and p.lumes > 0),
				{"icone": RAMO_ICONE[r] if tenho or abre else "cadeado", "valor": "aceso" if tenho else ramos[r][0] if abre else ""}))
	for id: String in p.licoes:
		var q: Dictionary = RegrasCalcada.t("licoes")[id]
		l.append(item(q.nome, RegrasCalcada.DIZ_AQUI.get(id, q.diz), Callable(), true, false, {"icone": "livro", "valor": "lição"}))
	return {"sub": "Tens %d por acender. Cada nível dá um." % p.lumes, "itens": l, "uma_coluna": true}


func _aprende_talento(id: String) -> void:
	jogo.partida.aprende_talento(id)
	jogo.heroi.mede()
	jogo.heroi.fsm.laco_firme = jogo.partida.sabe("v2")
	AudioBusManager.diz("magia")
	SaveManager.grava()
	_fica("Talentos")


# ---------- Na cidade: runas, loja e encomendas ----------

const CUSTO_RUNA := 40


func _grava_runa(m: MoradorCalcada) -> void:
	var p := jogo.partida
	var l := []
	for c: String in ["arma", "seg"]:
		var i: Dictionary = p.eq.get(c, {})
		for r in RegrasCalcada.RUNAS:
			if int(p.runas.get(r, 0)) > 0 and not i.is_empty() and i.get("e", "") != r:
				l.append(item("%s em %s" % [RegrasCalcada.t("runas")[r][0], i.n], "%s %d moedas." % [RegrasCalcada.t("runas")[r][1], CUSTO_RUNA], _poe_runa.bind(m, i, r), false, p.moedas < CUSTO_RUNA, {"icone": RUNA_ICONE[r]}))
	l.append(item("Fica para depois", "", jogo.painel.conversa.bind(m), false, false, {"icone": "sair"}))
	_abre(_quem_fala(m.ficha.nome).merged({"texto": "Uma runa pega-se ao ferro como a fome ao lobo. Em qual?" if l.size() > 1 else "Traz-me uma runa e eu gravo-a. Andam com elas os que têm nome e os senhores dos lugares.", "itens": l}))


func _poe_runa(m: MoradorCalcada, i: Dictionary, r: String) -> void:
	var p := jogo.partida
	p.ganha("moedas", -CUSTO_RUNA)
	p.runas[r] = int(p.runas[r]) - 1
	i.e = r
	jogo.heroi.pega_arma()
	_responde(m, "Pronto. Agora já não é só ferro.", "aparo")


## Que montada vem ao assobio e o que veste.
func _montada() -> void:
	var p := jogo.partida
	var l := []
	if p.mont.get("loba", false) or GameState.is_training_area:
		for q: String in ["cavalo", "loba"]:
			l.append(item("O cavalo" if q == "cavalo" else "Geada, a loba", "Corre mais tempo e carrega com mais peso." if q == "cavalo" else "Arranca depressa, vira curto e morde quem se chega.", _troca_montada.bind(q, int(p.mont.fato)), p.mont.quem == q, false, {"icone": "cavalo", "valor": "contigo" if p.mont.quem == q else ""}))
	for k in Montaria.BARDAS.size():
		var b := Montaria.BARDAS[k]
		var tem := _tem_barda(k)
		l.append(item(b.nome, b.diz if tem else "A ferreira faz: %d ferro e %d moedas." % [b.ferro, b.moedas], _troca_montada.bind(p.mont.quem, k), int(p.mont.fato) == k, not tem, {"icone": "couraca" if k else "cavalo", "valor": "vestida" if int(p.mont.fato) == k else ""}))
	_abre({"tipo": "folha", "titulo": "Montada", "sub": "Assobia para a chamar." if p.mont.get("loba", false) else "Dizem que há um uivo na neve, a nascente de Penhalta.", "texto": "", "itens": l, "volta": aba("Peças"), "uma_coluna": true})


func _tem_barda(k: int) -> bool:
	return k == 0 or GameState.is_training_area or (jogo.partida.mont.get("bardas", []) as Array).any(func(b: Variant) -> bool: return int(b) == k)


func _troca_montada(quem: String, fato: int) -> void:
	if jogo.heroi.estado == CombatFSM.E.RIDE and quem != jogo.partida.mont.quem:
		jogo.hud.nota("Desmonta para trocar de montada", "cavalo")
		return
	jogo.partida.mont.quem = quem
	jogo.partida.mont.fato = fato
	jogo.montaria.acerta()
	AudioBusManager.diz("moeda")
	SaveManager.grava()
	_montada()


## A ferreira veste a montada.
func _bardas(m: MoradorCalcada) -> void:
	var p := jogo.partida
	var l := []
	for k in range(1, 4):
		var b := Montaria.BARDAS[k]
		var tem := _tem_barda(k)
		l.append(item(b.nome, b.diz + ("" if tem else " %d ferro e %d moedas." % [b.ferro, b.moedas]), _compra_barda.bind(m, k), false, tem or p.ferro < int(b.ferro) or p.moedas < int(b.moedas), {"icone": "couraca", "valor": "é tua" if tem else ""}))
	l.append(item("Outra coisa", "", jogo.painel.conversa.bind(m), false, false, {"icone": "sair"}))
	_abre({"tipo": "folha", "titulo": "Bardas", "sub": "Tens %d ferro e %d moedas." % [p.ferro, p.moedas], "texto": "O que guarda a montada também lhe pesa.", "itens": l, "volta": jogo.painel.conversa.bind(m), "uma_coluna": true})


func _compra_barda(m: MoradorCalcada, k: int) -> void:
	var p := jogo.partida
	p.ganha("ferro", -int(Montaria.BARDAS[k].ferro))
	p.ganha("moedas", -int(Montaria.BARDAS[k].moedas))
	if not p.mont.has("bardas"):
		p.mont.bardas = []
	(p.mont.bardas as Array).append(k)
	p.mont.fato = k
	jogo.montaria.acerta()
	SaveManager.grava()
	_responde(m, "Fica-lhe bem. E ouve-se ao longe, que também conta.", "aparo")


## Três peças por dia, sempre as mesmas até à manhã seguinte.
func _loja_pecas(m: MoradorCalcada) -> void:
	var p := jogo.partida
	if int(p.venda.get("dia", -1)) != p.dia:
		p.venda = {"dia": p.dia, "l": [RegrasCalcada.gera(p, mini(1 + p.dia / 2, 6), {"min": 1}), RegrasCalcada.gera(p, mini(1 + p.dia / 2, 6)), RegrasCalcada.gera(p, mini(2 + p.dia / 2, 6), {"min": 1, "casa": "seg"})]}
	var l := []
	for i: Dictionary in p.venda.l:
		var c := RegrasCalcada.valor(i) * 3
		var q := _linha_peca(i, _compra_peca.bind(m, i, c), false, "%d" % c)
		q.apagado = p.moedas < c
		l.append(q)
	l.append(item("Mais nada", "", jogo.painel.conversa.bind(m), false, false, {"icone": "sair"}))
	_abre({"tipo": "folha", "titulo": "Peças à venda", "sub": "Tens %d moedas. Amanhã há outras." % p.moedas, "texto": "", "itens": l, "volta": jogo.painel.conversa.bind(m), "uma_coluna": true})


func _compra_peca(m: MoradorCalcada, i: Dictionary, c: int) -> void:
	jogo.partida.ganha("moedas", -c)
	(jogo.partida.venda.l as Array).erase(i)
	jogo.partida.guarda(i)
	AudioBusManager.diz("moeda")
	SaveManager.grava()
	_loja_pecas(m)


func _encomendas(m: MoradorCalcada) -> void:
	var p := jogo.partida
	var l := []
	var todas: Dictionary = RegrasCalcada.t("encomendas")
	for id: String in todas:
		var e: Dictionary = todas[id]
		if not p.encomendas.has(id):
			l.append(item(e.t, RegrasCalcada.DIZ_AQUI.get(id, e.d), _aceita_encomenda.bind(m, id), false, false, {"icone": "folha", "valor": "aceitar"}))
		elif not p.encomendas[id].get("paga", false):
			var n := p.encomenda_n(id)
			var feita := n >= int(e.n)
			l.push_front(item(e.t, RegrasCalcada.DIZ_AQUI.get(id, e.d), _paga_encomenda.bind(m, id), feita, not feita, {"icone": "visto" if feita else "folha", "valor": "receber" if feita else "%d de %d" % [n, int(e.n)]}))
	l.append(item("Voltar", "", jogo.painel.conversa.bind(m), false, false, {"icone": "sair"}))
	_abre({"tipo": "folha", "titulo": "Encomendas", "sub": "Podem levar-se todas ao mesmo tempo.", "texto": "", "itens": l, "volta": jogo.painel.conversa.bind(m)})


func _aceita_encomenda(m: MoradorCalcada, id: String) -> void:
	var c: String = RegrasCalcada.t("encomendas")[id].conta
	jogo.partida.encomendas[id] = {"de": int(jogo.partida.contas.get(c, 0))}
	SaveManager.grava()
	_encomendas(m)


func _paga_encomenda(m: MoradorCalcada, id: String) -> void:
	var p := jogo.partida
	var e: Dictionary = RegrasCalcada.t("encomendas")[id]
	p.encomendas[id].paga = true
	p.ganha("xp", int(e.xp))
	for q: String in e.ganha:
		p.ganha("moedas" if q == "ouro" else q, int(e.ganha[q]))
	var casa: String = e.item.get("s", "")
	var o := {"min": int(e.item.min)}
	if casa != "":
		o.casa = "seg" if casa == "arma" else casa
	var i := RegrasCalcada.gera(p, clampi(1 + p.dia / 2, 1, 6), o)
	p.guarda(i)
	_responde(m, "O combinado é o combinado. E toma isto também: %s. Fica-te melhor do que na prateleira." % i.n)


# ---------- Diário ----------

func _aba_diario() -> Dictionary:
	var p := jogo.partida
	var l := []
	var c := jogo.cronicas
	for id: String in c.todas():
		var q: Dictionary = c.estado(id)
		if q.estado == "escondida":
			continue
		l.append(item(q.nome, q.frase, _segue.bind(id), p.cron.segue == id, q.estado in ["feita", "fechada"], {"icone": "visto" if q.estado == "feita" else "livro", "valor": "feita" if q.estado == "feita" else "no mapa" if p.cron.segue == id else ""}))
	for q: Dictionary in RegrasCalcada.t("colegios"):
		var id: String = q.k
		if id in p.licoes:
			l.append(item(q.nome, "Lição aprendida: " + String(RegrasCalcada.t("licoes")[id].nome), Callable(), false, true, {"icone": "visto"}))
		elif p.viu("col_" + id):
			l.append(item(q.nome, q.sub, _segue.bind("col_" + id), p.cron.segue == "col_" + id, false, {"icone": "roda", "valor": "prova"}))
	for id: String in RegrasCalcada.t("fundos"):
		if id in p.fundos:
			l.append(item(RegrasCalcada.t("fundos")[id].nome, "Vencida.", Callable(), false, true, {"icone": "visto"}))
		elif id in p.bocas:
			l.append(item(RegrasCalcada.t("fundos")[id].nome, "Por descer.", _segue.bind("boca_" + id), p.cron.segue == "boca_" + id, false, {"icone": "gruta"}))
	for id: String in p.encomendas:
		if not p.encomendas[id].get("paga", false):
			var e: Dictionary = RegrasCalcada.t("encomendas")[id]
			l.append(item(e.t, RegrasCalcada.DIZ_AQUI.get(id, e.d), Callable(), false, false, {"icone": "folha", "valor": "%d de %d" % [p.encomenda_n(id), int(e.n)]}))
	return {"sub": "Escolhe uma história para a seguir no mapa.", "itens": l, "uma_coluna": true}


func _segue(id: String) -> void:
	jogo.partida.cron.segue = "" if jogo.partida.cron.segue == id else id
	_fica("Diário")
