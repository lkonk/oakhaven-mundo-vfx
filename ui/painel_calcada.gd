class_name PainelCalcada
extends PainelBolsa
## Tudo o que se lê com o jogo parado: início, escolha, conversa, obras, mapa, pausa e fim.
## Aqui só está o conteúdo de cada página; o desenho e a entrada estão em PaginasTinta.

const POSES := {"brites": "bracos_cruzados", "fernao": "parado", "mecia": "guarda", "gaspar": "parado"}
const ICONE_HEROI := {"brites": "alabarda", "fernao": "pesado", "mecia": "lanca", "gaspar": "cajado"}
const SEPIA := Color(0.17, 0.10, 0.06)

var com: MoradorCalcada
var _lugar := ""


func prepara(j: JogoCalcada) -> void:
	prende(j)


func fecha() -> void:
	_pag = {}
	if com:
		com.fala(false)
		com = null
	queue_redraw()


func _retoma() -> void:
	fecha()
	jogo.a_correr = true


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
	(jogo.mundo.fogueiras.desembarque as FogoCalcada).acende(true)
	if de_pe():
		_filma(Vector3(-319.0, 10.9, -132.0), Vector3(-320.0, 13.6, -178.0), 62.0)
	else:
		_filma(Vector3(-314.6, 10.9, -134.5), Vector3(-328.0, 14.0, -178.0), 52.0)
	var l := []
	var p := SaveManager.le()
	if p:
		l.append(item("Continuar", "%s, nível %d. %s" % [DadosCalcada.HEROIS[p.heroi].nome, p.nivel(), jogo._lugar(p.onde).get("nome", "Portagem")], jogo.comeca.bind(p), false, false, {"icone": "fogo"}))
	l.append(item("Nova jornada", "Um mundo inteiro, sem pressa.", _nova if not p else _confirma_nova, false, false, {"icone": "mapa"}))
	l.append(item("Ensaio", "Poderes, armas e chefes. Não toca na partida.", _heroi.bind(true), false, false, {"icone": "golpe"}))
	l.append(item("Opções", "Imagem, som e controle.", _opcoes.bind(inicio), false, false, {"icone": "controle"}))
	_abre({"tipo": "lado", "titulo": "A Calçada\ndos Afogados", "sub": "Enquanto houver lume, há caminho.", "itens": l, "grande": true}, "")


func _confirma_nova() -> void:
	_abre({"tipo": "folha", "titulo": "Começar de novo?", "texto": "A jornada guardada será substituída assim que a nova começar.", "itens": [item("Voltar", "", inicio), item("Começar de novo", "", _nova)], "volta": inicio})


func _nova() -> void:
	_heroi(false)


func _heroi(ensaio: bool, qual := 0) -> void:
	var ids := DadosCalcada.HEROIS.keys()
	var id: String = ids[posmod(qual, ids.size())]
	var d: Dictionary = DadosCalcada.HEROIS[id]
	var c := CharacterClassData.de(id)
	jogo.mundo.atmosfera.muda(0, 0.0)
	jogo.partida.heroi = id
	if jogo.heroi.quem != id or jogo.heroi.figura == null:
		jogo.heroi.veste(id)
	jogo.poe_heroi(JogoCalcada.ALTAR, PI + 0.35)
	var h := jogo.heroi.global_position
	if de_pe():
		_filma(h + Vector3(0.55, 1.05, 4.7), h + Vector3(0, 0.35, 0), 50.0)
	else:
		_filma(h + Vector3(0.35, 1.45, 3.5), h + Vector3(-0.10, 1.0, 0), 46.0)
	var l := []
	for i in ids.size():
		var q: Dictionary = DadosCalcada.HEROIS[ids[i]]
		l.append(item(q.nome, q.arma, _heroi.bind(ensaio, i), i == posmod(qual, ids.size()), false, {"icone": ICONE_HEROI[ids[i]]}))
	l.append(item("Escolher %s" % d.nome, "", (_ensaio.bind(id) if ensaio else _dificuldade.bind(id))))
	_abre({"tipo": "lado", "titulo": d.nome, "sub": "%s. %s" % [c.oficio, d.frase], "texto": c.identidade, "capitular": false, "classe": c, "itens": l, "volta": inicio, "heroi": true})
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
	p.onde = WorldManifest.atual().spawn_place
	p.fogueiras = []
	p.vistos = []
	_abre({"tipo": "folha", "titulo": "O Desembarque", "texto": "O mar levou uma menina chamada Lia, e a mãe dela canta desde então. A Sé perdeu os três badalos. Os mortos esqueceram-se de que morreram.\n\nTodos os barcos que respondem à voz acabam nesta ilha. O teu também.\n\nPara lá da ponte há terra firme, uma cidade de portas abertas e gente à volta de um lume. Vai para onde quiseres. Cada fogueira que acenderes é um regresso.", "itens": [item("Começar", "", _vai.bind(p), true, false, {"icone": "fogo"})]})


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
	p.pontos = 12
	p.lumes = 14
	p.poderes = range(PowersRegistry.TOTAL) # veste_classe deixa só os que a classe usa
	p.veste_classe()
	p.amuletos = DadosCalcada.AMULETOS.keys()
	p.fogueiras = LugaresCalcada.LISTA.filter(func(l: Dictionary) -> bool: return l.has("fogueira")).map(func(l: Dictionary) -> String: return l.id)
	_deixa_a_cena()
	jogo.ensaia(p)


# ---------- Conversa ----------

func conversa(m: MoradorCalcada) -> void:
	com = m
	m.fala(true)
	jogo.heroi.mover = Vector2.ZERO
	_fala(m, jogo.partida.ciclo % m.ficha.falas.size())


