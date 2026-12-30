class_name PainelCalcada
extends TracoCalcada
## Tudo o que se lê com o jogo parado: início, escolha, conversa, livro da manhã, mapa, pausa e fim.
## Cada página é um dicionário {tipo, titulo, sub, texto, itens, volta}; cada item, {nome, frase, faz, marca, apagado}.
## tipos: "lado" (deixa ver a cena), "folha" (no meio), "fala" (em baixo), "mapa".

const ABAS: Array[String] = ["Herói", "Poderes", "Amuletos", "Cidade", "Opções"]
const POSES := {"brites": "bracos_cruzados", "fernao": "parado", "mecia": "guarda", "gaspar": "parado"}

var com: MoradorCalcada

var _pag := {}
var _alvos: Array[Array] = [] # [Rect2, Callable]
var _escolha := 0
var _rola := 0.0
var _rola_max := 0.0
var _letras := 0.0
var _idade := 0.0
var _carga := ["", 0.0]
var _aba := 0
var _dedo := Vector2.INF
var _dedo_y := 0.0
var _arrasto := 0.0
var _obras: Array = []
var _lugar := ""


func prepara(j: JogoCalcada) -> void:
	prende(j)


func carrega(texto: String, quanto: float) -> void:
	_carga = [texto, quanto]
	queue_redraw()


func aberto() -> bool:
	return not _pag.is_empty() or _carga[0] != ""


## O painel cobre o ecrã todo: o HUD escusa de se desenhar.
func tapa() -> bool:
	return _pag.get("tipo", "") in ["folha", "mapa", "lado", "comandos"]


func _abre(p: Dictionary, som := "vira") -> void:
	_pag = p
	_escolha = 0
	for i in (p.get("itens", []) as Array).size():
		if p.itens[i].get("marca", false):
			_escolha = i
	_rola = 0.0
	_letras = 0.0
	_idade = 0.0
	jogo.a_correr = false
	if som != "":
		AudioBusManager.diz(som)
	queue_redraw()


func fecha() -> void:
	_pag = {}
	if com:
		com.fala(false)
		com = null
	queue_redraw()


func _retoma() -> void:
	fecha()
	jogo.a_correr = true


func item(nome: String, frase := "", faz := Callable(), marca := false, apagado := false) -> Dictionary:
	return {"nome": nome, "frase": frase, "faz": faz, "marca": marca, "apagado": apagado}


func _filma(de: Vector3, olha: Vector3, fov: float) -> void:
	jogo.camara.set_process(false)
	jogo.camara.lente.fov = fov
	jogo.camara.lente.look_at_from_position(de, olha)


# ---------- Início ----------

func inicio() -> void:
	_carga[0] = ""
	jogo.hud.liga(false)
	jogo.mundo.atmosfera.muda(1, 0.0)
	jogo.mundo.chove(0.0)
	AudioBusManager.musica("tarde")
	for i in jogo.mundo.fogos.size():
		(jogo.mundo.fogos[i] as FogoCalcada).acende(i < 3)
	_filma(Vector3(5.5, 1.6, 197), Vector3(-9, 7.5, 120) if not de_pe() else Vector3(-0.5, 5, 120), 52.0 if not de_pe() else 62.0)
	var l := []
	var p := SaveManager.le()
	if p and not p.acabou:
		l.append(item("Continuar", "%s, dia %d, %d pessoas" % [DadosCalcada.HEROIS[p.heroi].nome, p.dia, p.gente], jogo.comeca.bind(p)))
	l.append(item("Nova vigília", "Sete dias e sete noites.", _nova if not (p and not p.acabou) else _confirma_nova))
	l.append(item("Ensaio", "Poderes, armas e chefes. Não toca na partida.", _heroi.bind(true)))
	l.append(item("Opções", "Imagem, som e controle.", _opcoes.bind(inicio)))
	_abre({"tipo": "lado", "titulo": "A Calçada dos Afogados", "sub": "Enquanto houver lume, há cidade.", "itens": l, "grande": true}, "")


func _confirma_nova() -> void:
	_abre({"tipo": "folha", "titulo": "Começar de novo?", "texto": "A vigília guardada será substituída assim que a nova começar.", "itens": [item("Voltar", "", inicio), item("Começar de novo", "", _nova)], "volta": inicio})


func _nova() -> void:
	_heroi(false)


func _heroi(ensaio: bool, qual := 0) -> void:
	var ids := DadosCalcada.HEROIS.keys()
	var id: String = ids[posmod(qual, ids.size())]
	var d: Dictionary = DadosCalcada.HEROIS[id]
	jogo.mundo.atmosfera.muda(0, 0.0)
	jogo.partida.heroi = id
	if jogo.heroi.quem != id or jogo.heroi.figura == null:
		jogo.heroi.veste(id)
	jogo.poe_heroi(Vector3(JogoCalcada.ALTAR.x, 0, JogoCalcada.ALTAR.y), 0.35)
	var h := jogo.heroi.global_position
	if de_pe():
		_filma(h + Vector3(-0.55, 1.05, -4.7), h + Vector3(0, 0.35, 0), 50.0)
	else:
		_filma(h + Vector3(-0.35, 1.45, -3.5), h + Vector3(0.95, 1.0, 0), 46.0)
	var l := []
	for i in ids.size():
		var q: Dictionary = DadosCalcada.HEROIS[ids[i]]
		l.append(item(q.nome, q.arma, _heroi.bind(ensaio, i), i == posmod(qual, ids.size())))
	l.append(item("Escolher %s" % d.nome, "", (_ensaio.bind(id) if ensaio else _dificuldade.bind(id))))
	_abre({"tipo": "lado", "titulo": d.nome, "sub": d.frase, "texto": "%s\nVida %d   Fôlego %d" % [d.manha, d.vida, d.folego], "itens": l, "volta": inicio, "heroi": true})
	_escolha = posmod(qual, ids.size())
	jogo.heroi.figura.faz(POSES[id], {"entra": 0.2})


func _dificuldade(id: String) -> void:
	var l := []
	for i in DadosCalcada.DIFICULDADES.size():
		l.append(item(DadosCalcada.DIFICULDADES[i].nome, DadosCalcada.DIFICULDADES[i].frase, _comeca.bind(id, i), i == 1))
	_abre({"tipo": "lado", "titulo": "Quão dura?", "sub": "Pode mudar-se depois, nas Opções.", "itens": l, "volta": _heroi.bind(false, DadosCalcada.HEROIS.keys().find(id))})


