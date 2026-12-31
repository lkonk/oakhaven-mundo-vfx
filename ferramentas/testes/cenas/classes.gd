extends RefCounted
## A Etapa 5: o arquétipo, a árvore e quem a pode abrir, os traços dos ofícios, as habilidades de quem conjura e as páginas.
## Argumentos: herói e partes (arquetipo,arvore,selo,refaz,partidas,traco,melhorias,tecnicas,paginas; por omissão todas).
var r; var j; var h; var p
var mal := 0
const E = CombatFSM.E
const TODOS: Array[String] = ["brites", "fernao", "mecia", "gaspar"]
func ve(n: String, sim: bool, mais := "") -> void:
	if not sim: mal += 1
	print("LOG ", "ok   " if sim else "FALHA ", n, " ", mais)
func poe(frente := 3.0, lado := 0.0, vida := 9000.0):
	var q: Vector3 = h.global_position + h.frente() * frente + h.global_basis.x * lado
	var i = j._nasce("afogado", q.x, q.z, "prova")
	i._poe_guarda(""); i.vida = vida; i.vida_cheia = vida; i.sobe = 0.0
	return i
func limpo() -> void:
	j.mestre.recolhe_tudo(); j.magia.limpa(); j.magia._descansos.clear(); j.magia._folego = 0.0
	h.cura_tudo(); h.fsm.larga(); h.fsm.gasta(); h.defende = false; h.fulgor = 3.0; h.fsm.desfaz_laco()
	h.global_position = j.no_chao(Vector3(-900, 40, 300)); h.velocity = Vector3.ZERO; h.rotation.y = 1.5; j.camara.giro = 1.5
	h.estado = E.IDLE; h.figura.solta_acao(0.05); h.traco._poe(0); h.traco.sinais.clear(); h.traco._no_ar.clear(); h.traco._calado = 0.0
	p.relogio = 5.0
	await r.q(3)
func so(nos: Array) -> void:
	p.talentos = nos.duplicate(); p.acerta_soma(); h.traco.acerta(); h.mede()
func corre():
	p = Partida.new(); p.heroi = r.args()[2] if r.args().size() > 2 else "brites"
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	h = j.heroi; j.impacto.ligado = false
	await j.muda_para(Vector3(-900, 0, 300), 1.5)
	for q in (r.args()[3] if r.args().size() > 3 else "arquetipo,arvore,selo,refaz,partidas,traco,melhorias,tecnicas,paginas").split(","): await call(q)
	print("LOG TOTAL falhas: ", mal)

func arquetipo():
	var c := CharacterClassData.de(p.heroi)
	var somas := TODOS.map(func(q: String) -> int: return CharacterClassData.de(q).atributos().values().reduce(func(a: int, b: int) -> int: return a + b))
	ve("todos somam 50 pontos", somas == [50, 50, 50, 50], str(somas))
	var iguais := {}
	for q in TODOS: iguais[str(CharacterClassData.de(q).atributos())] = 1
	ve("nenhum é igual a outro", iguais.size() == 4)
	var donos := {}
	for q in TODOS:
		for s in CharacterClassData.de(q).unique_signature_skills: donos[s.chave()] = donos.get(s.chave(), 0) + 1
	ve("cada habilidade tem um só dono", donos.values().all(func(n: int) -> bool: return n == 1), str(donos.size()))
	ve("sai vestido do ofício", c.equipamento.keys().all(func(k: String) -> bool: return p.eq.has(k) and p.eq[k].n == c.equipamento[k][1]), str(p.eq.keys()))
	ve("a vida vem do vigor", is_equal_approx(p.vida_max(), 20.0 + 9.0 * c.vigor + p.soma("vida")), "%d" % p.vida_max())
	ve("o traço e a progressão estão no Player", h.has_node("Traco") and h.has_node("Progressao") and h.traco.classe == c)
	ve("começa com a primeira habilidade", c.unique_signature_skills.filter(func(s: SkillNodeData) -> bool: return SkillTree.tem(p, s.chave())).size() == c.unique_signature_skills.filter(func(s: SkillNodeData) -> bool: return s.nivel == 1).size())
	var antes: int = p.poderes.size()
	p.ganha("xp", 99999)
	ve("as outras vêm com o nível", c.unique_signature_skills.all(func(s: SkillNodeData) -> bool: return SkillTree.tem(p, s.chave())), "nível %d, %d para %d" % [p.nivel(), antes, p.poderes.size()])
	var bons := true
	for q in TODOS:
		for id: String in SkillTree.nos(q):
			var n := SkillTree.no(q, id)
			if not IconesTinta.ONDE.has(n.desenho()) or n.titulo() == "" or n.texto() == "": bons = false; print("LOG nó mal feito ", id)
	ve("todos os nós têm nome, texto e ícone", bons)

