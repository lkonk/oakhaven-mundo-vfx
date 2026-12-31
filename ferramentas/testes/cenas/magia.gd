extends RefCounted
## A magia da Etapa 3: quem pode, as casas com recarga, o ataque básico, as categorias, a guarda mágica, os objetos, as habilidades e os consumíveis.
## Argumentos: herói e partes (classe,casas,basico,controle,forca,guarda,barris,tecnicas,itens,guarda_partida,sela; por omissão as da classe).
var r; var j; var h; var p
var mal := 0
const E = CombatFSM.E
func ve(n: String, sim: bool, mais := "") -> void:
	if not sim: mal += 1
	print("LOG ", "ok   " if sim else "FALHA ", n, " ", mais)
func I(id: String) -> int:
	return PowersRegistry.indice(id)
func poe(frente := 6.0, lado := 0.0, quem := "afogado", vida := 9000.0):
	var q: Vector3 = h.global_position + h.frente() * frente + h.global_basis.x * lado
	var i = j._nasce(quem, q.x, q.z, "prova")
	i._poe_guarda(""); i.vida = vida; i.vida_cheia = vida; i.sobe = 0.0
	return i
func limpo(onde := Vector3(322, 40, 560), rumo := 1.5) -> void:
	j.mestre.recolhe_tudo(); j.magia.limpa(); j.magia._descansos.clear(); j.magia._folego = 0.0
	h.cura_tudo(); h.fsm.larga(); h.fsm.gasta(); h.defende = false; h.fulgor = 3.0; h.fsm.desfaz_laco()
	j.hud.comandos.vara = Vector2.ZERO
	h.global_position = j.no_chao(onde); h.velocity = Vector3.ZERO; h.rotation.y = rumo; j.camara.giro = rumo
	h.estado = E.IDLE; h.figura.solta_acao(0.05)
	await r.q(3)
func livre() -> void:
	for i in 240:
		if h.fsm.livre(): return
		await r.physics_frame
## Põe um feitiço na primeira casa e lança-o pelo caminho do jogador.
func lanca(id: String) -> void:
	var i := I(id)
	if i not in p.poderes: p.poderes.append(i)
	p.mao[0] = i; h.descansa(9.0)
	h.pede("casa1")
	for k in 40:
		if j.magia.descanso(i) > 0.0: return
		await r.physics_frame
func corre():
	p = Partida.new(); p.heroi = r.args()[2] if r.args().size() > 2 else "gaspar"; p.xp = 99999; p.dia = 1
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	p.relogio = 9999.0; h = j.heroi; j.impacto.ligado = false
	await j.muda_para(Vector3(322, 0, 560), 1.5)
	var magico: bool = CharacterClassData.de(p.heroi).can_use_magic
	var partes: String = r.args()[3] if r.args().size() > 3 else ("classe,casas,basico,controle,forca,guarda,barris,gravar,sela" if magico else "classe,tecnicas,itens,barris,gravar,sela")
	for q in partes.split(","): await call(q)
	print("LOG TOTAL falhas: ", mal)

func classe():
	await limpo()
	var c := CharacterClassData.de(p.heroi)
	var magico: bool = p.heroi in ["gaspar", "mecia"]
	ve("can_use_magic certo", h.caster.can_use_magic() == magico and h.assinatura.ativo() != magico and c.can_use_magic == magico)
	ve("nós na cena", h.has_node("SpellCaster") and h.has_node("Assinatura") and h.has_node("StateMachine/Conjura"))
	var tipos: Array = p.poderes.filter(func(i: int) -> bool: return i in p.mao).map(func(i: int) -> String: return PowersRegistry.tipo(i))
	ve("na mão só o que a classe pode", tipos.all(func(t: String) -> bool: return t == ("feitico" if magico else "tecnica")), str(p.poderes))
	ve("quatro casas cheias", p.mao.size() == 4, str(p.mao.map(func(i: int) -> String: return PowersRegistry.de(i).id)))
	var antes: int = p.poderes.size()
	p.aprende(I("sol_cativo"))
	ve("aprender um feitiço", (p.poderes.size() > antes) == magico)
	p.aprende(I("bigorna"))
	ve("habilidade alheia não se aprende", (I("bigorna") in p.poderes) == (p.heroi == "fernao"))
	if not magico:
		var i = poe(6.0); ve("conjurar está fechado", not h.caster.conjura(0) and not h.caster.basico() and j.magia.em_curso() == 0 and i.vida == 9000.0)

