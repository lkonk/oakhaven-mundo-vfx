extends RefCounted
## O corpo a corpo da Etapa 2: nós, quickstep e rolamento, HitBox e HurtBox, rally, formas da arma, aparo e execução.
## Argumentos: herói (brites por omissão) e parte (nos, esquivas, caixas, rali, formas, aparos, executa; tudo por omissão).
var r; var j; var h; var p
var mal := 0
const E = CombatFSM.E
func ve(n: String, sim: bool, mais := "") -> void:
	if not sim: mal += 1
	print("LOG ", "ok   " if sim else "FALHA ", n, " ", mais)
## Um inimigo quieto à frente do herói (metros à frente e ao lado). Só se mexe com `vivo`.
func poe(frente := 1.8, lado := 0.0, quem := "lanceiro", vivo := false):
	var q: Vector3 = h.global_position + h.frente() * frente + h.global_basis.x * lado
	var i = j._nasce(quem, q.x, q.z, "prova")
	i.vida = 9000.0; i.vida_cheia = 9000.0
	i.set_physics_process(vivo)
	return i
func limpo() -> void:
	j.mestre.recolhe_tudo(); h.cura_tudo(); h.fsm.larga(); h.fsm.gasta(); h.defende = false; h._invencivel = 0.0; h.aprumo = h.aprumo_max
	for i in j.mestre.todos: i.set_physics_process(true)
	j.hud.comandos.vara = Vector2.ZERO
	h.global_position = j.no_chao(Vector3(66, 40, 178)); h.velocity = Vector3.ZERO; h.rotation.y = 0.0; j.camara.giro = 0.0
	await r.q(3)
func livre() -> void:
	for i in 200:
		if h.fsm.livre(): return
		await r.physics_frame
func corre():
	p = Partida.new(); p.heroi = r.args()[2] if r.args().size() > 2 else "brites"; p.xp = 300
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	p.relogio = 9999.0; h = j.heroi; j.impacto.ligado = false # a pausa conta no relógio de verdade; aqui os quadros correm mais depressa
	await j.muda_para(Vector3(66, 0, 178), 0.0); j.mestre.process_mode = Node.PROCESS_MODE_INHERIT
	var partes: String = r.args()[3] if r.args().size() > 3 else "nos,esquivas,caixas,rali,formas,aparos,executa"
	for q in partes.split(","): await call(q)
	print("LOG TOTAL falhas: ", mal)
func nos():
	var falta := []
	for n in ["Corpo", "HurtBox", "HitBox", "Aparo", "Rally", "FormaDaArma", "StateMachine/Rolamento", "StateMachine/Quickstep", "StateMachine/Golpe", "StateMachine/Aparo", "StateMachine/Execucao", "StateMachine/Transformacao"]:
		if not h.has_node(n): falta.append(n)
	ve("a cena do herói tem os nós todos", falta.is_empty() and h is CharacterBody3D, str(falta))
	ve("AnimationTree com máquina de estados", h.figura.arvore is AnimationTree and h.figura.estado_da_arvore() == &"livre", h.figura.estado_da_arvore())
func esquivas():
	await limpo()
	var de: Vector3 = h.global_position
	h.pede("esquiva"); await r.q(3)
	ve("sem mira: rolamento", h.estado == E.DODGE and h._invencivel > 0.2, "estado %d" % h.estado)
	await livre(); var rolou: float = (h.global_position - de).length()
	await limpo(); var i = poe(4.0); h.fsm.prende(i); await r.q(8)
	ve("com mira a árvore passa a 'mira'", h.figura.estado_da_arvore() == &"mira", h.figura.estado_da_arvore())
	j.hud.comandos.vara = Vector2(1, 0); await r.seg(0.7)
	var d: Vector3 = (i.global_position - h.global_position) * Vector3(1, 0, 1)
	ve("anda de lado com o peito no alvo", h.frente().angle_to(d.normalized()) < 0.35 and h.figura.velocidade > 2.0, "%.2f rad a %.1f m/s" % [h.frente().angle_to(d.normalized()), h.figura.velocidade])
	for v in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2.ZERO]:
		await limpo(); i = poe(6.0); h.fsm.prende(i); await r.q(4)
		var f: float = h.folego; j.hud.comandos.vara = v; await r.q(1); de = h.global_position; var b: Basis = h.global_basis
		h.pede("esquiva"); await r.q(3); var est: int = h.estado; var tocavel: bool = h._invencivel > 0.1; var arv: StringName = h.figura.estado_da_arvore()
		j.hud.comandos.vara = Vector2.ZERO; await livre()
		var foi: Vector3 = (h.global_position - de) * b; var quer: Vector2 = v if v != Vector2.ZERO else Vector2(0, 1)
		ve("quickstep %s" % v, est == E.QUICKSTEP and arv == &"passo" and tocavel and Vector2(foi.x, foi.z).normalized().dot(quer) > 0.8 and foi.length() > 1.8 and f - h.folego < 14.0, "%.1f m (rolar %.1f)" % [foi.length(), rolou])
	await limpo(); h.fsm.prende(poe(5.0)); h.pede("esquiva"); await r.q(3); var antes: float = h.vida
	h.leva(20.0, h.global_position + h.frente(), false); ve("i-frames no começo do passo", h.vida == antes)
	await r.seg(0.32); h.leva(20.0, h.global_position + h.frente(), false); ve("e acabam antes do fim", h.vida < antes)