func _comeca(id: String, dif: int) -> void:
	var p := Partida.new()
	p.heroi = id
	p.dificuldade = dif
	_abre({"tipo": "folha", "titulo": "A Portagem", "texto": "Há sete noites por ano em que o mar sobe a calçada e traz os seus mortos pela mão.\n\nCinco fogos seguram-nos à distância. O último sentinela apagou-se com eles, há três dias.\n\nTens vinte pessoas atrás do portão. De dia, procura turfa, ferro e gente. Ao entardecer, acende os fogos. De noite, não durmas.\n\nChega à última manhã com %d." % DadosCalcada.GENTE_VITORIA, "itens": [item("Começar", "", _vai.bind(p))]})


func _vai(p: Partida) -> void:
	_deixa_a_cena()
	jogo.comeca(p)


## A câmera e o corpo saem da pose do menu.
func _deixa_a_cena() -> void:
	jogo.camara.set_process(true)
	jogo.heroi.figura.solta_acao()


func _ensaio(id: String) -> void:
	var p := Partida.new()
	p.heroi = id
	p.turfa = 99
	p.poderes = range(DadosCalcada.PODERES.size())
	p.amuletos = DadosCalcada.AMULETOS.keys()
	p.fogueiras = LugaresCalcada.LISTA.filter(func(l: Dictionary) -> bool: return l.has("fogueira")).map(func(l: Dictionary) -> String: return l.id)
	_deixa_a_cena()
	jogo.ensaia(p)


# ---------- Conversa ----------

func conversa(m: MoradorCalcada) -> void:
	com = m
	m.fala(true)
	jogo.heroi.mover = Vector2.ZERO
	_fala(m, (jogo.partida.dia - 1) % m.ficha.falas.size())


func _fala(m: MoradorCalcada, i: int) -> void:
	var l := []
	var p := jogo.partida
	match m.ficha.servico:
		"forja":
			var c := p.preco_arma()
			if p.arma >= 5:
				l.append(item("A arma já não sobe mais", "", Callable(), false, true))
			else:
				l.append(item("Melhorar a arma para +%d" % (p.arma + 1), "%d ferro e %d moedas. Mais 12%% de dano." % [c.ferro, c.moedas], _forja.bind(m), false, p.ferro < int(c.ferro) or p.moedas < int(c.moedas)))
		"loja":
			l.append(item("Comprar 2 turfas", "12 moedas (tens %d)" % p.moedas, _compra.bind(m, 12, "turfa", 2), false, p.moedas < 12))
			l.append(item("Encher o frasco", "8 moedas", _compra.bind(m, 8, "frasco", 1), false, p.moedas < 8 or jogo.heroi.frascos >= p.frascos_max()))
			l.append(item("Vender 1 ferro", "9 moedas (tens %d)" % p.ferro, _compra.bind(m, -9, "ferro", -1), false, p.ferro < 1))
		"portao":
			var falta := p.portao_max() - p.portao
			l.append(item("Remendar o portão", "2 ferro. Aguenta %d de %d." % [int(p.portao), int(p.portao_max())], _remenda.bind(m), false, p.ferro < 2 or falta < 1.0))
			if p.fase == "dia" and not GameState.is_training_area:
				l.append(item("Esperar pelo entardecer", "Passa o resto do dia.", _espera))
		"recado":
			if p.recado.get("feito", false) and not p.recado.get("pago", false):
				l.append(item("Entregar o recado", "", _paga.bind(m)))
			elif p.recado.is_empty() and not GameState.is_training_area:
				var r := DadosCalcada.RECADOS[p.feitos % DadosCalcada.RECADOS.size()]
				l.append(item("Aceitar: " + r.texto, "%d moedas" % int(r.moedas), _aceita_recado.bind(m)))
			elif not p.recado.is_empty() and not p.recado.get("pago", false):
				var r := DadosCalcada.RECADOS[int(p.recado.i)]
				l.append(item("%s (%d/%d)" % [r.texto, int(p.recado.n), int(r.n)], "", Callable(), false, true))
		"livro":
			l.append(item("O Livro Afogado", "%d de %d folhas" % [p.folhas.size(), LugaresCalcada.FOLHAS.size()], _livro_afogado.bind(conversa.bind(m))))
			l.append(item("Receber a bênção", "Enche vida e frasco", _bencao.bind(m)))
	if m.ficha.falas.size() > 1:
		l.append(item("E que mais?", "", _fala.bind(m, (i + 1) % m.ficha.falas.size())))
	l.append(item("Até logo", "", _retoma))
	_abre({"tipo": "fala", "titulo": m.ficha.nome, "texto": m.ficha.falas[i], "itens": l, "volta": _retoma}, "")


func _responde(m: MoradorCalcada, texto: String, som := "moeda") -> void:
	SaveManager.grava()
	_abre({"tipo": "fala", "titulo": m.ficha.nome, "texto": texto, "itens": [item("Mais alguma coisa", "", conversa.bind(m)), item("Até logo", "", _retoma)], "volta": _retoma}, som)


func _forja(m: MoradorCalcada) -> void:
	var c := jogo.partida.preco_arma()
	jogo.partida.ganha("ferro", -int(c.ferro))
	jogo.partida.ganha("moedas", -int(c.moedas))
	jogo.partida.arma += 1
	_responde(m, "Aí está: +%d. Agora vê se não a perdes no lodo." % jogo.partida.arma, "aparo")


func _compra(m: MoradorCalcada, custo: int, qual: String, n: int) -> void:
	if custo > 0:
		jogo.partida.moedas -= custo
	else:
		jogo.partida.ganha("moedas", -custo)
	if qual == "frasco":
		jogo.heroi.frascos = jogo.partida.frascos_max()
	else:
		jogo.partida.ganha(qual, n)
	SaveManager.grava()
	AudioBusManager.diz("moeda")
	_fala(m, 1)


func _remenda(m: MoradorCalcada) -> void:
	jogo.partida.ganha("ferro", -2)
	jogo.partida.portao = minf(jogo.partida.portao + 90.0, jogo.partida.portao_max())
	_responde(m, "Fica torta, mas fica. Aguenta %d." % int(jogo.partida.portao), "metal")


func _espera() -> void:
	fecha()
	await jogo.muda_para(Vector3(0, 0, 131), PI)
	jogo.vigilia.entardece()


func _aceita_recado(m: MoradorCalcada) -> void:
	jogo.partida.recado = {"i": jogo.partida.feitos % DadosCalcada.RECADOS.size(), "n": 0, "feito": false}
	_responde(m, "Obrigada. Eu fico aqui, a contar os que voltam.", "folha")