func arvore():
	var pr: CharacterProgression = h.progressao
	p.xp = 0; p.talentos = []; p.lumes = 9; p.acerta_soma()
	ve("sem o primeiro não há segundo", not pr.aprende("vida2") and SkillTree.falta(p, "vida2").begins_with("Primeiro"), SkillTree.falta(p, "vida2"))
	var v: float = h.vida_max
	ve("o primeiro acende-se", pr.aprende("vida1") and p.lumes == 8)
	ve("e conta logo na vida", is_equal_approx(h.vida_max, v + 15.0), "%d para %d" % [v, h.vida_max])
	ve("não se acende duas vezes", not pr.aprende("vida1") and p.lumes == 8)
	ve("o segundo espera pelo nível", not pr.aprende("vida2") and "nível" in SkillTree.falta(p, "vida2"), SkillTree.falta(p, "vida2"))
	p.xp = 99999
	ve("com nível abre", pr.aprende("vida2"))
	p.lumes = 0
	ve("sem lumes não", not pr.aprende("vida3") and "lume" in SkillTree.falta(p, "vida3"))
	p.pontos = 1; var f: float = p.forca()
	ve("um ponto sobe um atributo", pr.sobe("forca") and p.pontos == 0 and p.forca() > f and not pr.sobe("forca"))
	p.lumes = 99
	for q in 6:
		for id: String in SkillTree.nos(p.heroi): pr.aprende(id)
	var faltam: Array = SkillTree.nos(p.heroi).keys().filter(func(id: String) -> bool: return not SkillTree.tem(p, id))
	ve("a árvore toda acende-se", faltam.is_empty(), "%d nós, faltam %s" % [SkillTree.nos(p.heroi).size(), faltam])
	ve("defesa com teto", p.defesa() <= 0.65, "%.2f" % p.defesa())

func selo():
	var conj: bool = p.conjura(); var pr: CharacterProgression = h.progressao
	p.xp = 99999; p.talentos = []; p.lumes = 50
	ve("o ramo do Verbo só para quem conjura", SkillTree.ramos(p.heroi).any(func(b: SkillBranchData) -> bool: return b.id == &"verbo") == conj)
	ve("acender o Verbo", pr.aprende("v1") == conj, SkillTree.falta(p, "v1"))
	p.talentos = ["v1", "v2"]
	ve("nem escrito à mão conta", p.sabe("v2") == conj)
	var de_outro: String = "br1" if p.heroi != "brites" else "fe1"
	ve("a melhoria de outro ofício não é tua", not pr.aprende(de_outro) and SkillTree.falta(p, de_outro) == "Não é do teu ofício")
	j.painel._aba = j.painel.ABAS.find("Árvore"); j.painel.pausa(); await r.q(3)
	var v: Array = j.painel._pag.itens.filter(func(q: Dictionary) -> bool: return q.ramo == "verbo")
	ve("na página, o ramo está selado ou aberto", v.size() == (5 if conj else 1) and (v[0].no != null) == conj)
	if not conj:
		var tinha: int = p.lumes; j.painel._escolha = j.painel._pag.itens.find(v[0]); j.painel._faz(j.painel._escolha); await r.q(2)
		ve("carregar no ramo selado não faz nada", p.lumes == tinha)
	j.painel._retoma(); p.talentos = []; p.acerta_soma()

func refaz():
	var pr: CharacterProgression = h.progressao
	p.xp = 99999; p.talentos = []; p.lumes = 4; p.moedas = 59; p.acerta_soma(); h.mede()
	var v: float = h.vida_max
	for id in ["vida1", "vida2", "l1"]: pr.aprende(id)
	ve("sem moedas não se refaz", not pr.refaz() and p.talentos.size() == 3)
	p.moedas = 60
	ve("refazer devolve os lumes", pr.refaz() and p.lumes == 4 and p.moedas == 0 and p.talentos.is_empty())
	ve("e tira o que tinha dado", is_equal_approx(h.vida_max, v))
	ve("as habilidades ficam", CharacterClassData.de(p.heroi).unique_signature_skills.all(func(s: SkillNodeData) -> bool: return SkillTree.tem(p, s.chave())))