func casas():
	await limpo()
	for k in 4:
		await limpo(); h.fulgor = 0.0; poe(6.0)
		var i: int = p.mao[k]
		h.pede("casa%d" % (k + 1)); await r.q(3)
		var est: bool = h.estado == E.CAST
		await livre()
		ve("casa %d: %s" % [k + 1, PowersRegistry.de(i).id], est and j.magia.descanso(i) > 0.1, "faltam %.1f s de %.1f" % [j.magia.segundos(i), PowersRegistry.recarga(i)])
	var a: int = p.mao[0]; await limpo(); poe(6.0); await lanca(PowersRegistry.de(a).id); await livre()
	var n: int = j.magia.em_curso(); h.pede("casa1"); await r.q(5)
	ve("a recarregar não sai outra vez", h.estado != E.CAST or j.magia.em_curso() <= n)
	ve("as outras casas estão livres", j.magia.livre(p.mao[1]))
	var caro := -1
	for i in PowersRegistry.TOTAL:
		if PowersRegistry.tipo(i) == "feitico" and PowersRegistry.custo(i) == 3: caro = i; break
	await limpo(); h.fulgor = 0.0; p.poderes.append(caro); var guardada: int = p.mao[0]; p.mao[0] = caro
	h.pede("casa1"); await r.q(5); var nega: bool = j.magia.em_curso() == 0
	h.fulgor = 3.0; await livre(); h.pede("casa1"); await r.q(16)
	ve("o de três gemas pede fulgor", nega and j.magia.em_curso() > 0 and h.fulgor < 0.5, PowersRegistry.de(caro).id)
	p.mao[0] = guardada; p.poderes.erase(caro); await livre()

func basico():
	await limpo(); var i = poe(7.0); h.fulgor = 0.0
	var t0: int = Engine.get_physics_frames()
	var no_ar := false
	for k in h.caster.classe.basico_serie:
		h.pede("poder"); await r.q(2); print("LOG passo ", h.caster.passo, " estado ", h.estado, " vida ", i.vida, " males ", i.males)
		for q in 60:
			if h.estado != E.CAST or h.fsm.t > h.get_node("StateMachine/Conjura")._corta_em: break
			await r.physics_frame
	for q in 60:
		await r.physics_frame
		no_ar = no_ar or i._alto > 0.4
	var seg := (Engine.get_physics_frames() - t0) / float(Engine.physics_ticks_per_second)
	ve("série de lumes sem recarga nem fulgor", i.vida < 9000.0 and h.fulgor >= 0.0, "dano %d em %.1f s" % [9000 - i.vida, seg])
	ve("o último levanta do chão", no_ar)
	await limpo(); i = poe(1.8); h.pede("poder"); await r.q(9); h.pede("golpe"); var bateu := false
	for q in 60: await r.physics_frame; bateu = bateu or h.estado == E.ATTACK
	ve("o lume emenda no golpe", bateu, "laço %d" % h.fsm.laco)
	await livre()