func _paga(m: MoradorCalcada) -> void:
	var r := DadosCalcada.RECADOS[int(jogo.partida.recado.i)]
	if r.tipo == "ferro":
		jogo.partida.ganha("ferro", -mini(int(r.n), jogo.partida.ferro))
	jogo.partida.recado.pago = true
	jogo.partida.feitos += 1
	jogo.partida.ganha("moedas", int(r.moedas))
	jogo.partida.ganha("xp", int(r.xp))
	_responde(m, "Fizeste mesmo. Toma, é o combinado. Amanhã há mais.")


func _bencao(m: MoradorCalcada) -> void:
	jogo.heroi.cura_tudo()
	_responde(m, "Que o lume te reconheça.", "cura")


func caravana(m: MoradorCalcada) -> void:
	com = m
	m.fala(true)
	var c := DadosCalcada.CARAVANAS[int(jogo.partida.caravana.i)]
	_abre({"tipo": "fala", "titulo": c.nome, "texto": c.fala, "itens": [item("Olhar com atenção", "Há sempre um pormenor.", _repara.bind(m, c)), item("Deixar entrar", "+%d pessoas" % int(c.gente), _decide.bind(true)), item("Recusar", "", _decide.bind(false))], "volta": _retoma}, "")


func _repara(_m: MoradorCalcada, c: Dictionary) -> void:
	_abre({"tipo": "fala", "titulo": c.nome, "texto": c.pista, "itens": [item("Deixar entrar", "+%d pessoas" % int(c.gente), _decide.bind(true)), item("Recusar", "", _decide.bind(false))], "volta": _retoma}, "folha")


func _decide(sim: bool) -> void:
	com = null
	_pag = {}
	jogo.resolve_caravana(sim)
	jogo.a_correr = true
	jogo.hud.titulo("Entraram" if sim else "Ficaram de fora", "De manhã saberás se fizeste bem.")


# ---------- Folhas ----------

func folha(i: int) -> void:
	var f := LugaresCalcada.FOLHAS[i]
	_abre({"tipo": "folha", "titulo": f[2], "sub": "Livro Afogado, %d de %d" % [jogo.partida.folhas.size(), LugaresCalcada.FOLHAS.size()], "texto": f[3], "itens": [item("Guardar a folha", "", _retoma)], "volta": _retoma}, "")


func _livro_afogado(volta: Callable) -> void:
	var t := ""
	var l := jogo.partida.folhas.duplicate()
	l.sort()
	for i: int in l:
		t += "%s\n%s\n\n" % [LugaresCalcada.FOLHAS[i][2], LugaresCalcada.FOLHAS[i][3]]
	_abre({"tipo": "folha", "titulo": "Livro Afogado", "texto": t if t != "" else "Ainda não encontraste nenhuma folha. Estão em estantes, junto aos lugares do mapa.", "itens": [item("Fechar", "", volta)], "volta": volta})


func livro(linhas: Array) -> void:
	_obras = jogo.vigilia.obras_a_escolher()
	var l := []
	for o: Dictionary in _obras:
		l.append(item(o.nome, o.frase, _escolhe_obra.bind(o.id)))
	if l.is_empty():
		l.append(item("Seguir", "", _escolhe_obra.bind("")))
	_abre({"tipo": "folha", "titulo": "Livro da manhã", "sub": "Noite %d de %d. %d pessoas." % [jogo.partida.dia, DadosCalcada.DIAS, jogo.partida.gente], "texto": "\n".join(linhas) + ("\n\nA cidade tem braços para uma obra:" if not _obras.is_empty() else ""), "itens": l})


func _escolhe_obra(id: String) -> void:
	fecha()
	jogo.vigilia.novo_dia(id)
	jogo.a_correr = true


func final(qual: String) -> void:
	var f: Array = DadosCalcada.FINAIS[qual]
	var t: String = f[1] % jogo.partida.gente if "%d" in f[1] else f[1]
	t += "\n\nDia %d. %d afogados calados. %d de 3 badalos. %d de %d folhas." % [jogo.partida.dia, jogo.partida.abatidos, jogo.partida.badalos.size(), jogo.partida.folhas.size(), LugaresCalcada.FOLHAS.size()]
	await get_tree().create_timer(1.6, true, false, true).timeout
	_abre({"tipo": "folha", "titulo": f[0], "texto": t, "itens": [item("Voltar ao início", "", _ao_inicio)]}, "sino")


func _ao_inicio() -> void:
	if not GameState.is_training_area and not jogo.partida.acabou:
		SaveManager.grava()
	jogo.mestre.recolhe_tudo()
	GameState.larga()
	jogo.heroi.cura_tudo()
	jogo.poe_heroi(Vector3(JogoCalcada.ALTAR.x, 0, JogoCalcada.ALTAR.y), 0.0)
	inicio()


# ---------- Fogueira e mapa ----------

func fogueira(id: String) -> void:
	_abre({"tipo": "fala", "titulo": "Fogueira de vigia", "texto": "Vida, frasco e aprumo cheios. A partida ficou guardada.", "itens": [item("Viajar", "Para outra fogueira acesa", mapa.bind(id)), item("Gastar pontos", "%d por gastar" % jogo.partida.pontos, _pausa_em.bind(0)), item("Levantar", "", _retoma)], "volta": _retoma}, "")


func mapa(_de := "") -> void:
	_lugar = jogo.partida.onde
	_abre({"tipo": "mapa", "titulo": "", "itens": [], "volta": _retoma})


func _quadro_mapa() -> Rect2:
	var l := minf(margem.size.y - 6.0, margem.size.x) if not de_pe() else margem.size.x
	var r := Rect2(margem.position + Vector2(0, 3), Vector2(l, l))
	if de_pe():
		r.position.y = margem.position.y + 70
	return r


