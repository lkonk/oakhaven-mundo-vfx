extends RefCounted
## As treze provas e as dez masmorras, com um jogador que não falha. Argumento: "escolas", "fundos" ou nada (as duas).
var r; var j
func corre() -> void:
	var a: PackedStringArray = r.args()
	var qual: String = a[2] if a.size() > 2 else ""
	var p := Partida.new(); p.heroi = "mecia"; p.xp = 20000
	await j.comeca(p); j.painel.fecha()
	if qual != "fundos":
		for q: Dictionary in RegrasCalcada.t("colegios"): await _escola(q)
		print("LICOES ", p.licoes.size(), " bolsa ", p.bolsa.map(func(i): return i.n))
	if qual != "escolas":
		for k: String in RegrasCalcada.t("fundos"): await _fundo(k)
		print("FUNDOS ", p.fundos.size(), " poderes ", p.poderes.size())
func _quadro() -> void:
	await r.physics_frame
	j.heroi.vida = j.heroi.vida_max; j.partida.relogio = 5.0; j.partida.fase = "dia"
func _ate(f: Callable, s := 20.0) -> bool:
	var t := 0.0
	while t < s:
		await _quadro(); t += 1.0 / 30.0
		if f.call(): return true
	return false
func _mata() -> void:
	for i in j.mestre.vivos(): i.leva(99999.0, i.global_position + Vector3.BACK, 0.0)
func _escola(q: Dictionary) -> void:
	var c = j.colegios
	var o: Vector2 = c.onde(q.k)
	await j.muda_para(Vector3(o.x + 1.5, 0, o.y), 0.0)
	var ok := await _ate(func() -> bool: return c._mestres.has(q.k), 8.0)
	if not ok: print("SEM MESTRE ", q.k); return
	var m: Vector3 = c._mestres[q.k].global_position
	j.heroi.global_position = m + Vector3(1.3, 0.4, 0); await _ate(func() -> bool: return j.heroi.is_on_floor(), 3.0)
	var u: Dictionary = j._procura_usavel()
	var chao: Vector3 = j.no_chao(m + Vector3(0, 0.4, 0))
	print("ESCOLA ", q.k, " mestre y ", snappedf(m.y, 0.01), " piso ", snappedf(chao.y, 0.01), " terreno ", snappedf(j.mundo.altura(m.x, m.z), 0.01), " usa ", u.get("texto", "nada"))
	c._comeca(q.k)
	for i in c._prova.marcas.size():
		var f: Vector3 = c._prova.marcas[i].p; var g: Vector3 = j.no_chao(f + Vector3(0, 0.6, 0))
		if absf(f.y - g.y) > 0.5: print("  marca ", i, " y ", snappedf(f.y, 0.01), " piso ", snappedf(g.y, 0.01))
	ok = await _ate(func() -> bool:
		if c._prova.is_empty(): return true
		if c._prova.tipo == "duelos": _mata()
		else:
			for f in c._prova.marcas:
				if f.agora:
					j.heroi.global_position = f.no.global_position + Vector3(0, 0.2, 0.4)
					if c._prova.tipo == "alvos": c.bate(j.heroi.global_position, 1.8)
					break
		return false, 30.0)
	if q.k not in j.partida.licoes: print("  FALHOU ", q.k)
func _fundo(k: String) -> void:
	var f = j.fundos
	var o: Vector2 = f.onde(k)
	await j.muda_para(Vector3(o.x, 0, o.y), 0.0)
	await _quadro()
	print("FUNDO ", k, " usa ", j._procura_usavel().get("texto", "nada"))
	await f.entra(k)
	await r.seg(0.5)
	if r.pasta != "": await r.foto(k + "_0")
	for s: String in ["combate", "segredo", "enigma"]:
		await _anda(f.fundo.em(s, 0.0, -0.7 if s == "enigma" else 0.0))
		if s == "combate": print("  gente ", j.mestre.vivos().size())
		_mata()
		if s == "segredo": var u: Dictionary = j._procura_usavel(); if u.get("texto", "") == "Abrir a arca": u.faz.call()
	match String(RegrasCalcada.t("fundos")[k].enigma):
		"sinos": for i: int in f._ordem.duplicate(): f._mexe(i)
		"tochas":
			for m in 32:
				var on: Array = f._pecas.map(func(q): return q.on)
				for i in 5:
					if m >> i & 1: for z: int in [i, posmod(i - 1, 5), posmod(i + 1, 5)]: on[z] = not on[z]
				if on.all(func(q): return q):
					for i in 5: if m >> i & 1: f._mexe(i)
					break
		"lajes": for i in f._pecas.size(): if f._pecas[i].get("meio", false): f._mexe(i)
		"espelhos": for i in 3: while f._pecas[i].v != 0: f._mexe(i)
	print("  resolvido ", f._resolvido)
	await r.seg(2.4)
	await _anda(f.fundo.em("guarda", 0.0, -0.5))
	print("  guarda ", f._guarda.nome if f._guarda else "NADA", " vida ", f._guarda.vida if f._guarda else 0)
	await _ate(func() -> bool: return false, 9.0); _mata(); await r.seg(2.5)
	await _anda(f.fundo.em("fonte", 0.0, -0.4))
	var u: Dictionary = j._procura_usavel(); print("  fonte: ", u.get("texto", "nada"), " y ", snappedf(j.heroi.global_position.y, 0.01))
	if u.has("faz"): u.faz.call()
	await r.q(3); await f.sai()
	print("  fora ", j.heroi.global_position.round(), " vencida ", k in j.partida.fundos)
func _anda(p: Vector3) -> void:
	j.heroi.global_position = p + Vector3(0, 0.3, 0); await r.seg(0.6)
	j.heroi.vida = j.heroi.vida_max