func partidas():
	p.talentos = ["vida1"]; p.lumes = 2; p.atributos.resistencia = 3; p.acerta_soma()
	var d: Dictionary = JSON.parse_string(JSON.stringify(p.para_dicionario()))
	var n := Partida.de_dicionario(d)
	ve("vai e volta igual", n.talentos == ["vida1"] and n.lumes == 2 and int(n.atributos.resistencia) == 3 and is_equal_approx(n.vida_max(), p.vida_max()))
	d.talentos = ["l1", "v1", "v2"]; d.lumes = 1; d.atributos = {"vigor": 1, "folego": 2, "forca": 0, "fe": 0}
	n = Partida.de_dicionario(d)
	ve("de antes da árvore: lumes perdidos voltam", (n.lumes == 1 and n.talentos.size() == 3) if p.conjura() else (n.lumes == 3 and n.talentos == ["l1"] and n.voltaram == 2), "lumes %d" % n.lumes)
	ve("a resistência antiga vinha do fôlego", int(n.atributos.resistencia) == 2)

func livre() -> void:
	for i in 240:
		if h.fsm.livre(): return
		await r.physics_frame
func pesado() -> void:
	h.descansa(9.0); h.pede("pesado"); await r.seg(0.2); await livre(); await r.seg(0.5)

func traco():
	await limpo(); so([])
	match p.heroi:
		"brites":
			var i = poe(1.6); h.defende = true; h.estado = E.PARRY; h._invencivel = 0.0
			for k in 5:
				h.leva(4.0, i.global_position, false, i); h.cura_tudo(); h._invencivel = 0.0; h.defende = true; h.estado = E.PARRY
			ve("guardar ergue hastes até ao máximo", h.traco.n == 3, str(h.traco.n))
			ve("com hastes a guarda cobre as costas", h.traco.cobre_costas())
			h.defende = false; h.estado = E.IDLE; i.recolhe(); await r.q(2)
			var a = poe(4.7); var b = poe(6.6); await pesado()
			ve("o Pesado atira-as em fila", h.traco.n == 0 and a.vida < 9000 and b.vida < 9000, "%d %d" % [a.vida, b.vida])
		"fernao":
			var i = poe(1.7)
			for k in 5:
				i.vida = 9000.0; i.global_position = h.global_position + h.frente() * 1.7
				h.descansa(9.0); h.pede("golpe"); await r.seg(0.25); await livre()
			ve("golpes certeiros acendem brasas", h.traco.n >= 4, str(h.traco.n))
			h.traco._poe(3); var longe = poe(-4.2)
			await pesado()
			ve("com menos de cinco não rebenta", longe.vida == 9000.0 and h.traco.n > 0, str(h.traco.n))
			h.traco._poe(5); await pesado()
			ve("com cinco rebenta à volta e apaga-se", longe.vida < 9000.0 and h.traco.n == 0, "%d, ficam %d" % [longe.vida, h.traco.n])
		"mecia":
			var i = poe(1.8); h.pede("esquiva"); await r.q(1)
			for k in 20:
				if h.estado in [E.DODGE, E.QUICKSTEP]: break
				await r.physics_frame
			var v: float = h.vida; h.leva(20.0, i.global_position, true, i)
			ve("a esquiva por um triz junta uma gota", h.traco.n == 1 and h.vida == v, str(h.traco.n))
			ve("e assinala quem falhou", h.traco.sinais.has(i))
			await livre(); var i2 = poe(1.8, 1.0); h.fsm.t = 0.0
			ve("o sinal gasta-se numa pancada", h.traco.quebra(i) and not h.traco.sinais.has(i) and not h.traco.quebra(i2))
			h.traco._poe(3); var a = poe(6.0); i.recolhe(); i2.recolhe(); await pesado(); await r.seg(0.8)
			ve("o Pesado leva uma lança por gota", h.traco.n == 0 and a.vida < 9000.0, "%d" % a.vida)
		"gaspar":
			var i = poe(5.0)
			for k in 4: h.traco._calado = 0.0; h.traco.feitico_acertou()
			ve("feitiços que acertam acendem velas", h.traco.n == 3, str(h.traco.n))
			h._invencivel = 0.0; var v: float = h.vida; h.leva(30.0, i.global_position, true, i); var com: float = v - h.vida
			ve("uma vela apaga-se no lugar do golpe", h.traco.n == 2 and com > 0.0 and com < 30.0 * 0.45, "%.1f de 30" % com)
			h.cura_tudo(); h.estado = E.IDLE; await livre(); i.vida = 9000.0; await pesado(); await r.seg(1.0)
			ve("o círculo atira as velas", h.traco.n == 0 and i.vida < 9000.0, "%d" % i.vida)