func _desenha_mapa() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.018, 0.018, 0.97))
	var r := _quadro_mapa()
	draw_texture_rect(MAPA, r, false)
	draw_rect(r, Color(0.16, 0.10, 0.06), false, 3.0)
	var no := func(q: Vector2) -> Vector2: return r.position + (q / TerrainGenerator.LADO + Vector2(0.5, 0.5)) * r.size
	_alvos.clear()
	var tinta := Color(0.17, 0.10, 0.06)
	for l in LugaresCalcada.LISTA:
		var c: Vector2 = no.call(l.fogueira if l.has("fogueira") else l.em)
		var acesa: bool = l.id in jogo.partida.fogueiras
		if l.id == _lugar:
			draw_circle(c, 15, Color(0.7, 0.2, 0.08, 0.28))
		losango(c, 8.0, tinta)
		losango(c, 5.6, BRASA if acesa else Color(0.72, 0.64, 0.50) if l.has("fogueira") else tinta)
		var senhor: bool = l.has("senhor") and l.senhor[0] not in jogo.partida.badalos
		if senhor:
			losango(c + Vector2(0, -15), 5.0, Color(0.55, 0.08, 0.05))
		_alvos.append([Rect2(c - Vector2(24, 24), Vector2(48, 48)), _escolhe_lugar.bind(l.id)])
		var t := cabe(TITULO, l.nome, 21, 170)
		escreve(TITULO, l.nome, c + Vector2(0, 26), t, tinta, 1, false)
	var h := jogo.heroi.global_position
	var eu: Vector2 = no.call(Vector2(h.x, h.z))
	var a := -jogo.heroi.rotation.y
	draw_colored_polygon(PackedVector2Array([eu + Vector2(0, -13).rotated(a), eu + Vector2(8, 9).rotated(a), eu + Vector2(0, 4).rotated(a), eu + Vector2(-8, 9).rotated(a)]), Color(0.62, 0.09, 0.05))
	# ao lado (ou por baixo): o lugar escolhido
	var q := Rect2(Vector2(r.end.x + 26, margem.position.y + 20), Vector2(margem.end.x - r.end.x - 40, margem.size.y - 30))
	if de_pe():
		q = Rect2(Vector2(margem.position.x + 10, r.end.y + 30), Vector2(margem.size.x - 20, margem.end.y - r.end.y - 40))
	var l := jogo._lugar(_lugar)
	if not l.is_empty():
		escreve(TITULO, l.nome, q.position + Vector2(0, 34), cabe(TITULO, l.nome, 38, q.size.x), OSSO)
		var y := q.position.y + 50
		y += paragrafo(l.frase, Vector2(q.position.x, y), q.size.x, 20, Color(OSSO, 0.8)) + 10
		if l.has("senhor"):
			y += paragrafo("O badalo já está na Sé." if l.senhor[0] in jogo.partida.badalos else "Um senhor guarda aqui um badalo da Sé.", Vector2(q.position.x, y), q.size.x, 18, Color(BRASA, 0.95)) + 6
		var arcas := jogo.mundo.arcas.filter(func(x: ArcaCalcada) -> bool: return x.id.begins_with(_lugar + "_"))
		if not arcas.is_empty():
			y += paragrafo("Arcas abertas: %d de %d" % [arcas.filter(func(x: ArcaCalcada) -> bool: return x.aberta).size(), arcas.size()], Vector2(q.position.x, y), q.size.x, 18, Color(OSSO, 0.65)) + 6
		var texto := ""
		if l.has("fogueira"):
			texto = "Acende lá a fogueira para poderes viajar." if _lugar not in jogo.partida.fogueiras else "De noite não se viaja." if jogo.partida.fase == "noite" else ""
			if texto == "":
				_tecla(Rect2(q.position.x, y + 8, minf(q.size.x, 280), 52), "Viajar para aqui", jogo.viaja.bind(_lugar), true, "aceita")
		if texto != "":
			paragrafo(texto, Vector2(q.position.x, y), q.size.x, 18, Color(OSSO, 0.6))
	_tecla(Rect2(q.end.x - 150, q.end.y - 50, 150, 48), "Fechar", _retoma, false, "volta")


func _escolhe_lugar(id: String) -> void:
	_lugar = id
	AudioBusManager.diz("toque")


func _tecla(r: Rect2, t: String, faz: Callable, forte: bool, acao := "") -> void:
	draw_rect(r, Color(BRASA, 0.22) if forte else Color(OSSO, 0.07))
	draw_line(Vector2(r.position.x, r.end.y), r.end, Color(BRASA if forte else OSSO, 0.8), 1.6)
	var x := 0.0
	if acao != "" and InputRouter.fisico:
		var m := glifo(acao, Vector2(r.position.x + 28, r.get_center().y), 13)
		x = m
	escreve(FORTE, t, r.get_center() + Vector2(x, 7), 21, OSSO, 1, false)
	_alvos.append([r, faz])


# ---------- Pausa ----------

func pausa() -> void:
	_pausa_em(_aba)


func _pausa_em(a: int) -> void:
	_aba = posmod(a, ABAS.size())
	var p := jogo.partida
	var l := []
	var t := ""
	var sub := ""
	match ABAS[_aba]:
		"Herói":
			var d: Dictionary = DadosCalcada.HEROIS[p.heroi]
			sub = "%s, nível %d. %s +%d. Faltam %d de experiência." % [d.nome, p.nivel(), d.arma, p.arma, DadosCalcada.xp_de(p.nivel() + 1) - p.xp]
			t = d.manha + ("\nTens %d pontos para gastar." % p.pontos if p.pontos > 1 else "\nTens um ponto para gastar." if p.pontos == 1 else "")
			for q in DadosCalcada.ATRIBUTOS:
				l.append(item("%s %d" % [q.nome, int(p.atributos[q.id])], q.frase, _sobe_atributo.bind(q.id), false, p.pontos <= 0))
		"Poderes":
			sub = "Um losango azul é uma gema de fulgor. Enche-se ao lutar."
			for i in DadosCalcada.PODERES.size():
				var q := DadosCalcada.PODERES[i]
				var tem: bool = i in p.poderes
				l.append(item(jogo.nome_poder(i) if tem else "?", "%d gema%s" % [int(q.gemas), "" if int(q.gemas) == 1 else "s"] if tem else "Nível %d" % int(q.nivel) if q.has("nivel") else "Numa arca, longe daqui", _usa_poder.bind(i), i == p.poder, not tem))
		"Amuletos":
			sub = "Usam-se dois ao mesmo tempo."
			for id: String in p.amuletos:
				l.append(item(DadosCalcada.AMULETOS[id].nome, DadosCalcada.AMULETOS[id].frase, _usa_amuleto.bind(id), id in p.postos))
			if l.is_empty():
				t = "Ainda não tens nenhum. O Campo das Lanças e a Nau Santa Bárbara guardam os primeiros."
		"Cidade":
			sub = "%d pessoas. São precisas %d na última manhã." % [p.gente, DadosCalcada.GENTE_VITORIA]
			t = "Portão: %d de %d.   Badalos: %d de 3.\nTurfa %d, ferro %d, moedas %d." % [int(p.portao), int(p.portao_max()), p.badalos.size(), p.turfa, p.ferro, p.moedas]
			for o in DadosCalcada.OBRAS:
				if p.obra(o.id) > 0:
					l.append(item("%s %d/%d" % [o.nome, p.obra(o.id), int(o.max)], o.frase, Callable(), true, false))
			l.append(item("Livro Afogado", "%d de %d folhas" % [p.folhas.size(), LugaresCalcada.FOLHAS.size()], _livro_afogado.bind(_pausa_em.bind(3))))
		"Opções":
			_opcoes(_retoma)
			_pag.abas = true
			if GameState.is_training_area:
				_pag.itens.push_front(item("Chamar inimigos", "Só no ensaio", _chama_inimigos))
				_pag.itens.push_front(item("Mudar a hora", "Só no ensaio", _muda_hora))
				if GameState.tem_volta():
					_pag.itens.push_front(item("Voltar à campanha", "Tal como a deixaste", jogo.volta_do_ensaio))
			elif p.fase == GameState.DIA:
				_pag.itens.push_front(item("Ir ao ensaio", "Todos os poderes e chefes. A partida espera por ti.", _ensaio.bind(p.heroi)))
			_pag.itens.append(item("Sair para o início", "A partida fica guardada." if not GameState.is_training_area else "", _ao_inicio))
			return
	_abre({"tipo": "folha", "titulo": "", "sub": sub, "texto": t, "itens": l, "volta": _retoma, "abas": true})