func controle():
	await limpo(); var i = poe(6.0); await lanca("mao_que_ergue")
	var alto := 0.0
	for q in 70: await r.physics_frame; alto = maxf(alto, i._alto)
	ve("Bolha do Fundo levita", alto > 1.0, "%.1f m" % alto)
	var v0: float = i.vida; h.global_position = j.no_chao(i.global_position - h.frente() * 1.7); await livre(); h.pede("golpe"); await r.seg(0.5)
	ve("a arma bate em quem está no ar", i.vida < v0, "%d" % (v0 - i.vida))
	await limpo(); i = poe(9.0); await lanca("arpao_de_mare"); await r.seg(0.9)
	ve("Âncora de Arrasto traz à ponta da arma", i.longe_de(h) < 3.6, "de 9.0 para %.1f m" % i.longe_de(h))

func forca():
	await limpo(); var i = poe(4.0); var de: Vector3 = i.global_position; await lanca("coice_de_ar"); await r.seg(1.3)
	ve("Aríete de Vento arremessa", i.global_position.distance_to(de) > 4.0, "%.1f m" % i.global_position.distance_to(de))
	await limpo(); i = poe(3.2); var b = poe(7.5, 0.0, "lanceiro"); await lanca("coice_de_ar"); await r.seg(1.2)
	ve("quem voa fere quem apanha", b.vida < 9000.0, "o de trás perdeu %d, o que voou %d" % [9000 - b.vida, 9000 - i.vida])
	# contra uma parede
	await limpo(); i = poe(3.0); await lanca("coice_de_ar"); await r.seg(1.2); var solto: float = 9000 - i.vida
	await limpo(); i = poe(3.0)
	var parede := StaticBody3D.new(); var f := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(9, 5, 0.6); f.shape = x; parede.add_child(f); parede.collision_layer = 1; j.add_child(parede)
	parede.rotation.y = h.rotation.y; parede.global_position = i.global_position + h.frente() * 3.0 + Vector3(0, 2, 0); await r.q(2)
	await lanca("coice_de_ar")
	for q in 10: await r.seg(0.1); pass
	ve("contra a parede dói mais", 9000 - i.vida > solto * 1.2, "%d contra %d" % [9000 - i.vida, solto]); parede.queue_free()

func guarda():
	for par in [["controle", "arpao_de_mare"], ["forca", "coice_de_ar"], ["dano", "centelha"]]:
		await limpo(); var i = poe(5.0); i._poe_guarda(par[0]); i.vida = 9000.0
		h.global_position = j.no_chao(i.global_position - h.frente() * 1.7); h.pede("golpe"); await r.seg(0.5); await livre()
		var arma: float = 9000 - i.vida; var firme: bool = i.guarda != ""
		await limpo(); i = poe(5.0); i._poe_guarda(par[0]); await lanca(par[1])
		var partiu := false
		for q in 90: await r.physics_frame; partiu = partiu or i.guarda == ""
		print("LOG q %.2f vida %d dist %.1f descanso %.2f vivos %d" % [i.guarda_q, i.vida, i.longe_de(h), j.magia.descanso(I(par[1])), j.magia.em_curso()])
		ve("guarda de %s: %s parte-a" % par, firme and partiu, "a arma só passou %d" % arma)
		await limpo(); i = poe(5.0); i._poe_guarda(par[0]); var troca: String = {"controle": "centelha", "forca": "arpao_de_mare", "dano": "coice_de_ar"}[par[0]]
		await lanca(troca); await r.seg(0.8)
		ve("   e %s sozinho não" % troca, i.guarda != "", "resta %.2f" % i.guarda_q)

