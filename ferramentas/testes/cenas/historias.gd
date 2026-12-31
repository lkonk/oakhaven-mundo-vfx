extends RefCounted
## Leva as doze histórias do princípio ao fim, sem poupar passos: vai a cada sítio, usa o que lá está e escolhe.
## Argumentos: herói, opção (0, 1 ou 2), e a história se for só uma.
var r; var j
var _limite := 0.0
func corre() -> void:
	var a: PackedStringArray = r.args()
	var quem: String = a[2] if a.size() > 2 else "brites"
	var opc := int(a[3]) if a.size() > 3 else 0
	var so: String = a[4] if a.size() > 4 else ""
	var p := Partida.new(); p.heroi = quem; p.xp = 60000; p.badalos = ["abade", "alcaide", "mae"]; p.fogueiras = ["portagem", "mina", "reis", "corvos"]
	await j.comeca(p)
	j.painel.fecha()
	var c = j.cronicas
	for id: String in c.todas():
		if so != "" and so != id: continue
		if c.estado(id).estado == "escondida": continue
		if c.falta(id) != "": print("FALTA ", id, " ", c.falta(id)); if id != "carvalho": continue
		print("HISTORIA ", id)
		var voltas := 0
		while not c.agora(id).is_empty() and voltas < 40:
			voltas += 1
			var antes: int = c.passo(id)
			p.cron.segue = id; p.fase = "dia"; p.relogio = 5.0; j.a_correr = true
			var ok: bool = await _passo(c, id, opc)
			if c.passo(id) == antes and not ok:
				print("PRESO ", id, " passo ", antes, " ", c.agora(id).tipo, " alvo ", c.alvo(), " heroi ", j.heroi.global_position.round(), " perto ", j._procura_usavel().get("texto", "nada"), " n ", p.cron.n, " cena ", c._cenas.get(id, {}).get("i"), c._cenas.get(id, {}).get("pontos"), " corre ", c._corre, " vivos ", j.mestre.vivos().size()); break
		print("  ", c.estado(id).estado, " feito ", p.cron.feito)
	print("RESUMO nivel ", p.nivel(), " gente ", p.gente, " bolsa ", p.bolsa.size(), " feito ", p.cron.feito)
func _ate(f: Callable, s := 20.0) -> bool:
	var t := 0.0
	while t < s:
		await r.physics_frame; t += 1.0 / 30.0
		j.heroi.vida = j.heroi.vida_max; j.heroi.morto = false; j.partida.relogio = 5.0
		if f.call(): return true
	return false
func _mata() -> void:
	for i in j.mestre.vivos():
		if i.global_position.distance_to(j.heroi.global_position) < 60.0: i.leva(99999.0, i.global_position + Vector3.BACK, 0.0)
func _vai(o: Vector2) -> void:
	await j.muda_para(Vector3(o.x, 0, o.y), 0.0)
func _usa(texto: String) -> bool:
	return await _ate(func() -> bool:
		_mata()
		var u: Dictionary = j._procura_usavel()
		if u.get("texto", "") == texto: u.faz.call(); return true
		return false, 12.0)
func _passo(c, id: String, opc: int) -> bool:
	var s: Dictionary = c.agora(id)
	var n: int = c.passo(id)
	var o: Variant = c.alvo()
	print("  passo ", n, " ", s.tipo, " ", o)
	if o == null: return false
	var andou := func() -> bool: return c.passo(id) != n
	if s.tipo == "corre": o = Vector2(-260, 219)
	await _vai(o)
	await _ate(func() -> bool: return false, 1.6)
	var o2: Variant = c.alvo()
	if o2 != null and s.tipo in ["diz", "chefe", "emboscada", "escolta"]:
		var l: Vector3 = c._livre(o2); o2 = Vector2(l.x, l.z)
	if o2 != null and s.tipo in ["fala", "usa", "serpe", "diz", "chefe", "emboscada", "escolta"]:
		j.heroi.global_position = Vector3(o2.x + 1.1, 0, o2.y); j.heroi.global_position.y = j.mundo.altura(o2.x + 1.1, o2.y) + 0.2
	match String(s.tipo):
		"fala":
			var g: Dictionary = RegrasCalcada.t("gente")[s.quem]
			if not await _usa("Falar com " + String(g.nome).get_slice(",", 0)): return false
			await r.q(2)
			if j.painel._pag.is_empty(): print("SEM PAGINA"); return false
			var e: Array = s.o.filter(func(q: Dictionary) -> bool: return not q.has("erra") and (not q.has("se") or c.p().decidiu(q["se"][0]) == q["se"][1]))
			var q: Dictionary = e[mini(opc, e.size() - 1)]
			c._escolhe(id, g.nome, q)
			if q.has("vai"): c._escolhe(id, g.nome, q.vai.o[mini(opc, 2)])
			await r.q(2); j.painel._retoma()
			return andou.call()
		"usa", "serpe":
			var antes: int = c._feitos(id).size()
			var i: int = c._cenas[id].pontos[0][0] if c._cenas.has(id) else 0
			var texto: String = s.acao if s.acao is String else s.acao[antes]
			var ok: bool = await _usa(texto)
			await r.q(2); j.painel._retoma()
			return ok
		"diz":
			if not await _usa(s.acao): return false
			var e: Array = s.o.filter(func(q: Dictionary) -> bool: return not q.has("erra"))
			c._escolhe(id, s.nome, e[mini(opc, e.size() - 1)]); await r.q(2); j.painel._retoma()
			return andou.call()
		"vence", "limpa":
			return await _ate(func() -> bool: _mata(); return andou.call(), 40.0)
		"espera":
			j.partida.conta("cantora"); return await _ate(andou)
		"leva":
			await r.seg(1.0); var f := _xz(s.p); await _vai(f); return await _ate(andou)
		"corre":
			if not await _usa(s.acao): return false
			await r.seg(1.0); j.heroi.global_position = Vector3(-260, j.mundo.altura(-260, 170) + 0.2, 170); await r.seg(1.0); j.heroi.global_position = Vector3(-260, j.mundo.altura(-260, 219) + 0.2, 219)
			return await _ate(andou)
	if not await _usa(s.acao if s.has("acao") else "Seguir a luz pequena"): return false
	var volta := [0]
	return await _ate(func() -> bool:
		volta[0] += 1
		if volta[0] % 20 == 0: _mata()
		if c._corre.has("lider"):
			var l: Vector3 = c._corre.lider.global_position
			j.heroi.global_position = Vector3(l.x + 1.5, j.mundo.altura(l.x + 1.5, l.z) + 0.1, l.z)
		return andou.call(), 170.0)
func _xz(q: Dictionary) -> Vector2: return Vector2(q.x, q.z)