func _sobe_atributo(id: String) -> void:
	jogo.partida.pontos -= 1
	jogo.partida.atributos[id] = int(jogo.partida.atributos[id]) + 1
	jogo.heroi.mede()
	SaveManager.grava()
	var e := _escolha
	_pausa_em(0)
	_escolha = e


func _usa_poder(i: int) -> void:
	jogo.partida.poder = i
	_retoma()
	jogo.hud.aviso(jogo.nome_poder(i))


func _usa_amuleto(id: String) -> void:
	var p := jogo.partida
	if id in p.postos:
		p.postos.erase(id)
	else:
		p.postos.append(id)
		if p.postos.size() > 2:
			p.postos.pop_front()
	var e := _escolha
	_pausa_em(2)
	_escolha = e


func _chama_inimigos() -> void:
	var l := []
	for f in jogo.mestre.fichas:
		l.append(item(f.nome, "Vida %d" % int(f.vida), _invoca.bind(f.quem)))
	l.append(item("Limpar todos", "", func() -> void:
		jogo.mestre.recolhe_tudo()
		_retoma()))
	_abre({"tipo": "folha", "titulo": "Chamar", "itens": l, "volta": _pausa_em.bind(4)})


func _invoca(quem: String) -> void:
	_retoma()
	jogo.invoca(quem)


func _muda_hora() -> void:
	var l := []
	var n: Array[String] = ["Dia", "Entardecer", "Noite", "Lua de sangue"]
	for i in 4:
		l.append(item(n[i], "", func() -> void:
			jogo.mundo.atmosfera.muda(i, 2.0)
			_retoma()))
	l.append(item("Chuva", "", func() -> void:
		jogo.mundo.chove(0.0 if jogo.mundo.chuva > 0.0 else 1.0)
		_retoma()))
	_abre({"tipo": "folha", "titulo": "A hora", "itens": l, "volta": _pausa_em.bind(4)})


func _opcoes(volta: Callable) -> void:
	var de_novo := func(f: Callable) -> Callable:
		return func() -> void:
			f.call()
			OpcoesCalcada.grava()
			jogo.aplica_opcoes()
			var e := _escolha
			var r := _rola
			if jogo.hud.visible:
				_pausa_em(4)
			else:
				_opcoes(volta)
			_escolha = e
			_rola = r
	var pc := func(v: float) -> String: return "%d%%" % int(round(v * 100.0))
	var som := func(nome: String, qual: String, frase: String) -> Dictionary:
		return item("%s: %s" % [nome, pc.call(OpcoesCalcada.volumes[qual])], frase, de_novo.call(func() -> void: OpcoesCalcada.volumes[qual] = snappedf(fmod(OpcoesCalcada.volumes[qual] + 0.1, 1.05), 0.1)))
	var l := [
		item("Gráficos: " + QualityProfiles.agora().nome, "Cinco perfis, de Mínima a Ultra", de_novo.call(func() -> void: OpcoesCalcada.perfil = (OpcoesCalcada.perfil + 1) % QualityProfiles.TABELA.size())),
		item("Ajustar sozinho: " + ("sim" if OpcoesCalcada.auto else "não"), "Baixa um perfil se ficar lento", de_novo.call(func() -> void: OpcoesCalcada.auto = not OpcoesCalcada.auto)),
		item("Botões: " + InputRouter.LAYOUTS[OpcoesCalcada.controle], "Desenho dos letreiros do controle", de_novo.call(func() -> void: InputRouter.escolhe_layout(OpcoesCalcada.controle + 1))),
		item("Comandos", "O que faz cada botão", _ajuda.bind(volta)),
		som.call("Volume geral", "geral", ""),
		som.call("Música", "musica", ""),
		som.call("Efeitos", "efeitos", "Golpes, passos e menus"),
		som.call("Ambiente", "ambiente", "Vento, mar, chuva e sinos"),
		item("Sensibilidade: " + pc.call(OpcoesCalcada.sensivel), "", de_novo.call(func() -> void: OpcoesCalcada.sensivel = 0.5 if OpcoesCalcada.sensivel > 1.75 else OpcoesCalcada.sensivel + 0.15)),
		item("Tremor da câmera: " + ("sim" if OpcoesCalcada.tremor else "não"), "", de_novo.call(func() -> void: OpcoesCalcada.tremor = not OpcoesCalcada.tremor)),
		item("Zona morta: " + pc.call(OpcoesCalcada.zona_morta), "Suba se o boneco andar sozinho", de_novo.call(func() -> void: OpcoesCalcada.zona_morta = 0.08 if OpcoesCalcada.zona_morta > 0.33 else OpcoesCalcada.zona_morta + 0.05)),
		item("Memória dos botões: %d ms" % int(round(OpcoesCalcada.memoria * 1000.0)), "Quanto tempo vale um comando dado cedo", de_novo.call(func() -> void: OpcoesCalcada.memoria = 0.16 if OpcoesCalcada.memoria > 0.45 else OpcoesCalcada.memoria + 0.08)),
		item("Mostrar fluidez: " + ("sim" if OpcoesCalcada.fluidez else "não"), "Quadros por segundo no canto", de_novo.call(func() -> void: OpcoesCalcada.fluidez = not OpcoesCalcada.fluidez)),
	]
	if jogo.hud.visible:
		l.append(item("Dificuldade: " + DadosCalcada.DIFICULDADES[jogo.partida.dificuldade].nome, DadosCalcada.DIFICULDADES[jogo.partida.dificuldade].frase, de_novo.call(func() -> void: jogo.partida.dificuldade = (jogo.partida.dificuldade + 1) % 3)))
	if not GameState.is_training_area:
		l.append(item("Copiar partida", "Para colar noutro aparelho", _copia_partida))
	if not jogo.hud.visible:
		l.append(item("Colar partida", "Põe aqui a que copiaste", _pergunta_colar.bind(volta)))
	_abre({"tipo": "folha", "titulo": "Opções", "sub": "", "itens": l, "volta": volta}, "")