func caixas():
	await limpo()
	var perto = poe(1.8); var tras = poe(-1.9); var longe = poe(7.5); await r.q(3)
	var g: Dictionary = h.ficha.combo[0]
	if float(g.raio) > 0.0:
		h.pede("golpe"); await r.seg(0.7)
		ve("a HitBox fere à frente, uma vez, e só à frente", perto.vida < 9000.0 and tras.vida == 9000.0 and longe.vida == 9000.0, "%.0f %.0f %.0f" % [perto.vida, tras.vida, longe.vida])
		await livre(); await limpo(); var tarde = poe(1.6); await r.q(3)
		var fora: Vector3 = tarde.global_position + Vector3(0, 0, -9); var dentro: Vector3 = tarde.global_position; tarde.global_position = fora; await r.q(2)
		h.sentido = h.frente(); h.golpe._peso = 10.0; h.golpe.atual = g
		var n: int = h.hitbox.abre(h.global_position, 2.9, h.frente(), 130.0, 0.2); tarde.global_position = dentro; await r.q(4)
		ve("quem entra com ela aberta também leva, uma vez", n == 0 and h.hitbox.tocados() == 1 and absf(9000.0 - tarde.vida) < 40.0, "%d %.0f" % [n, tarde.vida])
		await r.seg(0.3); ve("fecha-se sozinha", not h.hitbox.aberta)
	await limpo(); var i = poe(1.7, 0.0, "afogado"); await r.q(2); var v: float = h.vida
	i.estado = InimigoCalcada.E.GOLPE; i._golpe = i.ficha.golpes[0]; i._bate(h)
	ve("a HitBox do inimigo encontra a HurtBox do herói", h.vida < v, "%.0f de %.0f" % [h.vida, v])
	await limpo(); i = poe(1.7, 0.0, "afogado"); h.descansa(1.0); await r.q(2); v = h.vida
	i.estado = InimigoCalcada.E.GOLPE; i._golpe = i.ficha.golpes[0]; i._bate(h); ve("e os i-frames passam por ela", h.vida == v)
	i._morre(); await r.q(2); ve("morto já não é alvo", h.hitbox.abre(h.global_position, 3.0, h.frente()) == 0); h.hitbox.fecha()
func rali():
	await limpo(); poe(1.7); await r.q(3)
	h.leva(30.0, h.global_position + h.frente(), false); var v: float = h.vida; var g: float = h.rally.guardado
	ve("levar guarda vida para o rally", g > 1.0 and g < h.vida_max - v + 0.01, "%.1f" % g)
	h._repouso = 0.0; h.oficio.acerta(j.mestre.vivos()[0], 20.0, h.global_position)
	ve("bater traz parte de volta", h.vida > v and h.rally.guardado < g, "+%.1f" % (h.vida - v))
	h.rally.perdeu(40.0); await r.seg(3.4); ve("passado o tempo, perde-se", h.rally.guardado == 0.0)