func melhorias():
	match p.heroi:
		"brites":
			await limpo(); so(["br1"]); ve("br1: mais uma haste", h.traco.maximo() == 4)
			so(["br1", "br2"]); h.traco._poe(1); ve("br2: a guarda deixa passar metade", h.traco.passa_guarda() == 0.5); h.traco._poe(0); ve("br2: sem hastes não", h.traco.passa_guarda() == 1.0)
			so(["br3"]); h.traco._poe(2); h.fulgor = 0.0; h.traco.pesado_bateu(h.global_position, h.frente(), 10.0); ve("br3: cada haste dá fulgor", h.fulgor > 0.4, "%.2f" % h.fulgor)
			so(["br4"]); h.traco._poe(0); h.traco.guardou(ParryComponent.Aparo.PERFEITO); ve("br4: aparo perfeito enche tudo", h.traco.n == h.traco.maximo())
		"fernao":
			await limpo(); so(["fe1"]); h.traco.acertou(1, {"pesado": true}); ve("fe1: o Pesado acende duas", h.traco.n == 2)
			so(["fe3"]); h.traco._poe(5); ve("fe3: cada brasa corta 4 %", is_equal_approx(h.traco.recebe(100.0, null), 80.0))
			so(["fe2", "fe4"]); h.traco._poe(5); var i = poe(3.0); h.traco.pesado_bateu(h.global_position, h.frente(), 10.0); await r.seg(1.2)
			ve("fe2: quem lá estava arde", i.vida < 9000.0 - 70.0 * p.forca() - 1.0, "%d" % i.vida); ve("fe4: ficam duas brasas", h.traco.n == 2, str(h.traco.n))
		"mecia":
			await limpo(); var i = poe(3.0); var o = poe(3.0, 2.0)
			so([]); h.traco.assinala(i); var t: float = h.traco.sinais[i]; so(["me1"]); h.traco.assinala(i); ve("me1: o sinal dura o dobro", is_equal_approx(h.traco.sinais[i], t * 2.0))
			so(["me2"]); h.folego = 20.0; h.fsm.t = 0.0; h.traco._calado = 0.0; h.traco.esquivou_de(i); ve("me2: devolve o fôlego da esquiva", h.folego > 21.0, "%.0f" % h.folego)
			so(["me3", "me4"]); h.traco.sinais.clear(); h.traco.assinala(i); j.magia._descansos[p.mao[0]] = 5.0; h.traco.quebra(i)
			ve("me3: o sinal passa a quem está perto", h.traco.sinais.has(o)); ve("me4: adianta os feitiços", j.magia.descanso(p.mao[0]) < 3.3, "%.1f" % j.magia.descanso(p.mao[0]))
		"gaspar":
			await limpo(); so(["ga1"]); ve("ga1: mais uma vela", h.traco.maximo() == 4)
			var i = poe(3.0); so(["ga2"]); h.traco._poe(1); h.traco.recebe(10.0, i); await r.seg(1.2); ve("ga2: a vela apagada queima quem bateu", i.vida < 9000.0, "%d" % i.vida); i.recolhe()
			so(["ga3"]); h.traco._poe(3); h.vida = 30.0; await r.seg(1.5); ve("ga3: as velas curam devagar", h.vida > 31.0, "%.1f" % h.vida)
			so(["ga4"]); h.traco._poe(h.traco.maximo()); ve("ga4: com todas, o círculo abre já", h.traco.abre_ja())
	so([])