func _copia_partida() -> void:
	var t := SaveManager.exporta()
	if t != "":
		DisplayServer.clipboard_set(t)
	_recado_opcoes("Partida copiada" if t != "" else "Não há partida para copiar")


func _pergunta_colar(volta: Callable) -> void:
	if not SaveManager.existe():
		_cola_partida(volta)
		return
	_abre({"tipo": "folha", "titulo": "Colar partida?", "texto": "A que está neste aparelho será substituída pela que copiaste.", "itens": [item("Voltar", "", _opcoes.bind(volta)), item("Colar", "", _cola_partida.bind(volta))], "volta": _opcoes.bind(volta)})


func _cola_partida(volta: Callable) -> void:
	var m := SaveManager.importa(DisplayServer.clipboard_get())
	if m == "":
		inicio()
	else:
		_opcoes(volta)
	_recado_opcoes("Partida colada" if m == "" else m)


## Uma linha de resposta por baixo do título da página, sem abrir outra.
func _recado_opcoes(t: String) -> void:
	_pag.sub = t
	AudioBusManager.diz("folha")


const AJUDA: Array[Array] = [["golpe", "Golpe. Três seguidos fazem a série"], ["pesado", "Pesado. A correr, investida"], ["esquiva", "Esquiva. Atravessa golpes"], ["salto", "Salto"], ["defesa", "Defesa. No instante certo, apara"], ["poder", "Lançar o poder"], ["troca", "Trocar de poder"], ["frasco", "Beber o frasco"], ["usar", "Falar, abrir, acender"], ["mira", "Prender a mira"], ["correr", "Correr a sério"], ["mapa", "Mapa"]]


## Página dos comandos: o desenho dos botões troca ali mesmo, sem sair.
func _ajuda(volta: Callable) -> void:
	var l := []
	for i in InputRouter.LAYOUTS.size():
		l.append(item(InputRouter.LAYOUTS[i], "", func() -> void:
			InputRouter.escolhe_layout(i)
			_ajuda(volta), i == OpcoesCalcada.controle))
	l.append(item("Voltar", "", _opcoes.bind(volta) if not jogo.hud.visible else _pausa_em.bind(4)))
	var e := _escolha
	var ja: bool = _pag.get("tipo", "") == "comandos"
	_abre({"tipo": "comandos", "titulo": "Comandos", "itens": l, "volta": l[-1].faz}, "")
	if ja:
		_escolha = e


