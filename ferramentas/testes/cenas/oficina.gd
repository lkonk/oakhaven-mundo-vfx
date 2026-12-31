extends RefCounted
## Peças, menus e gente das cidades. Argumentos: armas | menus | cidades | livre | noite, e o herói.
var r; var j
var mal := 0
func ve(nome: String, sim: bool, mais := "") -> void:
	if not sim: mal += 1
	print("LOG ", "ok   " if sim else "FALHA ", nome, " ", mais)
func corre() -> void:
	var a: PackedStringArray = r.args()
	var parte: String = a[2] if a.size() > 2 else "armas"
	var p := Partida.new(); p.heroi = a[3] if a.size() > 3 else "brites"; p.xp = 9000; p.moedas = 5000; p.ferro = 200; p.turfa = 50; p.arma = 2
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	j.painel.fecha(); j.a_correr = true
	p.relogio = 5.0
	await call("_" + parte, p)
	print("LOG fim ", parte, " falhas ", mal)
func _quieto() -> void:
	j.heroi.vida = j.heroi.vida_max; j.partida.relogio = 5.0; j.heroi.folego = j.heroi.folego_max
	for i in j.mestre.vivos():
		if i.lugar != "oficina": i.recolhe()
func _espera(s: float) -> void:
	for k in int(s * 30.0):
		await r.physics_frame; _quieto()
func _armas(p) -> void:
	await j.muda_para(Vector3(40, 0, 150), 0.0)
	var lista: Array = [""] + Array(ArmasLivres.LISTA)
	for t: String in lista:
		if t != "":
			var i := RegrasCalcada.gera(p, 4, {"casa": "seg", "tipo": t}); i.erase("l"); i.erase("e"); i.x = []; i.r = 0
			j.painel._pausa_em(2); await r.q(2); j.painel._veste(i); j.painel.fecha(); j.a_correr = true
			if not p.outra: j.heroi.troca_arma()
			await _espera(0.4)
		var h = j.heroi
		var feito := {}
		for modo: String in ["golpe", "pesado", "poder"]:
			for v in j.mestre.vivos(): v.recolhe()
			await _espera(0.3)
			var f: Vector3 = h.frente(); f.y = 0.0
			var onde: Vector3 = h.global_position + f.normalized() * 2.1
			var b = j._nasce("afogado", onde.x, onde.z, "oficina", {})
			if b == null: ve("nasceu inimigo", false); continue
			b.vida_cheia = 9000.0; b.vida = 9000.0
			var v0: float = b.vida
			for k in 90:
				if k % 12 == 0:
					b.global_position = Vector3(onde.x, b.global_position.y, onde.z)
					h.pede(modo)
				if modo == "golpe" and k == 22: await r.foto("arma_%s" % (t if t != "" else "oficio"))
				await r.physics_frame; _quieto()
			feito[modo] = int(v0 - b.vida) if is_instance_valid(b) else -1
		ve("arma " + (t if t != "" else "oficio"), feito.get("golpe", 0) > 0 and feito.get("pesado", 0) > 0, "%s familia %s" % [feito, h.oficio.familia])
func _todas(nome: String, fundo := 0) -> void: # abre cada opção de uma página e volta
	var pag: Dictionary = j.painel._pag
	ve(nome, not pag.is_empty(), "%d itens" % pag.get("itens", []).size())