func barris():
	var O = j.objetos
	var chega := func(peca: String, d: float, lado := 0.0):
		var q: Vector3 = h.global_position + h.frente() * d + h.global_basis.x * lado
		return O.poe(peca, j.no_chao(q) + Vector3(0, 0.52, 0), 0.0, "prova")
	await limpo(); O.recolhe_tudo(); var o = chega.call("barril_solto", 1.7); await r.q(10); var de: Vector3 = o.global_position
	if p.heroi != "gaspar": # o pesado do cajado é um círculo, não uma pancada
		h.pede("golpe" if p.heroi == "mecia" else "pesado"); await r.seg(1.2) # o pesado da lança é um arremesso
		ve("uma pancada atira o barril", not o.visible or o.global_position.distance_to(de) > 0.6, "%.1f m" % o.global_position.distance_to(de))
	await livre(); await limpo(); O.recolhe_tudo(); var i = poe(6.0); o = chega.call("caixote", 3.0); await r.q(8)
	if h.caster.can_use_magic(): await lanca("coice_de_ar")
	else: O.atira(o, h.frente() * 14.0 + Vector3(0, 2.0, 0))
	await r.seg(1.0)
	ve("o caixote atirado fere e parte-se", i.vida < 9000.0 and not o.visible, "%d" % (9000 - i.vida))
	await limpo(); O.recolhe_tudo(); i = poe(7.0); var b = poe(7.0, 2.4); o = chega.call("barril_breu", 6.0, 0.9); await r.q(8)
	if h.caster.can_use_magic(): await lanca("centelha")
	else: O._parte(o)
	await r.seg(1.0)
	ve("o barril de breu rebenta e queima à volta", not o.visible and i.vida < 8980.0 and b.vida < 8980.0, "%d e %d" % [9000 - i.vida, 9000 - b.vida])
	if h.caster.can_use_magic():
		await limpo(); O.recolhe_tudo(); poe(6.0); o = chega.call("barril_solto", 5.4, 0.6); await r.q(8); await lanca("mao_que_ergue"); await r.seg(0.9)
		ve("a Mão levanta o barril", o.global_position.y > j.no_chao(o.global_position).y + 1.0, "%.1f m" % (o.global_position.y - j.no_chao(o.global_position).y))
	O.recolhe_tudo()

func tecnicas():
	for k in 4:
		await limpo(); var i: int = p.mao[k]; var id: String = PowersRegistry.de(i).id
		var l := [poe(2.6), poe(3.0, 1.2), poe(6.5)]
		var f0: float = h.fulgor; var v0: float = h.vida
		h.pede("casa%d" % (k + 1)); var est := false
		for q in 24:
			await r.physics_frame; est = h.estado == E.CAST
			if est: break
		while est and j.magia._vivos.is_empty() and h.estado == E.CAST: await r.physics_frame
		var f1: float = h.fulgor
		var arma_foi := false
		for q in int((PowersRegistry.duracao(i) + 0.4) * Engine.physics_ticks_per_second):
			await r.physics_frame; h.folego = h.folego; arma_foi = arma_foi or not h.figura.arma.visible
			for x in l: x.global_position.y = x.global_position.y
		await livre()
		var dano := 0.0
		for x in l: dano += 9000.0 - x.vida
		ve("casa %d: %s" % [k + 1, id], est and dano > 0.0 and f0 - f1 >= PowersRegistry.custo(i) - 0.01 and h.figura.arma.visible, "dano %d, vida %d, arma saiu da mão %s, conjura %s, fulgor %.2f para %.2f" % [dano, h.vida - v0, arma_foi, est, f0, f1])
	await limpo(); h.fulgor = 0.0; poe(3.0); h.pede("casa1"); await r.q(5)
	ve("sem fulgor não sai", h.estado != E.CAST)
	await limpo(); var g = poe(2.4); g._poe_guarda("controle"); h.pede("casa1"); await r.seg(0.9)
	ve("a habilidade parte qualquer guarda", g.guarda == "")
	if p.heroi == "fernao":
		await limpo(); var i = poe(5.0); await livre(); h.pede("casa2"); await r.seg(1.2); await livre()
		h.global_position = j.no_chao(i.global_position - h.frente() * 1.7); i.males.clear(); h.pede("golpe"); await r.seg(0.6)
		ve("Brasa no Ferro: a pancada pega fogo", i.males.has("queima"), str(i.males.keys()))
	await limpo(); p.xp = 0; var sabia: Array = p.poderes.duplicate(); var mao: Array = p.mao.duplicate(); p.poderes.clear(); p.mao.clear(); p.acerta_poderes()
	ve("no nível 1 só há uma habilidade", p.poderes.size() == 1, str(p.poderes)); h.pede("casa3"); await r.q(4); ve("a trancada não sai", h.estado != E.CAST)
	p.xp = 99999; p.poderes.assign(sabia); p.mao.assign(mao)