func tecnicas():
	p.xp = 99999; p.acerta_poderes()
	for s in CharacterClassData.de(p.heroi).unique_signature_skills:
		await limpo()
		var i := PowersRegistry.indice(s.tecnica); var q: Dictionary = PowersRegistry.de(i)
		var a = poe(3.6); var b = poe(5.2, 1.0); var c = poe(4.6, -1.2)
		if i not in p.mao: p.mao[0] = i
		h.alvo = a; h.preso = true; await livre();
		h.pede("casa%d" % (p.mao.find(i) + 1))
		var lancou := false; var mais := 0; var v0 := ""
		for k in (330 if s.tecnica != &"ultimo_turno" else 640): # o Último Turno só solta tudo aos nove segundos
			if j.magia.descanso(i) > 0.0 and not lancou: lancou = true
			if v0 == "" and j.magia.em_curso() > 0: v0 = str(j.magia._vivos[0].pos - h.global_position) if "_vivos" in j.magia else "?"
			mais = maxi(mais, j.magia.em_curso())
			await r.physics_frame
		var feriu: bool = a.vida < 9000 or b.vida < 9000 or c.vida < 9000
		var de_si: bool = s.tecnica in [&"brasa_no_ferro", &"couraca_quente"]
		ve("%s sai e faz o que diz" % q.nome, lancou and (feriu or de_si or q.get("dano", 1) == 0), "%s %d %d %d em curso %d" % [lancou, 9000 - a.vida, 9000 - b.vida, 9000 - c.vida, mais])
		if not feriu: print("LOG    ", v0, " alvo ", a.global_position - h.global_position, " ", a.ativo, " vida ", a.vida, " heroi ", h.estado)
		h.preso = false

func paginas():
	var i0 := 0
	for q in TODOS:
		j.painel._heroi(false, i0); i0 += 1; await r.q(4)
		var fora: Array = j.painel._alvos.filter(func(a: Array) -> bool: return not Rect2(Vector2.ZERO, j.painel.size).encloses(a[0]))
		ve("escolha de %s cabe no ecrã" % q, fora.is_empty() and j.painel._alvos.size() == 6, str(j.painel._alvos.size()))
	j.painel.fecha(); p.heroi = r.args()[2] if r.args().size() > 2 else "brites"; h.veste(p.heroi); j.camara.set_process(true)
	await j.muda_para(Vector3(-900, 0, 300), 1.5)
	p.xp = 99999; p.talentos = []; p.lumes = 3; p.acerta_soma()
	j.painel._aba = j.painel.ABAS.find("Árvore"); j.painel.pausa(); await r.q(4)
	var l: Array = []
	for t: Vector2i in [Vector2i(590, 1278), Vector2i(1280, 590)]: # iPhone 12, em pé e deitado: 390 x 844 pontos
		r.root.size = t; await r.q(6)
		var em_pe: bool = j.painel.de_pe(); var nome := "em pé" if em_pe else "deitado"
		l = j.painel._alvos.filter(func(a: Array) -> bool: return a[1] is int)
		ve(nome + ": todos os nós à vista", l.size() == j.painel._pag.itens.size() and em_pe == (t.y > t.x), "%d em %s" % [l.size(), j.painel.size])
		var menor := INF; var pisa := 0
		for a in l:
			menor = minf(menor, minf(a[0].size.x, a[0].size.y))
			for b in l:
				if a[1] < b[1] and (a[0] as Rect2).grow(-9).intersects((b[0] as Rect2).grow(-9)): pisa += 1
		menor /= minf(j.painel.size.x, j.painel.size.y) / 390.0
		ve(nome + ": alvos com 44 pontos, sem se pisarem", menor >= 44.0 and pisa == 0, "%.1f pontos, %d" % [menor, pisa])
	var k: int = j.painel._pag.itens.find(j.painel._pag.itens.filter(func(q: Dictionary) -> bool: return q.no != null and q.no.id == &"vida1")[0])
	for a in l:
		if a[1] == k: j.painel._toca((a[0] as Rect2).get_center())
	ve("o dedo só escolhe", j.painel._escolha == k and p.lumes == 3)
	j.painel._faz(k); await r.q(3)
	ve("o botão acende", "vida1" in p.talentos and p.lumes == 2 and j.painel._escolha == k)
	var e: int = j.painel._escolha
	var vistos := {}
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		for n in 14:
			j.painel._escolha = j.painel._ao_lado(d, j.painel._pag.itens.size()); vistos[j.painel._escolha] = 1; await r.q(1)
	ve("anda-se com o controle", vistos.size() > 12, str(vistos.size()))
	j.painel._escolha = e; j.painel._retoma()