func _fala(m: MoradorCalcada, i: int) -> void:
	var l := []
	var p := jogo.partida
	match m.ficha.servico:
		"forja":
			var c := p.preco_arma()
			if p.arma >= 5:
				l.append(item("A arma já não sobe mais", "", Callable(), false, true, {"icone": "pesado"}))
			else:
				l.append(item("Melhorar a arma para +%d" % (p.arma + 1), "%d ferro e %d moedas. Mais 12%% de dano." % [c.ferro, c.moedas], _forja.bind(m), false, p.ferro < int(c.ferro) or p.moedas < int(c.moedas), {"icone": "pesado"}))
			l.append(item("Barda para a montada", "Couro, malha ou placas: menos sustos na sela.", _bardas.bind(m), false, false, {"icone": "cavalo"}))
			l.append(item("Gravar uma runa", "Fogo, gelo, veneno ou sangue. %s." % _diz_runas().capitalize(), _grava_runa.bind(m), false, false, {"icone": "brasa"}))
		"loja":
			l.append(item("Ver as peças", "Três por dia, e nunca as mesmas", _loja_pecas.bind(m), false, false, {"icone": "bolsa"}))
			l.append(item("Comprar 2 turfas", "12 moedas (tens %d)" % p.moedas, _compra.bind(m, 12, "turfa", 2), false, p.moedas < 12, {"icone": "turfa"}))
			l.append(item("Encher o frasco", "8 moedas", _compra.bind(m, 8, "frasco", 1), false, p.moedas < 8 or jogo.heroi.frascos >= p.frascos_max(), {"icone": "frasco"}))
			l.append(item("Vender 1 ferro", "9 moedas (tens %d)" % p.ferro, _compra.bind(m, -9, "ferro", -1), false, p.ferro < 1, {"icone": "ferro"}))
		"obras":
			for o in DadosCalcada.OBRAS:
				l.append(_linha_obra(o, _ergue.bind(m, o)))
		"recado":
			if p.recado.get("feito", false) and not p.recado.get("pago", false):
				l.append(item("Entregar o recado", "", _paga.bind(m), true, false, {"icone": "moedas"}))
			elif p.recado.is_empty() and not GameState.is_training_area:
				var r := DadosCalcada.RECADOS[p.feitos % DadosCalcada.RECADOS.size()]
				l.append(item("Aceitar: " + r.texto, "%d moedas" % int(r.moedas), _aceita_recado.bind(m), false, false, {"icone": "folha"}))
			elif not p.recado.is_empty() and not p.recado.get("pago", false):
				var r := DadosCalcada.RECADOS[int(p.recado.i)]
				l.append(item("%s (%d/%d)" % [r.texto, int(p.recado.n), int(r.n)], "", Callable(), false, true, {"icone": "folha"}))
			if not GameState.is_training_area:
				l.append(item("Encomendas", "Trabalho para quem anda lá fora", _encomendas.bind(m), false, false, {"icone": "livro"}))
		"livro":
			l.append(item("O Livro Afogado", "%d de %d folhas" % [p.folhas.size(), LugaresCalcada.FOLHAS.size()], _livro_afogado.bind(conversa.bind(m)), false, false, {"icone": "folha"}))
			l.append(item("Receber a bênção", "Enche vida e frasco", _bencao.bind(m), false, false, {"icone": "sino"}))
	if m.ficha.falas.size() > 1:
		l.append(item("E que mais?", "", _fala.bind(m, (i + 1) % m.ficha.falas.size()), false, false, {"icone": "fala"}))
	l.append(item("Até logo", "", _retoma, false, false, {"icone": "sair"}))
	_abre(_quem_fala(m.ficha.nome).merged({"texto": m.ficha.falas[i], "itens": l}), "")


## "Bento, o ferreiro": o nome à cabeça, o ofício ao lado.
func _quem_fala(nome: String) -> Dictionary:
	return {"tipo": "fala", "titulo": nome.get_slice(",", 0), "sub": nome.get_slice(",", 1).strip_edges() if "," in nome else "", "volta": _retoma}


func _responde(m: MoradorCalcada, texto: String, som := "moeda") -> void:
	SaveManager.grava()
	_abre(_quem_fala(m.ficha.nome).merged({"texto": texto, "itens": [item("Mais alguma coisa", "", conversa.bind(m), false, false, {"icone": "fala"}), item("Até logo", "", _retoma, false, false, {"icone": "sair"})]}), som)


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


## Uma obra da Portagem: o que dá, o que custa e, se não se pode, o que falta.
func _linha_obra(o: Dictionary, faz: Callable) -> Dictionary:
	var p := jogo.partida
	var n := p.obra(o.id)
	if n >= int(o.max):
		return item(o.nome, o.frase, Callable(), true, true, {"icone": o.icone, "valor": "feita"})
	var pode: bool = p.ferro >= int(o.ferro[n]) and p.moedas >= int(o.moedas[n]) and p.gente >= int(o.gente[n])
	var custa := "%d ferro e %d moedas." % [int(o.ferro[n]), int(o.moedas[n])]
	if p.gente < int(o.gente[n]):
		custa = "Pede %d pessoas na Portagem (há %d)." % [int(o.gente[n]), p.gente]
	return item(o.nome, "%s %s" % [o.frase, custa], faz, false, not pode or not faz.is_valid(), {"icone": o.icone, "valor": "%d de %d" % [n, int(o.max)]})


func _ergue(m: MoradorCalcada, o: Dictionary) -> void:
	var p := jogo.partida
	var n := p.obra(o.id)
	p.ganha("ferro", -int(o.ferro[n]))
	p.ganha("moedas", -int(o.moedas[n]))
	p.obras[o.id] = n + 1
	jogo.heroi.cura_tudo()
	_responde(m, "Está de pé. %s" % o.frase, "metal")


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
	_responde(m, "Fizeste mesmo. Toma, é o combinado. Descansa, e volta: há sempre mais.")


func _bencao(m: MoradorCalcada) -> void:
	jogo.heroi.cura_tudo()
	_responde(m, "Que o lume te reconheça.", "cura")