func formas():
	await limpo()
	var curta: float = h.figura.lamina().y; var antes: Dictionary = h.ficha.combo[0]
	h.pede("forma"); await r.seg(0.7)
	ve("muda a forma parado", h.forma.pesada() and h.ficha.combo[0] != antes and absf(h.figura.lamina().y - curta) > 0.03, "%s, ponta %.2f para %.2f m" % [h.forma.nome(), curta, h.figura.lamina().y])
	poe(1.9); await r.q(2); await livre(); h.pede("golpe"); await r.q(3); ve("bate na forma pesada", h.estado == E.ATTACK and h.golpe.atual.get("firme", false) == h.forma.dados.firme)
	for i in 60:
		if h.golpe.bateu > 0: break
		await r.physics_frame
	var alvo = j.mestre.vivos()[0]; var vv: float = alvo.vida
	h.pede("forma"); await r.q(12)
	ve("transforma a meio da série", h.estado == E.ATTACK and h.golpe.atual.get("troca", false) and not h.forma.pesada())
	h.fsm.gasta(); await r.seg(0.55); ve("e esse golpe fere", alvo.vida < vv)
	await livre(); var ruins := []
	for q in ["brites", "fernao", "mecia", "gaspar"]:
		p.heroi = q; h.veste(q)
		for f in [""] + ArmasLivres.LISTA:
			var base: Dictionary = DadosCalcada.HEROIS[q].duplicate() if f == "" else ArmasLivres.ficha(DadosCalcada.HEROIS[q], f)
			var peca: String = Elenco.LISTA[q].arma if f == "" else f
			h.figura.empunha(peca, f == "adagas"); h.ficha = h.forma.pega(peca, base)
			if h.forma.dados == null: ruins.append(peca + " sem forma"); continue
			for vez in 2:
				h.transforma()
				for g in h.ficha.combo + [h.ficha.pesado, h.ficha.investe, h.forma.golpe_de_troca()]:
					if not h.figura.arvore.has_animation(g.a) or float(g.dano) < 0.0 or not (g.has("tiro") or g.has("circulo") or float(g.raio) > 1.5): ruins.append("%s/%s %s" % [q, peca, g.a])
			await r.q(1)
	ve("as onze armas têm as duas formas, nos quatro heróis", ruins.is_empty(), str(ruins))
	p.heroi = r.args()[2] if r.args().size() > 2 else "brites"; h.veste(p.heroi)
func aparos():
	for c in [["perfeito", 0.05, true, true], ["normal", 0.24, true, false], ["bloqueio", 0.7, false, false]]:
		await limpo(); var i = poe(1.8, 0.0, "lanceiro", true); i.estado = InimigoCalcada.E.RODEIA; i._espera = 9.0; await r.q(3)
		h.tempo_aparo._baixou = 9.0; h.defende = true; await r.seg(c[1])
		var v: float = h.vida; var ap: float = h.aprumo; var fo: float = h.folego; h._invencivel = 0.0
		h.leva(20.0, i.global_position, false, i)
		ve("aparo %s" % c[0], h.estado == E.PARRY and (h.vida == v) == c[2] and (i.exposto > 0.0) == c[3] and (h.aprumo < ap) == not c[3] and (h.folego < fo) == (c[0] == "normal"), "vida %.0f aprumo %.0f->%.0f exposto %.1f" % [h.vida - v, ap, h.aprumo, i.exposto])
		h.defende = false; await r.seg(0.5)
	await limpo(); for n in 5: h.defende = true; await r.seg(0.1); h.defende = false; await r.seg(0.3)
	h.defende = true; await r.q(4); ve("martelar o botão encolhe a janela", h.tempo_aparo.janela_perfeita(0.26) < 0.08); h.defende = false; await r.seg(0.6)
	await limpo(); h.rotation.y = 0.0; h.defende = true; await r.q(2); var vi: float = h.vida; h.leva(15.0, h.global_position - h.frente(), false); ve("pelas costas não há guarda", h.vida < vi); h.defende = false
func executa():
	for quem in ["lanceiro", "alcaide"]:
		await limpo(); var i = poe(2.4, 0.0, quem, true); await r.q(2); i.parte_guarda(2.4); await r.q(6)
		ve("%s de guarda partida" % quem, i.estado == InimigoCalcada.E.EXPOSTO and h.execucao.procura() == i)
		h.pede("golpe"); await r.q(3); var est: int = h.estado; var v: float = h.vida; h.leva(50.0, i.global_position, true); var vi: float = i.vida; await r.seg(0.7)
		ve("execução: intocável e de um golpe só", est == E.EXECUTE and h.vida == v and vi - i.vida > float(h.ficha.combo[0].dano) * 3.0, "%.0f de dano" % (vi - i.vida))
		await livre(); ve("o corpo volta ao normal", h.fsm.livre() and i.exposto == 0.0)
	await limpo(); var o = poe(2.0, 0.0, "lanceiro", true); await r.q(2); o.parte_guarda(0.5); await r.seg(0.9); ve("sem execução, levanta-se", o.estado != InimigoCalcada.E.EXPOSTO and o.exposto == 0.0)
	h.pede("golpe"); await r.q(3); ve("e o golpe volta a ser golpe", h.estado == E.ATTACK)