func _desenha_ajuda() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.012, 0.72))
	var pe := de_pe()
	var r := margem if pe else Rect2(margem.position + Vector2(maxf((margem.size.x - 1080.0) * 0.5, 0.0), 0), Vector2(minf(margem.size.x, 1080.0), margem.size.y))
	quadro(r)
	escreve(TITULO, "Comandos", r.position + Vector2(28, 46), 40, OSSO)
	var l: Array = _pag.itens
	var x := 20.0
	var y := r.position.y + 62
	for i in l.size():
		var w := FORTE.get_string_size(l[i].nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 62.0
		if x + w > r.size.x - 14:
			x = 20.0
			y += 52
		_linha(Rect2(r.position.x + x, y, w - 6, 46), i, l[i])
		x += w
	y += 64
	draw_line(Vector2(r.position.x + 20, y - 4), Vector2(r.end.x - 20, y - 4), Color(OSSO, 0.16), 1.0)
	# com um desenho escolhido mostra-se esse; em Automático, o que está ligado (ou o teclado)
	var marca := OpcoesCalcada.controle if OpcoesCalcada.controle > 0 else InputRouter.marca()
	var c := 1 if pe else 2
	var alto := minf((r.end.y - y - 48) / ceilf(float(AJUDA.size()) / c), 58.0)
	var cw := (r.size.x - 56) / c
	for i in AJUDA.size():
		var o := Vector2(r.position.x + 58 + (i % c) * cw, y + (float(i / c) + 0.5) * alto)
		glifo(AJUDA[i][0], o, minf(15.0, alto * 0.38), marca)
		escreve(TEXTO, AJUDA[i][1], o + Vector2(44, 7), cabe(TEXTO, AJUDA[i][1], 20, cw - 90), OSSO, 0, false)
	var t := "No toque: a esquerda anda (até ao fim, corre), a direita olha. O brilho em cruz na cara do inimigo avisa a pancada."
	escreve(TEXTO, t, Vector2(r.position.x + 28, r.end.y - 18), cabe(TEXTO, t, 18, r.size.x - 56), Color(OSSO, 0.6), 0, false)


# ---------- Entrada ----------

func _input(e: InputEvent) -> void:
	if _pag.is_empty():
		return
	if e is InputEventScreenTouch:
		var p: Vector2 = e.position * (size / get_viewport().get_visible_rect().size)
		if e.pressed:
			_dedo = p
			_dedo_y = _rola
			_arrasto = 0.0
		elif _dedo != Vector2.INF:
			_dedo = Vector2.INF
			if _arrasto < 14.0:
				_toca(p)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenDrag:
		_arrasto += absf(e.relative.y) + absf(e.relative.x)
		_rola = clampf(_rola - e.relative.y, 0.0, _rola_max)
		return
	InputRouter.escuta_marca(e)
	var o := InputRouter.no_menu(e)
	if o == "":
		return
	get_viewport().set_input_as_handled()
	var l: Array = _pag.get("itens", [])
	match o:
		"sobe", "desce", "esq", "dir":
			if _pag.tipo == "mapa":
				_vizinho({"sobe": Vector2(0, -1), "desce": Vector2(0, 1), "esq": Vector2(-1, 0), "dir": Vector2(1, 0)}[o])
			elif not l.is_empty():
				_escolha = posmod(_escolha + (-1 if o in ["sobe", "esq"] else 1), l.size())
				if _pag.has("heroi") and _escolha < 4:
					(l[_escolha].faz as Callable).call()
			AudioBusManager.diz("toque")
		"aceita":
			if _pag.tipo == "mapa":
				if _lugar in jogo.partida.fogueiras:
					jogo.viaja(_lugar)
			elif _pag.tipo == "fala" and _letras < String(_pag.texto).length():
				_letras = 9999.0
			elif not l.is_empty():
				_faz(_escolha if not (_pag.has("heroi") and _escolha < 4) else 4)
		"volta":
			if _pag.get("volta", Callable()).is_valid():
				(_pag.volta as Callable).call()
		"aba-", "aba+":
			if _pag.get("abas", false):
				_pausa_em(_aba + (1 if o == "aba+" else -1))


func _vizinho(dir: Vector2) -> void:
	var eu := jogo._lugar(_lugar)
	var melhor := ""
	var nota := INF
	for l in LugaresCalcada.LISTA:
		var d: Vector2 = l.em - eu.get("em", Vector2.ZERO)
		if l.id != _lugar and d.normalized().dot(dir) > 0.45 and d.length() / d.normalized().dot(dir) < nota:
			nota = d.length() / d.normalized().dot(dir)
			melhor = l.id
	if melhor != "":
		_lugar = melhor


func _faz(i: int) -> void:
	var q: Dictionary = _pag.itens[i]
	if q.apagado or not (q.faz as Callable).is_valid():
		AudioBusManager.diz("toque", -8.0)
		return
	AudioBusManager.diz("toque")
	(q.faz as Callable).call()


func _toca(p: Vector2) -> void:
	if _pag.tipo == "fala" and _letras < String(_pag.texto).length():
		_letras = 9999.0
		return
	for i in range(_alvos.size() - 1, -1, -1):
		if (_alvos[i][0] as Rect2).has_point(p):
			if _alvos[i][1] is int:
				_escolha = _alvos[i][1]
				_faz(_escolha)
			else:
				AudioBusManager.diz("toque")
				(_alvos[i][1] as Callable).call()
			return


# ---------- Desenho ----------

func _process(delta: float) -> void:
	if not aberto():
		return
	delta /= maxf(Engine.time_scale, 0.05)
	_letras += delta * 55.0
	_idade += delta
	queue_redraw()


func _draw() -> void:
	if _carga[0] != "":
		_desenha_carga()
		return
	if _pag.is_empty():
		return
	_alvos.clear()
	match _pag.tipo:
		"mapa":
			_desenha_mapa()
		"lado":
			_desenha_lado()
		"fala":
			_desenha_fala()
		"comandos":
			_desenha_ajuda()
		_:
			_desenha_folha()


func _desenha_carga() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), TINTA)
	var c := size * Vector2(0.5, 0.46)
	escreve(TITULO, "A Calçada dos Afogados", c, cabe(TITULO, "A Calçada dos Afogados", 74, size.x - 60), OSSO, 1)
	escreve(TEXTO, _carga[0], c + Vector2(0, 62), 22, Color(OSSO, 0.65), 1)
	var a := c + Vector2(-170, 88)
	draw_line(a, a + Vector2(340, 0), Color(OSSO, 0.16), 2.0)
	draw_line(a, a + Vector2(340 * float(_carga[1]), 0), BRASA, 3.0)


func _linha(r: Rect2, i: int, q: Dictionary) -> void:
	var a: float = 0.5 if q.apagado else 1.0
	var tem: bool = q.marca
	if i == _escolha and InputRouter.fisico or tem:
		draw_rect(r, Color(BRASA, 0.17))
	else:
		draw_rect(r, Color(OSSO, 0.045))
	if i == _escolha and InputRouter.fisico:
		draw_line(r.position, Vector2(r.position.x, r.end.y), BRASA, 3.0)
	losango(Vector2(r.position.x + 20, r.get_center().y), 4.6, Color(BRASA if tem else OSSO, 0.8 * a), tem)
	var largo := r.size.x - 50
	var duas: bool = q.frase != ""
	escreve(FORTE, q.nome, Vector2(r.position.x + 38, r.get_center().y + (-3 if duas else 8)), cabe(FORTE, q.nome, 23, largo), Color(OSSO, a), 0, false)
	if duas:
		escreve(TEXTO, q.frase, Vector2(r.position.x + 38, r.get_center().y + 19), cabe(TEXTO, q.frase, 18, largo), Color(OSSO, 0.62 * a), 0, false)
	_alvos.append([r, i])


func _desenha_lado() -> void:
	var pe := de_pe()
	var w := margem.size.x if pe else minf(430.0, margem.size.x * 0.44)
	var l: Array = _pag.itens
	var alto := 56.0
	var x := margem.position.x + 14
	var texto: String = _pag.get("texto", "")
	var linhas := parte(texto, w - 20, 20) if texto != "" else PackedStringArray()
	var cartas: bool = _pag.has("heroi")
	var corpo := (l.size() * (alto + 7) if not cartas else 2 * (alto + 7) + 70.0) + linhas.size() * 26.5 + 150
	var y := maxf(margem.position.y + 30, margem.end.y - corpo - 6) if pe else margem.position.y + maxf(26.0, (margem.size.y - corpo) * 0.5)
	# véu lateral, para se ler sem tapar a cena
	var v := Color(0.02, 0.02, 0.025, 0.84)
	var s := Color(v, 0.0)
	if pe:
		draw_polygon(PackedVector2Array([Vector2(0, y - 110), Vector2(size.x, y - 110), Vector2(size.x, y + 40), Vector2(0, y + 40)]), PackedColorArray([s, s, v, v]))
		draw_rect(Rect2(0, y + 40, size.x, size.y), v)
	else:
		draw_rect(Rect2(0, 0, w * 0.7, size.y), v)
		draw_polygon(PackedVector2Array([Vector2(w * 0.7, 0), Vector2(w * 1.55, 0), Vector2(w * 1.55, size.y), Vector2(w * 0.7, size.y)]), PackedColorArray([v, s, s, v]))
	escreve(TITULO, _pag.titulo, Vector2(x, y + 44), cabe(TITULO, _pag.titulo, 60 if _pag.has("grande") else 54, w - 10 if not _pag.has("grande") or pe else w * 1.12), OSSO)
	draw_line(Vector2(x, y + 62), Vector2(x + w * 0.6, y + 62), Color(BRASA, 0.7), 1.5)
	escreve(TEXTO, _pag.get("sub", ""), Vector2(x, y + 90), cabe(TEXTO, _pag.get("sub", ""), 21, w - 10), Color(OSSO, 0.8))
	y += 106
	if texto != "":
		y += paragrafo(texto, Vector2(x, y), w - 20, 20, Color(OSSO, 0.9)) + 12
	for i in l.size():
		var r := Rect2(x, y, w - 14, alto)
		if cartas and i < 4: # duas a duas
			r = Rect2(x + (i % 2) * (w - 14) * 0.5, y + (i / 2) * (alto + 7), (w - 14) * 0.5 - 6, alto)
			if i == 3:
				y += 2 * (alto + 7) + 8
		else:
			y += alto + 7
		_linha(r, i, l[i])
	if _pag.get("volta", Callable()).is_valid():
		_tecla(Rect2(margem.end.x - 140, margem.position.y, 140, 44), "Voltar", _pag.volta, false, "volta")