## Os viajantes debaixo do arco.
func caravana(m: MoradorCalcada) -> void:
	com = m
	m.fala(true)
	jogo.heroi.mover = Vector2.ZERO
	var c := DadosCalcada.CARAVANAS[int(jogo.partida.caravana.i)]
	_abre({"tipo": "fala", "titulo": c.nome, "texto": c.fala, "volta": _retoma, "itens": [item("Olhar com atenção", "Há sempre um pormenor.", repara, false, false, {"icone": "olho"})] + _resposta(c)}, "")


## O pormenor que trai (ou salva) quem chega. Também se chega aqui pela chamada do HUD.
func repara() -> void:
	var c := DadosCalcada.CARAVANAS[int(jogo.partida.caravana.i)]
	if not com and not jogo.viajantes().is_empty():
		com = jogo.viajantes()[0]
		com.fala(true)
	_abre({"tipo": "fala", "titulo": c.nome, "texto": c.pista, "itens": _resposta(c), "volta": _retoma}, "folha")


func _resposta(c: Dictionary) -> Array:
	return [item("Deixar entrar", "Há lugar ao lume.", decide.bind(true), false, false, {"icone": "abrir"}), item("Mandar seguir", "O caminho é deles.", decide.bind(false), false, false, {"icone": "recusar"})]


func decide(sim: bool) -> void:
	com = null
	_pag = {}
	queue_redraw()
	var c := DadosCalcada.CARAVANAS[int(jogo.partida.caravana.i)]
	jogo.resolve_caravana(sim)
	jogo.a_correr = true
	AudioBusManager.diz("cura" if sim and not c.falso else "folha")
	if c.falso:
		jogo.hud.titulo("Não eram gente" if sim else "Desceram à água", "A cara cai-lhes no lajedo." if sim else "Sem molhar a roupa. Fizeste bem.")
	else:
		jogo.hud.titulo("Entraram" if sim else "Seguiram caminho", "Mais um lugar à volta do lume." if sim else "O nevoeiro fechou-se atrás deles.")


# ---------- Folhas ----------

func folha(i: int) -> void:
	var f: Array = LugaresCalcada.FOLHAS[i]
	_abre({"tipo": "folha", "titulo": f[2], "sub": "Livro Afogado, %d de %d" % [jogo.partida.folhas.size(), LugaresCalcada.FOLHAS.size()], "texto": f[3], "capitular": true, "itens": [item("Guardar a folha", "", _retoma, false, false, {"icone": "folha"})], "volta": _retoma}, "")


func _livro_afogado(volta: Callable) -> void:
	var t := ""
	var l := jogo.partida.folhas.duplicate()
	l.sort()
	for i: int in l:
		t += "%s\n%s\n\n" % [LugaresCalcada.FOLHAS[i][2], LugaresCalcada.FOLHAS[i][3]]
	_abre({"tipo": "folha", "titulo": "Livro Afogado", "texto": t if t != "" else "Ainda não encontraste nenhuma folha. Estão em estantes, junto aos lugares do mapa.", "itens": [item("Fechar", "", volta)], "volta": volta})


func final(qual: String) -> void:
	var f: Array = DadosCalcada.FINAIS[qual]
	var t: String = f[1] % jogo.partida.gente if "%d" in f[1] else f[1]
	t += "\n\n%d inimigos calados. %d de 3 badalos. %d de %d folhas. %d lugares andados." % [jogo.partida.abatidos, jogo.partida.badalos.size(), jogo.partida.folhas.size(), LugaresCalcada.FOLHAS.size(), jogo.partida.vistos.size()]
	await get_tree().create_timer(1.6, true, false, true).timeout
	_abre({"tipo": "folha", "titulo": f[0], "texto": t, "itens": [item("Seguir caminho", "O mundo continua à espera.", _segue_caminho, false, false, {"icone": "fogo"}), item("Voltar ao início", "", _ao_inicio)], "volta": _segue_caminho}, "sino")


## Depois de um fim, joga-se do mesmo lugar.
func _segue_caminho() -> void:
	_retoma()
	AudioBusManager.musica(jogo.partida.fase)


func _ao_inicio() -> void:
	if not GameState.is_training_area:
		SaveManager.grava()
	jogo.mestre.recolhe_tudo()
	GameState.larga()
	jogo.heroi.cura_tudo()
	jogo.poe_heroi(JogoCalcada.ALTAR, PI)
	inicio()


# ---------- Fogueira e mapa ----------

func fogueira(id: String) -> void:
	_abre({"tipo": "fala", "titulo": "Fogueira", "texto": "Vida, frasco e aprumo cheios. Lá fora, quem guardava os lugares voltou a eles.", "itens": [item("Viajar", "Para outra fogueira acesa", mapa.bind(id), false, false, {"icone": "mapa"}), item("Deixar passar o tempo", "Até outra hora do dia", _espera.bind(id), false, false, {"icone": "tempo"}), item("Gastar pontos", "%d por gastar" % jogo.partida.pontos, aba("Herói"), false, false, {"icone": "xp"}), item("Levantar", "", _retoma, false, false, {"icone": "sair"})], "volta": _retoma}, "")


func _espera(id: String) -> void:
	var l := []
	for h: Array in [["dia", "Ao amanhecer"], ["tarde", "Ao entardecer"], ["noite", "À noite"]]:
		if h[0] != jogo.partida.fase:
			l.append(item(h[1], "", func() -> void:
				fecha()
				jogo.jornada.espera_por(h[0]), false, false, {"icone": h[0]}))
	l.append(item("Voltar", "", fogueira.bind(id), false, false, {"icone": "sair"}))
	_abre({"tipo": "fala", "titulo": "Ficar ao lume", "texto": "De noite há mais gente fora de casa, e deixam mais.", "itens": l, "volta": fogueira.bind(id)}, "")


func mapa(_de := "") -> void:
	var c: Dictionary = jogo.partida.caravana
	_lugar = jogo.partida.onde if c.is_empty() or c.get("feita", false) else "portagem"
	_olha_no_mapa(jogo._lugar(_lugar).get("em", Vector2.ZERO))
	_centro = _centro_quer
	_abre({"tipo": "mapa", "titulo": "", "itens": [], "volta": _retoma})