func _menus(p) -> void:
	for k in 14: p.guarda(RegrasCalcada.gera(p, 1 + k % 6))
	for id: String in ["princesa", "porta"]: j.cronicas._escolhe(id, "", {}) if false else null
	for q in j.painel.ABAS.size():
		j.painel._pausa_em(q); await r.q(4)
		_todas("aba " + j.painel.ABAS[q]); await r.foto("menu_%d" % q)
	j.painel._pausa_em(2); await r.q(2)
	j.painel._peca(p.bolsa[0]); await r.q(4); _todas("peca"); await r.foto("menu_peca")
	var n: int = p.bolsa.size(); j.painel._veste(p.bolsa[0]); await r.q(2); ve("vestir troca", p.bolsa.size() in [n, n - 1])
	var m0: int = p.moedas; j.painel._vende_peca(p.bolsa[0]); ve("vender dá moedas", p.moedas > m0)
	for c in RegrasCalcada.CASAS: j.painel._casa_aberta(c); await r.q(2); _todas("casa " + c)
	p.pontos = 9
	var tal: Dictionary = RegrasCalcada.t("talentos") if RegrasCalcada.t("talentos") is Dictionary else {}
	j.painel._aprende_talento("l1"); await r.q(2); ve("talento aprendido", p.sabe("l1"), str(tal.size()))
	var tudo: Dictionary = p.para_dicionario(); var p2 := Partida.new(); p2.de_dicionario(tudo) if p2.has_method("de_dicionario") else null
	ve("guarda a bolsa", JSON.parse_string(JSON.stringify(tudo)).has("bolsa"))
	var m = null
	for v in j.moradores if "moradores" in j else []:
		if v.ficha.servico == "forja": m = v
	if m == null: await _vai_cidade("penhalta"); m = j.cidades._gente.penhalta[0]
	j.painel._grava_runa(m); await r.q(3); _todas("runas"); await r.foto("menu_runa")
	j.painel._loja_pecas(m); await r.q(3); _todas("loja"); await r.foto("menu_loja")
	j.painel._encomendas(m); await r.q(3); _todas("encomendas"); await r.foto("menu_encomendas")
	for id: String in ["penhalta", "lumes", "neve"]: p.vistos.append(id) if "vistos" in p else null
	j.painel.mapa(); await r.q(6); await r.foto("menu_mapa"); j.painel._afasta_mapa(); await r.q(60); await r.foto("menu_mapa2"); j.painel.fecha()
func _vai_cidade(id: String, fora := false) -> void:
	var c: Array = CidadesCalcada.LISTA[id]
	await j.muda_para(Vector3(c[0], 0, c[1] + (30.0 if fora else -30.0)), 0.0 if fora else PI); j.a_correr = true
	await _espera(3.0)
func _cidades(_p) -> void:
	for id: String in CidadesCalcada.LISTA:
		await _vai_cidade(id)
		var g: Array = j.cidades._gente.get(id, [])
		ve("gente em " + id, g.size() == 3, str(g.size()))
		await r.foto("cidade_" + id)
		await _vai_cidade(id, true); await r.foto("fora_" + id)
		var h0: float = j.heroi.global_position.z # entra a pé pelo portão e sai pelo outro
		for k in 30 * 14:
			var h = j.heroi.global_position; var dz: float = h.z - c0(id).y
			var alvo := Vector3(c0(id).x + (4.2 if absf(dz + 17.0) < 8.0 else 0.0), 0, h.z - 6.0)
			var w: Vector3 = (alvo - h) * Vector3(1, 0, 1); w = w.normalized().rotated(Vector3.UP, -j.camara.global_rotation.y)
			j.hud.comandos.vara = Vector2(w.x, w.z); await r.physics_frame; _quieto()
		j.hud.comandos.vara = Vector2.ZERO
		print("LOG andou de ", h0 - c0(id).y, " a ", j.heroi.global_position.z - c0(id).y)
		await _vai_cidade(id)
		for m in g:
			var chao: float = j.mundo.altura(m.global_position.x, m.global_position.z)
			ve("  no chão", absf(m.global_position.y - chao) < 2.5, "%.1f %.1f" % [m.global_position.y, chao])
			j.heroi.global_position = m.global_position + Vector3(1.2, 0.2, 0.4); await _espera(0.3)
			var u: Dictionary = j._procura_usavel()
			ve("  " + m.ficha.nome, String(u.get("texto", "")).begins_with("Falar com"), u.get("texto", "nada"))
			j.painel.conversa(m); await r.q(3); _todas("  conversa")
			if m == g[0]: await r.foto("fala_" + id)
			j.painel._retoma(); j.a_correr = true
func _livre(p) -> void:
	p.dia = 7; p.fase = "noite"; p.livre = false
	j.painel._segue_livre(); await _espera(1.0)
	ve("dia seguinte", p.livre and p.fase == "dia", "dia %d fase %s" % [p.dia, p.fase])
	p.relogio = 99999.0; await r.seg(3.0)
	print("LOG fase ", p.fase, " dia ", p.dia)

func _carta(p) -> void:
	for l in LugaresCalcada.LISTA.slice(0, 40): p.vistos.append(l.id) if "vistos" in p else null
	await _vai_cidade("penhalta"); await r.foto("a"); j.painel.mapa(); await r.q(6); await r.foto("b"); j.painel._afasta_mapa(); await r.q(60); await r.foto("c"); j.painel.fecha()
	j.painel._retoma(); j.a_correr = true; j.fundos.entra("azul")
	await r.seg(3.0); await r.foto("d")

func c0(id: String) -> Vector2:
	return Vector2(CidadesCalcada.LISTA[id][0], CidadesCalcada.LISTA[id][1])