func itens():
	h.assinatura.repoe()
	for k in 3:
		await limpo(); p.item = k; var i: int = h.assinatura.item(); var l := [poe(3.0), poe(3.4, 0.8)]
		var n: int = h.assinatura.quantos(); h.pede("poder"); await r.q(4); var est: bool = h.estado == E.CAST; await r.seg(1.6)
		var dano := 0.0
		for x in l: dano += 9000.0 - x.vida
		ve("consumível %s" % PowersRegistry.de(i).id, est and h.assinatura.quantos() == n - 1 and dano > 0.0, "dano %d, sobram %d" % [dano, h.assinatura.quantos()])
		await livre()
	p.itens[PowersRegistry.de(h.assinatura.item()).id] = 0; await limpo(); p.itens[PowersRegistry.de(h.assinatura.item()).id] = 0; h.pede("poder"); await r.q(4)
	ve("acabado, não sai", h.estado != E.CAST); h.assinatura.repoe()
	ve("a fogueira repõe", h.assinatura.quantos() > 0); var antes: int = p.item; j._acao("troca", true); ve("trocar de consumível", p.item != antes)

func gravar():
	p.item = 1; if h.assinatura.ativo(): p.itens["punhado_de_sal"] = 1
	var q := Partida.de_dicionario(JSON.parse_string(JSON.stringify(p.para_dicionario())))
	ve("a partida guarda casas e consumíveis", q.mao == p.mao and q.item == p.item and q.itens.keys() == p.itens.keys() and int(q.itens.get("punhado_de_sal", 1)) == int(p.itens.get("punhado_de_sal", 1)), "%s %s" % [q.mao, q.itens])
	# uma partida de antes da Etapa 3: 43 poderes à mistura e nenhum consumível
	var d: Dictionary = p.para_dicionario(); d.erase("itens"); d.erase("item"); d.poderes = [0, 3, 12, 20]; d.mao = [0, 3, 12, 20]; d.poder = 3
	q = Partida.de_dicionario(JSON.parse_string(JSON.stringify(d))); q.acerta_poderes()
	ve("partida antiga abre certa para a classe", q.mao.size() >= 1 and q.mao.all(func(i: int) -> bool: return PowersRegistry.serve(i, q.heroi)) and q.poder in q.mao, "%s poder %d" % [q.mao, q.poder])

func sela():
	await limpo(Vector3(-300, 40, 760), 0.6); await j.muda_para(Vector3(-300, 0, 760), 0.6)
	j.montaria.poe(h.global_position + Vector3(1.5, 0, 0), 0.6); await r.q(4); h.monta(); await r.seg(0.9)
	ve("a cavalo", h.estado == E.RIDE)
	var i = j._nasce("afogado", h.global_position.x - sin(0.6) * 8.0, h.global_position.z - cos(0.6) * 8.0, "prova"); i._poe_guarda(""); i.vida = 9000.0; i.vida_cheia = 9000.0
	h.pede("poder"); await r.q(3); var gesto: String = h.montado.gesto; await r.seg(0.9)
	ve("lume na sela só para quem conjura", (gesto == "poder") == h.caster.can_use_magic(), "gesto '%s', dano %d" % [gesto, 9000 - i.vida]) # os outros atiram o consumível
	i.vida = 9000.0; j.magia._descansos.clear(); j.magia._folego = 0.0; h.pede("casa1"); await r.seg(1.0)
	ve("casa na sela", (j.magia.descanso(p.mao[0]) > 0.0) == h.caster.can_use_magic(), "estado %d" % h.estado)