## Deitado, a carta enche a altura do ecrã; em pé, a largura.
func _quadro_mapa() -> Rect2:
	if de_pe():
		var l := size.x + 16.0
		return Rect2(-8, maxf(margem.position.y - 40.0, 0.0), l, l)
	var a := size.y + 12.0
	return Rect2(maxf(margem.position.x - 34.0, 0.0), -6, a, a)


## Quanto se vê do mundo: 1 é a folha toda.
const PERTO_MAPA := 5.0
var _nomes_no_mapa: Array[Rect2] = [] ## onde já há letras, para não se pisarem
var _lente := PERTO_MAPA
var _lente_quer := PERTO_MAPA
var _centro := Vector2(0.5, 0.8)
var _centro_quer := Vector2(0.5, 0.8)


func _olha_no_mapa(q: Vector2) -> void:
	_centro_quer = MapaMundo.uv_carta(q)


func _arrasta_mapa(quanto: Vector2) -> void:
	_centro_quer = (_centro_quer - quanto / (_quadro_mapa().size * _lente)).clamp(Vector2.ZERO, Vector2.ONE)
	_centro = _centro_quer


func _afasta_mapa() -> void:
	_lente_quer = 1.0 if _lente_quer > 1.0 else PERTO_MAPA
	if _lente_quer > 1.0:
		_olha_no_mapa(jogo._lugar(_lugar).get("em", Vector2.ZERO))
	AudioBusManager.diz("folha")


## O pedaço da folha que está à vista, de 0 a 1.
func _janela_mapa() -> Rect2:
	var k := 1.0 - exp(-9.0 * get_process_delta_time())
	_lente = lerpf(_lente, _lente_quer, k)
	_centro = _centro.lerp(_centro_quer, k)
	var l := 1.0 / _lente
	return Rect2((_centro - Vector2(l, l) * 0.5).clamp(Vector2.ZERO, Vector2(1.0 - l, 1.0 - l)), Vector2(l, l))


func _viu(id: String) -> bool:
	return GameState.is_training_area or jogo.partida.viu(id)


func _desenha_mapa() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.028, 0.024, 0.024))
	var r := _quadro_mapa()
	var j := _janela_mapa()
	draw_texture_rect_region(PERGAMINHO, r, Rect2(j.position * PERGAMINHO.get_size(), j.size * PERGAMINHO.get_size()))
	if _lente > 1.02: # a folha escurece para o lado do texto
		for i in 7:
			draw_rect(Rect2(r.end.x - 6 - i * 5, r.position.y, 6 + i * 5, r.size.y) if not de_pe() else Rect2(r.position.x, r.end.y - 6 - i * 5, r.size.x, 6 + i * 5), Color(0.028, 0.024, 0.024, 0.20))
	var no := func(q: Vector2) -> Vector2: return r.position + (MapaMundo.uv_carta(q) - j.position) / j.size * r.size
	var chama: Vector2 = Vector2(NpcCallChip.MURO.x, NpcCallChip.MURO.z) if jogo.espera_gente() else Vector2.INF
	var dentro := r.grow(-14)
	_nomes_no_mapa.clear()
	for l in LugaresCalcada.LISTA:
		var c: Vector2 = no.call(l.em)
		if dentro.has_point(c) and l.id != _lugar:
			_marca_lugar(l, c)
	var eleito: Dictionary = jogo._lugar(_lugar)
	if not eleito.is_empty() and dentro.has_point(no.call(eleito.em)):
		_marca_lugar(eleito, no.call(eleito.em))
	var o: Variant = jogo.cronicas.alvo()
	if o != null: # a história seguida
		var c: Vector2 = (no.call(o) as Vector2).clamp(dentro.position, dentro.end)
		disco(c, 13, Color(0.99, 0.80, 0.36))
		icone("livro", c, 11, SEPIA)
	var h := jogo.heroi.global_position
	var eu: Vector2 = (no.call(Vector2(h.x, h.z) if not jogo.fundos.ativo() else jogo.fundos.onde(jogo.fundos.reg)) as Vector2).clamp(dentro.position, dentro.end)
	if chama != Vector2.INF:
		var c: Vector2 = no.call(chama)
		var k := fposmod(_idade * 0.8, 1.0)
		anel(c, 10.0 + 18.0 * k, Color(0.70, 0.14, 0.05, 1.0 - k))
		icone("gente", c, 13, Color(0.62, 0.09, 0.04))
	anel(eu, 20.0 + 2.0 * sin(_idade * 3.0), Color(0.62, 0.09, 0.05, 0.7))
	seta_do_heroi(eu, 13.0, PI - jogo.heroi.rotation.y)
	# ao lado (ou por baixo): o lugar escolhido
	var q := Rect2(r.end.x + 22, margem.position.y + 10, margem.end.x - r.end.x - 26, margem.size.y - 14)
	if de_pe():
		q = Rect2(margem.position.x + 14, r.end.y + 8, margem.size.x - 28, margem.end.y - r.end.y - 12)
	_conta_lugar(q)