func _desenha_fala() -> void:
	var l: Array = _pag.itens
	var pe := de_pe()
	var w := minf(860.0, margem.size.x)
	var linhas := parte(_pag.texto, w - 52, 23)
	var col := 1 if pe or l.size() < 3 else 2
	var fim: bool = _letras >= String(_pag.texto).length()
	var alto := 50.0
	var alto_itens := ceilf(float(l.size()) / col) * (alto + 6)
	var h := 62.0 + linhas.size() * 30.5 + alto_itens + 16
	var r := Rect2(Vector2((size.x - w) * 0.5, margem.end.y - h), Vector2(w, h))
	quadro(r, 0.90)
	escreve(TITULO, _pag.titulo, r.position + Vector2(24, 40), cabe(TITULO, _pag.titulo, 32, w - 60), BRASA)
	paragrafo(_pag.texto, r.position + Vector2(24, 50), w - 52, 23, OSSO, int(_letras))
	if not fim:
		return
	var y := r.position.y + 60 + linhas.size() * 30.5
	for i in l.size():
		var ww := (w - 34) / col
		_linha(Rect2(r.position.x + 17 + (i % col) * ww, y + (i / col) * (alto + 6), ww - 6, alto), i, l[i])


func _desenha_folha() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.012, 0.66))
	var pe := de_pe()
	var w := minf(880.0 if _pag.get("abas", false) or (_pag.itens as Array).size() > 4 else 700.0, margem.size.x)
	var l: Array = _pag.itens
	var texto: String = _pag.get("texto", "")
	var linhas := parte(texto, w - 64, 21) if texto != "" else PackedStringArray()
	var abas: bool = _pag.get("abas", false)
	var cab := 64.0 if abas else 74.0
	var sub: String = _pag.get("sub", "")
	var alto_texto := linhas.size() * 27.7 + (14 if texto != "" else 0) + (32 if sub != "" else 0)
	var col := 2 if l.size() > 4 and not pe else 1
	var alto := 58.0
	var alto_itens := ceilf(float(l.size()) / col) * (alto + 7)
	var h := minf(cab + alto_texto + alto_itens + 30, margem.size.y)
	if abas:
		h = margem.size.y if not pe else margem.size.y * 0.86
	var r := Rect2(Vector2((size.x - w) * 0.5, margem.position.y + (margem.size.y - h) * 0.5), Vector2(w, h))
	quadro(r)
	_rola_max = maxf(cab + alto_texto + alto_itens + 26 - h, 0.0)
	_rola = clampf(_rola, 0.0, _rola_max)
	var fio := r.position.y + cab
	var y := fio + 6 - _rola
	if sub != "":
		_se_cabe(Vector2(r.position.x + 32, y + 20), func(o: Vector2) -> void: escreve(TEXTO, sub, o, cabe(TEXTO, sub, 20, w - 64), Color(BRASA, 0.95), 0, false), fio, r.end.y)
		y += 32
	for q in linhas:
		if y > fio - 14 and y < r.end.y - 26:
			draw_string(TEXTO, Vector2(r.position.x + 32, y + 21), q, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(OSSO, 0.93))
		y += 27.7
	if texto != "":
		y += 14
	for i in l.size():
		var ww := (w - 40) / col
		var a := Rect2(r.position.x + 20 + (i % col) * ww, y + (i / col) * (alto + 7), ww - 6, alto)
		if InputRouter.fisico and i == _escolha and _dedo == Vector2.INF: # acompanha a escolha
			if a.end.y > r.end.y - 10:
				_rola += 8.0
			elif a.position.y < fio:
				_rola -= 8.0
		if a.position.y >= fio - 2 and a.end.y <= r.end.y - 4:
			_linha(a, i, l[i])
	if _rola_max > 0.0:
		var t := (h - cab - 20) * (h / (h + _rola_max))
		var o := fio + 8 + (h - cab - 20 - t) * (_rola / _rola_max)
		draw_line(Vector2(r.end.x - 11, o), Vector2(r.end.x - 11, o + t), Color(OSSO, 0.45), 3.0)
	if abas:
		var aw := (w - 60) / ABAS.size()
		for i in ABAS.size():
			var a := Rect2(r.position + Vector2(8 + aw * i, 4), Vector2(aw, cab - 8))
			escreve(TITULO, ABAS[i], a.get_center() + Vector2(0, 9), cabe(TITULO, ABAS[i], 28, aw - 10), OSSO if i == _aba else Color(OSSO, 0.42), 1, false)
			if i == _aba:
				draw_line(Vector2(a.position.x + 14, a.end.y - 3), Vector2(a.end.x - 14, a.end.y - 3), BRASA, 2.5)
			_alvos.append([a, _pausa_em.bind(i)])
		draw_line(Vector2(r.position.x + 8, fio), Vector2(r.end.x - 8, fio), Color(OSSO, 0.18), 1.0)
		var x := Rect2(r.end - Vector2(50, h) + Vector2(0, 8), Vector2(44, 44))
		escreve(FORTE, "✕", x.get_center() + Vector2(0, 9), 24, OSSO, 1, false)
		_alvos.append([x, _pag.volta])
	else:
		escreve(TITULO, _pag.titulo, r.position + Vector2(32, 50), cabe(TITULO, _pag.titulo, 42, w - 64), OSSO)
		draw_line(Vector2(r.position.x + 32, fio), Vector2(r.position.x + 32 + w * 0.3, fio), Color(BRASA, 0.7), 1.5)


func _se_cabe(o: Vector2, faz: Callable, de: float, ate: float) -> void:
	if o.y - 14 > de and o.y < ate:
		faz.call(o)