func _marca_lugar(l: Dictionary, c: Vector2) -> void:
	var p := jogo.partida
	var visto := _viu(l.id)
	var tinta_ := Color(SEPIA, 0.96 if visto else 0.62)
	var longe: bool = _lente < 2.0 and l.id != _lugar
	if longe: # folha toda: só um sinal, para se lerem as terras
		_alvos.append([Rect2(c - Vector2(22, 22), Vector2(44, 44)), _escolhe_lugar.bind(l.id)])
		if visto:
			disco(c, 11, Color(0.93, 0.85, 0.66, 0.92))
			icone(l.id, c, 10, tinta_)
		else:
			disco(c, 4.5, Color(0.93, 0.85, 0.66, 0.9))
			disco(c, 2.6, tinta_)
		return
	if l.id == _lugar:
		mancha(c, Vector2(52, 52), Color(0.86, 0.36, 0.10, 0.55))
		anel(c, 29, Color(0.62, 0.12, 0.05, 0.95), true)
	mancha(c, Vector2(32, 32), Color(0.93, 0.85, 0.66, 0.85))
	if visto:
		icone(l.id, c, 19, tinta_)
	else:
		escreve(TITULO, "?", c + Vector2(0, 10), 32, tinta_, 1, false)
	if visto and _senhor_de_pe(l) != "":
		icone("senhor", c + Vector2(0, -28), 11, Color(0.62, 0.06, 0.04))
	if l.has("fogueira") and l.id in p.fogueiras:
		icone("fogo", c + Vector2(24, -10), 11, Color(0.78, 0.22, 0.04))
	if visto:
		var y := 38.0
		var w := TITULO.get_string_size(l.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var q := Rect2(c + Vector2(-w * 0.5 - 4, y - 20), Vector2(w + 8, 26))
		if l.id != _lugar and _nomes_no_mapa.any(func(o: Rect2) -> bool: return o.intersects(q)):
			_alvos.append([Rect2(c - Vector2(36, 34), Vector2(72, 76)), _escolhe_lugar.bind(l.id)])
			return
		_nomes_no_mapa.append(q)
		mancha(c + Vector2(0, y - 8), Vector2(TITULO.get_string_size(l.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x * 0.62, 18), Color(0.93, 0.85, 0.66, 0.85))
		escreve(TITULO, l.nome, c + Vector2(0, y), 22, tinta_, 1, false)
	_alvos.append([Rect2(c - Vector2(36, 34), Vector2(72, 76)), _escolhe_lugar.bind(l.id)])


## O que se sabe do lugar escolhido e, se lá houver fogueira acesa, a viagem.
func _conta_lugar(q: Rect2) -> void:
	var l := jogo._lugar(_lugar)
	if l.is_empty():
		return
	var p := jogo.partida
	var visto := _viu(_lugar)
	var x := q.position.x
	var y := q.position.y + (26.0 if de_pe() else 78.0)
	icone(_lugar if visto else "olho", Vector2(x + 26, y + 6), 27, Color(BRASA, 0.95))
	var nome: String = l.nome if visto else "Terra por andar"
	escreve(TITULO, nome, Vector2(x + 64, y + 20), cabe(TITULO, nome, 46, q.size.x - 66), OSSO)
	fio(Vector2(x + q.size.x * 0.5, y + 48), q.size.x * 0.52, Color(OSSO, 0.42), 8.0)
	y += 60
	y += paragrafo(l.frase if visto else "Ninguém te contou o que lá há. Vai ver.", Vector2(x, y), q.size.x, 23, Color(OSSO, 0.90)) + 14
	var linhas: Array[Array] = []
	if visto:
		if l.has("senhores"):
			var s := _senhor_de_pe(l)
			linhas.append(["senhor", "O senhor deste lugar caiu" if s == "" else s, s != ""])
		if l.has("perdidos") and l.id not in p.salvos:
			linhas.append(["gente", "Alguém ficou aqui preso", true])
		var arcas := jogo.mundo.arcas.filter(func(a: ArcaCalcada) -> bool: return a.id.begins_with(_lugar + "_"))
		if not arcas.is_empty():
			linhas.append(["arca", "Arcas abertas: %d de %d" % [arcas.filter(func(a: ArcaCalcada) -> bool: return a.aberta).size(), arcas.size()], false])
	if _lugar == "portagem" and jogo.espera_gente():
		linhas.append(["gente", "Há viajantes à porta", true])
	if l.has("fogueira"):
		var acesa: bool = _lugar in p.fogueiras
		if not acesa:
			linhas.append(["fogo", "Fogueira por acender", false])
	for i in linhas:
		icone(i[0], Vector2(x + 14, y + 14), 13, Color(BRASA if i[2] else OSSO, 0.95))
		escreve(TEXTO, i[1], Vector2(x + 38, y + 21), cabe(TEXTO, i[1], 22, q.size.x - 40), Color(OSSO, 0.92), 0, false)
		y += 36
	var bt := 58.0
	_conta_mundo(Rect2(x, (q.end.y - bt - 30 if de_pe() else margem.end.y) - 122, minf(q.size.x, 640.0 if de_pe() else 470.0), 122))
	if _pode_viajar():
		_tecla(Rect2(x + 4, y + 14 if not de_pe() else q.end.y - bt, minf(q.size.x - 20, 320) if not de_pe() else q.size.x * 0.58, bt), "Viajar para aqui", jogo.viaja.bind(_lugar), true, "aceita")
	var f := Rect2(q.end.x - 150, q.end.y - bt, 142, bt) if de_pe() else Rect2(q.end.x - 142, margem.position.y + 4, 134, 50)
	_tecla(f, "Fechar", _retoma, false, "volta")
	var g := Rect2(f.position.x - 196, f.position.y, 186, f.size.y) if not de_pe() else Rect2(f.position.x - 40, f.position.y - bt - 14, 182, bt)
	_tecla(g, "Ver tudo" if _lente_quer > 1.0 else "Aproximar", _afasta_mapa, false)


## O que já se fez do mundo todo, ao fundo da página.
func _conta_mundo(q: Rect2) -> void:
	var p := jogo.partida
	var fogos := LugaresCalcada.LISTA.filter(func(l: Dictionary) -> bool: return l.has("fogueira")).size()
	var contas: Array[Array] = [
		["olho", "Lugares", LugaresCalcada.LISTA.filter(func(l: Dictionary) -> bool: return _viu(l.id)).size(), LugaresCalcada.LISTA.size()],
		["fogo", "Fogueiras", p.fogueiras.size(), fogos],
		["arca", "Arcas", jogo.mundo.arcas.filter(func(a: ArcaCalcada) -> bool: return a.aberta).size(), jogo.mundo.arcas.size()],
		["senhor", "Badalos", p.badalos.size(), 3]]
	fio(Vector2(q.position.x + q.size.x * 0.5, q.position.y), q.size.x * 0.52, Color(OSSO, 0.28), 7.0)
	for i in contas.size():
		var c := q.position + Vector2((i % 2) * q.size.x * 0.5, 38 + 40 * (i / 2))
		icone(contas[i][0], c + Vector2(14, -7), 13, Color(OSSO, 0.80))
		escreve(TEXTO, contas[i][1], c + Vector2(38, 0), 21, Color(OSSO, 0.80), 0, false)
		escreve(TEXTO, "%d de %d" % [contas[i][2], contas[i][3]], c + Vector2(q.size.x * 0.5 - 28, 0), 21, Color(BRASA, 0.95), 2, false)


func _pode_viajar() -> bool:
	return _lugar in jogo.partida.fogueiras and jogo.jornada.ausenda == null


func _aceita_no_mapa() -> void:
	if _pode_viajar():
		jogo.viaja(_lugar)


## Nome do senhor que ainda guarda este lugar, ou nada.
func _senhor_de_pe(l: Dictionary) -> String:
	for s: Dictionary in l.get("senhores", []):
		if not jogo.partida.caiu_senhor(l.id, s.quem):
			return s.get("nome", MestreCalcada.ficha(s.quem).nome)
	return ""


func _escolhe_lugar(id: String) -> void:
	_lugar = id
	if _lente_quer > 1.0:
		_olha_no_mapa(jogo._lugar(id).get("em", Vector2.ZERO))
	AudioBusManager.diz("toque")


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
		_olha_no_mapa(jogo._lugar(melhor).em)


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
			var c := CharacterClassData.de(p.heroi)
			sub = "%s, %s, nível %d. %s +%d. Faltam %d de experiência." % [d.nome, c.oficio.to_lower(), p.nivel(), d.arma, p.arma, DadosCalcada.xp_de(p.nivel() + 1) - p.xp]
			var h := jogo.heroi
			t = "Vida %d, fôlego %d, aprumo %d. A arma bate %d%%." % [int(h.vida_max), int(h.folego_max), int(h.aprumo_max), int(round(100.0 * p.forca()))]
			t += "\n%s. %s %s" % [c.traco_nome, c.traco_enche, c.traco_gasta]
			t += ("\nTens %d pontos para gastar." % p.pontos if p.pontos > 1 else "\nTens um ponto para gastar." if p.pontos == 1 else "")
			for q in DadosCalcada.ATRIBUTOS:
				l.append(item(q.nome, q.frase, _sobe_atributo.bind(q.id), false, p.pontos <= 0, {"icone": q.icone, "valor": str(SkillTree.atributo(p, q.id)), "marca": int(p.atributos[q.id]) > 0}))
		"Poderes":
			if not p.conjura():
				var c := CharacterClassData.de(p.heroi)
				sub = "%s não conjura. Tem quatro habilidades só do seu ofício e o que leva na bolsa." % c.nome
				for s in c.unique_signature_skills:
					var i := PowersRegistry.indice(s.tecnica)
					var sabe: bool = i in p.poderes
					l.append(item(jogo.nome_poder(i), PowersRegistry.resumo(i) + ". " + PowersRegistry.de(i).frase, Callable(), sabe, not sabe, {"icone": PowersRegistry.de(i).icone if sabe else "cadeado", "valor": "" if sabe else "nível %d" % s.nivel}))
				for id: String in c.itens:
					var i := PowersRegistry.indice(id)
					l.append(item(jogo.nome_poder(i), PowersRegistry.de(i).frase + " Repõe-se na fogueira.", _escolhe_item.bind(id), i == jogo.heroi.assinatura.item(), false, {"icone": PowersRegistry.de(i).icone, "valor": "%d de %d" % [int(p.itens.get(id, 0)), int(c.itens[id])]}))
				_abre({"tipo": "folha", "titulo": "", "sub": sub, "texto": "", "itens": l, "volta": _retoma, "abas": true, "uma_coluna": true})
				return
			var feiticos: Array = range(PowersRegistry.TOTAL).filter(func(i: int) -> bool: return p.cabe_na_mao(i))
			sub = "Quatro casas, %d de %d feitiços e habilidades. Escolhe uma casa e depois o que lá queres." % [feiticos.filter(func(i: int) -> bool: return i in p.poderes).size(), feiticos.size()]
			for i: int in p.mao:
				var q := PowersRegistry.de(i)
				l.append(item(jogo.nome_poder(i), PowersRegistry.resumo(i) + ". " + q.frase, _usa_poder.bind(i), i == p.poder, false, {"icone": q.icone, "valor": "casa %d" % (p.mao.find(i) + 1)}))
			for i: int in feiticos:
				if i in p.poderes and i not in p.mao:
					l.append(item(jogo.nome_poder(i), PowersRegistry.resumo(i) + ". " + PowersRegistry.de(i).frase, _usa_poder.bind(i), false, false, {"icone": PowersRegistry.de(i).icone}))
			for i: int in feiticos:
				if i not in p.poderes:
					l.append(item("?", PowersRegistry.onde(i), Callable(), false, true, {"icone": "cadeado"}))
		"Peças", "Árvore", "Diário":
			var q: Dictionary = {"Peças": _aba_pecas, "Árvore": _aba_arvore, "Diário": _aba_diario}[ABAS[_aba]].call()
			_abre({"tipo": "folha", "titulo": "", "texto": "", "volta": _retoma, "abas": true}.merged(q, true))
			if ABAS[_aba] == "Árvore":
				_escolha = _primeiro_livre()
			return
		"Jornada":
			sub = _proximo_passo()
			t = "Marcos da calçada: %d de %d.   Badalos da Sé: %d de %d.\nPortagem: %d pessoas. Turfa %d, ferro %d, moedas %d." % [p.marcos.size(), WorldModeConfig.MARCOS, p.badalos.size(), WorldModeConfig.BADALOS, p.gente, p.turfa, p.ferro, p.moedas]
			for o in DadosCalcada.OBRAS: # erguem-se a falar com o Rui
				l.append(_linha_obra(o, Callable()))
			l.append(item("Livro Afogado", "%d de %d folhas" % [p.folhas.size(), LugaresCalcada.FOLHAS.size()], _livro_afogado.bind(aba("Jornada")), false, false, {"icone": "folha"}))
		"Opções":
			_opcoes(_retoma)
			_pag.abas = true
			if GameState.is_training_area:
				_pag.itens.push_front(item("Chamar inimigos", "Só no ensaio", _chama_inimigos, false, false, {"icone": "morte"}))
				_pag.itens.push_front(item("Mudar a hora", "Só no ensaio", _muda_hora, false, false, {"icone": "tempo"}))
				if GameState.tem_volta():
					_pag.itens.push_front(item("Voltar à campanha", "Tal como a deixaste", jogo.volta_do_ensaio, false, false, {"icone": "portagem"}))
			else:
				_pag.itens.push_front(item("Ir ao ensaio", "Todos os poderes e chefes. A partida espera por ti.", _ensaio.bind(p.heroi), false, false, {"icone": "golpe"}))
			_pag.itens.append(item("Sair para o início", "A partida fica guardada." if not GameState.is_training_area else "", _ao_inicio, false, false, {"icone": "sair"}))
			return
	_abre({"tipo": "folha", "titulo": "", "sub": sub, "texto": t, "itens": l, "volta": _retoma, "abas": true, "uma_coluna": ABAS[_aba] == "Poderes"})


## Uma linha com o que a campanha pede agora. Nunca é obrigação: é para onde olhar.
func _proximo_passo() -> String:
	var p := jogo.partida
	if "verdadeiro" in p.finais:
		return "Ausenda e Lia foram-se. O resto do mundo ainda cá está."
	if p.marcos.size() < WorldModeConfig.MARCOS:
		return "Acende os cinco marcos da Calçada, sobre a Lagoa Negra, a norte da Portagem."
	if p.badalos.is_empty():
		return "Os badalos da Sé estão com o abade, o alcaide e a mãe do breu."
	if p.badalos.size() < WorldModeConfig.BADALOS:
		return "Ausenda responde no fim da calçada. Com os três badalos, é mais fraca."
	return "Tens os três badalos. Toca-os no fim da calçada."


func _muda_aba(i: int) -> void:
	_pausa_em(i)


func _sobe_atributo(id: String) -> void:
	if not jogo.heroi.progressao.sobe(id):
		return
	SaveManager.grava()
	_fica("Herói")


func _reabre_arvore() -> void:
	_fica("Árvore")


## Um feitiço da mão acende a casa dele; outro entra na casa acesa.
func _usa_poder(i: int) -> void:
	var p := jogo.partida
	if i not in p.mao:
		p.empunha(i)
		SaveManager.grava()
		aba("Poderes").call()
		_escolha = p.mao.find(i)
		return
	p.poder = i # a casa que se vai trocar
	AudioBusManager.diz("toque")
	aba("Poderes").call()
	_escolha = p.mao.find(i)


func _escolhe_item(id: String) -> void:
	jogo.partida.item = jogo.heroi.assinatura.itens().find(id)
	_retoma()
	jogo.hud.aviso(jogo.nome_poder(PowersRegistry.indice(id)))


func _chama_inimigos() -> void:
	var l := []
	for f in jogo.mestre.fichas:
		l.append(item(f.nome, "Vida %d" % int(f.vida), _invoca.bind(f.quem)))
	l.append(item("Limpar todos", "", func() -> void:
		jogo.mestre.recolhe_tudo()
		_retoma()))
	_abre({"tipo": "folha", "titulo": "Chamar", "itens": l, "volta": aba("Opções")})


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
	_abre({"tipo": "folha", "titulo": "A hora", "itens": l, "volta": aba("Opções")})


func _opcoes(volta: Callable) -> void:
	var de_novo := func(f: Callable) -> Callable:
		return func() -> void:
			f.call()
			OpcoesCalcada.grava()
			jogo.aplica_opcoes()
			var e := _escolha
			var r := _rola
			if jogo.hud.ligado:
				aba("Opções").call()
			else:
				_opcoes(volta)
			_escolha = e
			_rola = r
	var pc := func(v: float) -> String: return "%d%%" % int(round(v * 100.0))
	var sim := func(v: bool) -> String: return "sim" if v else "não"
	var som := func(nome: String, qual: String, frase: String) -> Dictionary:
		return item(nome, frase, de_novo.call(func() -> void: OpcoesCalcada.volumes[qual] = snappedf(fmod(OpcoesCalcada.volumes[qual] + 0.1, 1.05), 0.1)), false, false, {"icone": "som_alto", "barra": OpcoesCalcada.volumes[qual]})
	var op := func(nome: String, valor: String, icone_: String, frase: String, f: Callable) -> Dictionary:
		return item(nome, frase, de_novo.call(f), false, false, {"icone": icone_, "valor": valor})
	var l := [
		op.call("Gráficos", QualityProfiles.agora().nome, "imagem", "Cinco perfis, de Mínima a Ultra", func() -> void: OpcoesCalcada.perfil = (OpcoesCalcada.perfil + 1) % QualityProfiles.TABELA.size()),
		op.call("Ajustar sozinho", sim.call(OpcoesCalcada.auto), "imagem", "Baixa um perfil se ficar lento", func() -> void: OpcoesCalcada.auto = not OpcoesCalcada.auto),
		op.call("Botões", InputRouter.LAYOUTS[OpcoesCalcada.controle].get_slice(" /", 0), "controle", "Desenho dos letreiros do controle", func() -> void: InputRouter.escolhe_layout(OpcoesCalcada.controle + 1)),
		item("Comandos", "O que faz cada botão", _ajuda.bind(volta), false, false, {"icone": "controle"}),
		som.call("Volume geral", "geral", "Tudo junto"),
		som.call("Música", "musica", "O alaúde, o coro e os chefes"),
		som.call("Efeitos", "efeitos", "Golpes, passos e menus"),
		som.call("Ambiente", "ambiente", "Vento, mar, chuva e sinos"),
		op.call("Tamanho dos botões", pc.call(OpcoesCalcada.botoes), "usar", "Só os de toque", func() -> void: OpcoesCalcada.botoes = 0.85 if OpcoesCalcada.botoes > 1.16 else OpcoesCalcada.botoes + 0.1),
		op.call("Sensibilidade", pc.call(OpcoesCalcada.sensivel), "olho", "Quanto a câmera vira", func() -> void: OpcoesCalcada.sensivel = 0.5 if OpcoesCalcada.sensivel > 1.75 else OpcoesCalcada.sensivel + 0.15),
		op.call("Tremor da câmera", sim.call(OpcoesCalcada.tremor), "olho", "Nos golpes e explosões", func() -> void: OpcoesCalcada.tremor = not OpcoesCalcada.tremor),
		op.call("Zona morta", pc.call(OpcoesCalcada.zona_morta), "controle", "Suba se o boneco andar sozinho", func() -> void: OpcoesCalcada.zona_morta = 0.08 if OpcoesCalcada.zona_morta > 0.33 else OpcoesCalcada.zona_morta + 0.05),
		op.call("Memória dos botões", "%d ms" % int(round(OpcoesCalcada.memoria * 1000.0)), "tempo", "Quanto tempo vale um comando dado cedo", func() -> void: OpcoesCalcada.memoria = 0.16 if OpcoesCalcada.memoria > 0.45 else OpcoesCalcada.memoria + 0.08),
		op.call("Mostrar fluidez", sim.call(OpcoesCalcada.fluidez), "tempo", "Quadros por segundo no canto", func() -> void: OpcoesCalcada.fluidez = not OpcoesCalcada.fluidez),
	]
	if jogo.hud.ligado:
		l.append(op.call("Dificuldade", DadosCalcada.DIFICULDADES[jogo.partida.dificuldade].nome, "morte", DadosCalcada.DIFICULDADES[jogo.partida.dificuldade].frase, func() -> void: jogo.partida.dificuldade = (jogo.partida.dificuldade + 1) % 3))
	if not GameState.is_training_area:
		l.append(item("Copiar partida", "Para colar noutro aparelho", _copia_partida, false, false, {"icone": "folha"}))
	if not jogo.hud.ligado:
		l.append(item("Colar partida", "Põe aqui a que copiaste", _pergunta_colar.bind(volta), false, false, {"icone": "folha"}))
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


const AJUDA: Array[Array] = [["golpe", "Golpe. Três seguidos fazem a série"], ["pesado", "Pesado. A correr, investida"], ["esquiva", "Rolar. Com mira, passo rápido"], ["salto", "Salto"], ["defesa", "Defesa. No instante certo, apara"], ["forma", "Mudar a forma da arma"], ["poder", "Lume básico, ou o consumível à mão"], ["casa1", "Quatro casas: feitiços ou habilidades"], ["troca", "Trocar de consumível"], ["frasco", "Beber o frasco"], ["usar", "Falar, abrir, acender"], ["mira", "Prender a mira"], ["correr", "Correr a sério"], ["mapa", "Mapa"]]


## Página dos comandos: o desenho dos botões troca ali mesmo, sem sair.
func _ajuda(volta: Callable) -> void:
	var l := []
	for i in InputRouter.LAYOUTS.size():
		l.append(item(InputRouter.LAYOUTS[i], "", func() -> void:
			InputRouter.escolhe_layout(i)
			_ajuda(volta), i == OpcoesCalcada.controle))
	l.append(item("Voltar", "", _opcoes.bind(volta) if not jogo.hud.ligado else aba("Opções")))
	var e := _escolha
	var ja: bool = _pag.get("tipo", "") == "comandos"
	_abre({"tipo": "comandos", "titulo": "Comandos", "itens": l, "volta": l[-1].faz}, "")
	if ja:
		_escolha = e


func _desenha_ajuda() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.012, 0.78))
	var pe := de_pe()
	var r := margem if pe else Rect2(margem.position + Vector2(maxf((margem.size.x - 1120.0) * 0.5, 0.0), 0), Vector2(minf(margem.size.x, 1120.0), margem.size.y))
	quadro(r)
	escreve(TITULO, "Comandos", r.position + Vector2(40, 58), 48, OSSO)
	var l: Array = _pag.itens
	var x := 34.0
	var y := r.position.y + 78
	for i in l.size():
		var w := FORTE.get_string_size(l[i].nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 66.0
		if x + w > r.size.x - 24:
			x = 34.0
			y += 54
		_linha(Rect2(r.position.x + x, y, w - 6, 48), i, l[i])
		x += w
	y += 64
	# com um desenho escolhido mostra-se esse; em Automático, o que está ligado (ou o teclado)
	var marca := OpcoesCalcada.controle if OpcoesCalcada.controle > 0 else InputRouter.marca()
	var c := 1 if pe else 2
	var alto := minf((r.end.y - y - 62) / ceilf(float(AJUDA.size()) / c), 60.0)
	var cw := (r.size.x - 72) / c
	for i in AJUDA.size():
		var o := Vector2(r.position.x + 74 + (i % c) * cw, y + (float(i / c) + 0.5) * alto)
		var m := glifo(AJUDA[i][0], o, minf(18.0, alto * 0.38), marca)
		icone(AJUDA[i][0], o + Vector2(maxf(m, 24.0) + 34, 0), minf(15.0, alto * 0.34), Color(BRASA, 0.9))
		escreve(TEXTO, AJUDA[i][1], o + Vector2(maxf(m, 24.0) + 62, 8), cabe(TEXTO, AJUDA[i][1], 22, cw - 150), OSSO, 0, false)
	var t := "No toque: a esquerda anda (até ao fim, corre), a direita olha."
	escreve(TEXTO, t, Vector2(r.position.x + 40, r.end.y - 28), cabe(TEXTO, t, 20, r.size.x - 80), Color(OSSO, 0.66), 0, false)
