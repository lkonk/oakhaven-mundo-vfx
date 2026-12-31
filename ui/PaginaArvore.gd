class_name PaginaArvore
extends PaginasTinta
## A árvore de lume de um herói e a ficha do seu ofício, na escolha. Cada nó é uma candeia num ramo de ferro:
## acesa (já se tem), a pedir lume (pode acender-se) ou fria. O tronco do meio é só daquele ofício: de um lado as
## habilidades que mais ninguém tem, do outro as melhorias do traço. As regras estão em SkillTree.
## Deitado, a árvore fica à esquerda e o que o nó diz ao lado do herói; em pé, dois andares de ramos e o texto em cima.

const OFICIO := "oficio"
const TECNICAS := "tecnicas"
## Ramos da esquerda para a direita, deitado; os do meio são o ofício. Em pé: primeiro os de cima, depois os de baixo.
const FILA: Array[String] = ["lamina", "muralha", "vida", "folego", TECNICAS, OFICIO, "resistencia", "chama", "sangue", "verbo"]
const FILAS_DE_PE: Array[Array] = [["vida", "folego", TECNICAS, OFICIO, "resistencia"], ["lamina", "muralha", "chama", "sangue", "verbo"]]
const RAIO := 21.0
const FERRO := Color(0.30, 0.235, 0.19)
const FERRO_LUZ := Color(0.50, 0.40, 0.32)
const ATRIBUTO_CHEIO := 16.0

var _acendeu := ["", -9.0] # o último nó aceso e quando: a chama abre-se


# ---------- Quem herda responde ----------

func _reabre_arvore() -> void:
	pass


# ---------- Conteúdo ----------

func _aba_arvore() -> Dictionary:
	var p := jogo.partida
	var c := CharacterClassData.de(p.heroi)
	var l := []
	for ramo: String in FILA:
		if ramo == "verbo" and not c.can_use_magic: # o ramo está lá, selado: vê-se que é de outros
			l.append(item("Verbo", "Só quem conjura abre este ramo. O que é só teu está no tronco do meio.", Callable(), false, true, {"ramo": ramo, "no": null, "icone": "cadeado", "de": "Ramo selado"}))
			continue
		for n in _nos_de(ramo, c):
			var tem := SkillTree.tem(p, n.chave())
			var falta := SkillTree.falta(p, n.chave())
			l.append(item(n.titulo(), n.texto(), _acende.bind(n.chave()), false, falta != "" or tem or n.e_tecnica(),
				{"ramo": ramo, "no": n, "icone": n.desenho(), "tem": tem, "falta": falta, "de": _nome_do_ramo(ramo, c)}))
	return {"tipo": "arvore", "sub": "", "itens": l, "classe": c}


func _nos_de(ramo: String, c: CharacterClassData) -> Array[SkillNodeData]:
	match ramo:
		TECNICAS:
			return c.unique_signature_skills
		OFICIO:
			return c.melhorias
	return SkillTree.ramo(ramo).nos


func _nome_do_ramo(ramo: String, c: CharacterClassData) -> String:
	match ramo:
		TECNICAS:
			return "Só %s" % ("do Fernão" if c.id == &"fernao" else "do Gaspar" if c.id == &"gaspar" else "da " + c.nome)
		OFICIO:
			return c.traco_nome
	return SkillTree.ramo(ramo).nome


## Ao abrir, a escolha cai no primeiro nó que se pode acender.
func _primeiro_livre() -> int:
	for i in (_pag.itens as Array).size():
		if not _pag.itens[i].apagado:
			return i
	return 0


func _acende(id: String) -> void:
	if not jogo.heroi.progressao.aprende(id):
		return
	AudioBusManager.diz("magia")
	SaveManager.grava()
	_acendeu = [id, _agora()]
	var e := _escolha
	_reabre_arvore()
	_escolha = e


func _refaz() -> void:
	if not jogo.heroi.progressao.refaz():
		AudioBusManager.diz("toque", -8.0)
		return
	AudioBusManager.diz("sopro")
	SaveManager.grava()
	_reabre_arvore()


static func _agora() -> float:
	return Time.get_ticks_msec() * 0.001


# ---------- Desenho ----------

func _desenha_arvore() -> void:
	var pe := de_pe()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.012, 0.16))
	var cab := 74.0
	var r := Rect2(margem.position, Vector2(margem.size.x * 0.655, margem.size.y))
	if pe:
		r = Rect2(margem.position.x, margem.end.y - margem.size.y * 0.76, margem.size.x, margem.size.y * 0.76)
	if not pe:
		tinta(LAVAGEM, Rect2(r.end.x - 60.0, margem.end.y - 400.0, size.x - r.end.x + 60.0, size.y - margem.end.y + 400.0), Color(0.022, 0.020, 0.024, 0.96))
	quadro(r, 1.0, false)
	var dentro := Rect2(r.position + Vector2(20, cab), r.size - Vector2(40, cab + 14))
	if pe:
		var alto := 196.0
		_desenha_no_escolhido(Rect2(dentro.position + Vector2(8, 6), Vector2(dentro.size.x - 16, alto)))
		var resto := Rect2(dentro.position + Vector2(0, alto + 12), dentro.size - Vector2(0, alto + 12))
		var k := resto.size.y * 0.46
		_desenha_copa(Rect2(resto.position, Vector2(resto.size.x, k)), FILAS_DE_PE[0], 4)
		_desenha_copa(Rect2(resto.position + Vector2(0, k), Vector2(resto.size.x, resto.size.y - k)), FILAS_DE_PE[1], 5)
	else:
		_desenha_copa(dentro, FILA, 5)
		var x := r.end.x + 16.0
		var lado := Rect2(x, margem.end.y - 250.0, margem.end.x - x, 246.0)
		_desenha_no_escolhido(lado)
	_desenha_abas(r, r.size.x, cab)


## Uma copa: `ramos` lado a lado, a sair do mesmo tronco. `filas` é o ramo mais alto que cabe.
func _desenha_copa(r: Rect2, ramos: Array, filas: int) -> void:
	var c: CharacterClassData = _pag.classe
	var w := r.size.x / ramos.size()
	var chao := r.end.y - 26.0 # a linha dos nomes
	var baixo := chao - 58.0 # o primeiro nó de cada ramo
	var passo := (baixo - r.position.y - 36.0) / (filas - 1)
	var no_meio: bool = TECNICAS in ramos
	var tronco := r.position.x + (ramos.find(OFICIO) * w if no_meio else r.size.x * 0.5)
	var casas := {} # ramo -> [[índice, centro], ...]
	for i in (_pag.itens as Array).size():
		var q: Dictionary = _pag.itens[i]
		var k := ramos.find(q.ramo)
		if k < 0:
			continue
		if not casas.has(q.ramo):
			casas[q.ramo] = []
		var j: int = casas[q.ramo].size()
		casas[q.ramo].append([i, Vector2(r.position.x + (k + 0.5) * w + sin(j * 1.9 + k * 2.3) * 7.0, baixo - j * passo)])
	# o tronco e os braços, dos de fora para os de dentro
	var raiz := Vector2(tronco, chao - 6.0)
	var ordem := casas.keys()
	ordem.sort_custom(func(a: String, b: String) -> bool: return absf(casas[a][0][1].x - tronco) > absf(casas[b][0][1].x - tronco))
	if no_meio: # o tronco do ofício, com um braço curto para cada candeia
		mancha(Vector2(tronco, baixo - passo * 1.4), Vector2(w * 1.7, passo * 2.9), Color(c.traco_cor, 0.13))
	for ramo: String in ordem:
		if ramo not in [TECNICAS, OFICIO]:
			_braco(raiz, casas[ramo], w)
	var cimo := baixo - 2.72 * passo if no_meio else baixo + 34.0
	if no_meio:
		_vara([raiz + Vector2(0, 2), Vector2(tronco - 5, baixo + 6), Vector2(tronco + 5, baixo - passo), Vector2(tronco - 3, baixo - 2 * passo), Vector2(tronco + 1, cimo)], 26.0, 7.0, FERRO)
		for ramo: String in [OFICIO, TECNICAS]:
			for q: Array in casas[ramo]:
				var p: Vector2 = q[1]
				var fora := signf(p.x - tronco)
				var pega := Vector2(tronco, p.y + 40)
				_vara([pega, Vector2(tronco + fora * 12, p.y + 30), Vector2(p.x - fora * 3, p.y + 25), p + Vector2(0, 16)], 8.0, 4.0, FERRO)
				if _pag.itens[q[0]].tem:
					_vara([pega, Vector2(tronco + fora * 12, p.y + 30), Vector2(p.x - fora * 3, p.y + 25), p + Vector2(0, 16)], 2.4, 1.6, Color(c.traco_cor, 0.75))
	for s: float in [-1.0, -0.6, -0.25, 0.3, 0.65, 1.0]: # raízes
		_vara([raiz + Vector2(6 * s, -12), raiz + Vector2(24 * s, -1), raiz + Vector2(50 * s, 7 + 3 * absf(s))], 9.0 if no_meio else 6.0, 1.2, FERRO)
	for ramo: String in casas:
		var x: float = r.position.x + (ramos.find(ramo) + 0.5) * w
		var nome := _nome_do_ramo(ramo, c)
		escreve(FORTE, nome, Vector2(x, r.end.y - 4), cabe(FORTE, nome, 19, w - 8), c.traco_cor.lerp(OSSO, 0.35) if ramo in [TECNICAS, OFICIO] else Color(OSSO, 0.40 if ramo == "verbo" and not c.can_use_magic else 0.78), 1, false)
		for q: Array in casas[ramo]:
			_candeia(q[1], q[0], minf(w, 84.0), passo)


## O braço que sai da raiz, passa por baixo do primeiro nó e sobe até ao último. Vermelho por dentro até onde há lume.
func _braco(raiz: Vector2, casas: Array, w: float) -> void:
	var a: Vector2 = casas[0][1]
	var longe := absf(a.x - raiz.x) / w
	var pts: Array = [raiz, raiz.lerp(Vector2(a.x, raiz.y), 0.22) + Vector2(0, -9), Vector2(lerpf(raiz.x, a.x, 0.72), a.y + 34 + minf(longe, 3.0) * 2.0), a + Vector2(0, 24)]
	var selado: bool = _pag.itens[casas[0][0]].no == null
	if selado:
		var toco := a + Vector2(0, 14)
		_vara(pts.slice(0, 3) + [toco], 7.0, 5.0, FERRO.darkened(0.25))
		for s: float in [-1.0, 0.2, 1.0]: # partido
			_vara([toco + Vector2(2.0 * s, 0), toco + Vector2(5.0 * s, -9 - 4 * absf(s))], 2.5, 0.5, FERRO.darkened(0.1))
		return
	for q: Array in casas:
		pts.append(q[1])
	_vara(pts, 15.0, 4.0, FERRO)
	for k in casas.size() - 1: # raminhos secos entre as candeias
		var m := (casas[k][1] as Vector2).lerp(casas[k + 1][1], 0.52)
		var s := -1.0 if (k + int(a.x)) % 2 == 0 else 1.0
		_vara([m, m + Vector2(7 * s, -7), m + Vector2(11 * s, -17)], 3.4, 0.8, FERRO)
	if casas.size() < 5: # a ponta que ainda não deu lume
		var topo: Vector2 = casas[-1][1]
		_vara([topo + Vector2(0, -18), topo + Vector2(5, -38), topo + Vector2(-3, -56)], 4.0, 0.8, FERRO)
	var aceso := 0
	for q: Array in casas:
		if not _pag.itens[q[0]].get("tem", false):
			break
		aceso += 1
	if aceso > 0:
		_vara(pts.slice(0, 4 + aceso), 3.0, 1.8, Color(BRASA, 0.8))


## Uma vara de ferro que afina, curva pelos pontos dados.
func _vara(p: Array, de: float, ate: float, cor: Color) -> void:
	var l := PackedVector2Array()
	for i in p.size() - 1:
		var a: Vector2 = p[maxi(i - 1, 0)]
		var d: Vector2 = p[mini(i + 2, p.size() - 1)]
		for k in 6:
			l.append((p[i] as Vector2).cubic_interpolate(p[i + 1], a, d, k / 6.0))
	l.append(p[-1])
	for i in l.size() - 1:
		var g := lerpf(de, ate, float(i) / l.size())
		draw_line(l[i], l[i + 1], cor, g, true)
		if g > 3.0:
			draw_circle(l[i], g * 0.5, cor)
	if de > 6.0: # a luz a correr pelo lado de cima
		var luz := PackedVector2Array()
		for i in l.size():
			luz.append(l[i] - Vector2.ONE * lerpf(de, ate, float(i) / l.size()) * 0.22)
		draw_polyline(luz, Color(FERRO_LUZ, 0.55 * cor.a), 1.6, true)


func _candeia(c: Vector2, i: int, w: float, passo: float) -> void:
	var q: Dictionary = _pag.itens[i]
	var n: SkillNodeData = q.no
	var tem: bool = q.get("tem", false)
	var pode: bool = not q.apagado
	var agora := _agora()
	var pulsa := 0.5 + 0.5 * sin(agora * 3.2)
	if n != null and (tem or pode):
		mancha(c, Vector2(44, 44), Color(BRASA, 0.30 if tem else 0.10 + 0.10 * pulsa))
	if tem and n != null and not n.e_tecnica():
		var k := 1.0
		if _acendeu[0] == n.chave():
			var t: float = agora - float(_acendeu[1])
			k = 1.0 + 1.6 * exp(-t * 3.5) * sin(minf(t * 9.0, PI * 0.5))
			if t < 0.6:
				anel(c, RAIO + 60.0 * t, Color(BRASA, 0.9 * (1.0 - t / 0.6)))
		_chama(c + Vector2(0, -RAIO + 3), 17.0 * k, i)
	var beira := BRASA if tem else Color(OSSO, 0.55 + 0.45 * pulsa) if pode else Color(OSSO, 0.26)
	if n != null and n.e_tecnica(): # as habilidades são losangos: vêm com o nível, não se acendem
		losango(c, RAIO + 5, Color(0.075, 0.066, 0.066))
		losango(c, RAIO + 5, beira, false)
		if tem:
			losango(c, RAIO + 1, Color(BRASA, 0.5), false)
	else:
		disco(c, RAIO, Color(0.075, 0.066, 0.066))
		anel(c, RAIO, beira, tem or pode)
	if i == _escolha:
		for s in 4:
			var d := Vector2.from_angle(PI * 0.25 + PI * 0.5 * s)
			var o := c + d * (RAIO + 11)
			draw_polyline(PackedVector2Array([o - Vector2(signf(d.x), 0) * 9, o, o - Vector2(0, signf(d.y)) * 9]), OSSO, 2.2, true)
	icone(q.icone, c, 13.0 if n == null or not n.e_tecnica() else 14.0, Color(BRASA.lerp(OSSO, 0.35), 1.0) if tem else Color(OSSO, 0.95) if pode else Color(OSSO, 0.36))
	_alvos.append([Rect2(c - Vector2(w, passo) * 0.5, Vector2(w, passo)), i])


## Uma chama pequena, de pincel: três línguas, a de dentro mais clara.
func _chama(c: Vector2, alto: float, semente: int) -> void:
	var t := _agora() * 5.0 + semente * 1.7
	var torce := sin(t) * 2.0 + sin(t * 2.3) * 1.2
	for k in 3:
		var a := alto * (1.0 - 0.28 * k) * (1.0 + 0.07 * sin(t * 1.7 + k))
		var l := a * (0.36 - 0.03 * k)
		var o := c - Vector2(0, 1.0 * k)
		var p := PackedVector2Array([o + Vector2(-l * 0.55, 2), o + Vector2(-l, -a * 0.28), o + Vector2(-l * 0.45 + torce * 0.3, -a * 0.62), o + Vector2(torce, -a), o + Vector2(l * 0.55 + torce * 0.4, -a * 0.58), o + Vector2(l, -a * 0.24), o + Vector2(l * 0.55, 2)])
		draw_colored_polygon(p, [Color(0.86, 0.27, 0.07), Color(0.98, 0.58, 0.18), Color(1.0, 0.88, 0.56)][k])


## Tinta que entra pelo lado direito e escorre para a cena; por baixo mais cerrada, que é onde se lê.
func _lavagem_da_direita(de: float, forca: float) -> void:
	draw_set_transform(Vector2(de, size.y), -PI * 0.5)
	tinta(LAVAGEM, Rect2(0, 0, size.y, size.x - de), Color(0.022, 0.020, 0.024, forca))
	draw_set_transform(Vector2.ZERO)


## O nó escolhido por extenso, e o botão que o acende.
func _desenha_no_escolhido(r: Rect2) -> void:
	var p := jogo.partida
	var q: Dictionary = _pag.itens[clampi(_escolha, 0, _pag.itens.size() - 1)]
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var lumes := "Sem lumes. Cada nível dá um." if p.lumes == 0 else "Tens um lume por acender." if p.lumes == 1 else "Tens %d lumes por acender." % p.lumes
	_chama(Vector2(x + 9, y + 21), 17.0 if p.lumes > 0 else 9.0, 3)
	escreve(FORTE, lumes, Vector2(x + 26, y + 20), 20, Color(BRASA, 0.98 if p.lumes > 0 else 0.7), 0, false)
	y += 32
	icone(q.icone, Vector2(x + 16, y + 20), 16, BRASA)
	escreve(TITULO, q.nome, Vector2(x + 42, y + 30), cabe(TITULO, q.nome, 38, w - 46), OSSO)
	y += 42
	var tecnica: bool = q.no != null and (q.no as SkillNodeData).e_tecnica()
	escreve(TEXTO, "%s. %s" % [q.de, "Habilidade só deste ofício." if tecnica else ""] if q.no != null else q.de, Vector2(x, y + 14), 18, Color(OSSO, 0.62), 0, false)
	y += 20
	y += paragrafo(q.frase, Vector2(x, y), w, 21, Color(OSSO, 0.96))
	var fim := r.end.y - 54.0
	if q.no == null:
		return
	var w2 := w * 0.60 if not p.talentos.is_empty() else w
	if q.tem:
		escreve(FORTE, "Já é teu" if tecnica else "Aceso", Vector2(x, fim + 34), 22, BRASA, 0, false)
	elif q.falta != "":
		icone("cadeado", Vector2(x + 11, fim + 26), 11, Color(OSSO, 0.66))
		escreve(TEXTO, q.falta, Vector2(x + 30, fim + 33), cabe(TEXTO, q.falta, 21, w2 - 34), Color(OSSO, 0.86), 0, false)
	else:
		_tecla(Rect2(x, fim, w2 - 12, 50), "Acender", _faz.bind(_escolha), true, "aceita")
	if not p.talentos.is_empty():
		var custo := jogo.heroi.progressao.custo_refazer()
		_tecla(Rect2(x + w2 + 4, fim, w - w2 - 8, 50), "Refazer" if custo == 0 else "Refazer: %d" % custo, _refaz, false)


# ---------- A ficha do ofício, na escolha ----------

func altura_ficha(c: CharacterClassData, w: float) -> float:
	if de_pe():
		return 178.0 + parte(c.traco_enche + " " + c.traco_gasta, w, 19).size() * 25.0
	return 372.0 + parte(c.traco_enche + " " + c.traco_gasta, w, 19).size() * 25.0


## Atributos com que sai de casa, se conjura, o traço, as habilidades e o equipamento.
func _desenha_ficha(c: CharacterClassData, r: Rect2) -> void:
	var pe := de_pe()
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x * 0.47 if pe else r.size.x
	if not pe:
		_lavagem_da_direita(x - 250.0, 0.97)
	for q in DadosCalcada.ATRIBUTOS:
		var v: int = c.atributos()[q.id]
		icone(q.icone, Vector2(x + 10, y + 12), 10, Color(OSSO, 0.85))
		escreve(FORTE, q.nome, Vector2(x + 28, y + 19), 19, Color(OSSO, 0.95), 0, false)
		var b := x + 122.0
		barra(Rect2(b, y + 8, w - 122 - 36, 8), v / ATRIBUTO_CHEIO, BRASA if v >= 12 else Color(0.70, 0.56, 0.40))
		escreve(FORTE, str(v), Vector2(x + w, y + 19), 20, OSSO, 2, false)
		y += 26
	var o := Vector2(x, y + 8) if not pe else Vector2(x + r.size.x * 0.53, r.position.y)
	var texto := "Conjura: quatro casas de feitiços" if c.can_use_magic else "Não conjura: arma, guarda e ofício"
	icone("poder" if c.can_use_magic else "cadeado", o + Vector2(10, 12), 10, Color(MAR if c.can_use_magic else OSSO, 0.95 if c.can_use_magic else 0.7))
	escreve(FORTE, texto, o + Vector2(28, 19), cabe(FORTE, texto, 19, w - 30), Color(OSSO, 0.95), 0, false)
	o.y += 30
	for s in c.unique_signature_skills:
		losango(o + Vector2(10, 11), 11.0, Color(TINTA, 0.8))
		losango(o + Vector2(10, 11), 11.0, Color(BRASA, 0.9 if s.nivel == 1 else 0.45), false)
		icone(s.desenho(), o + Vector2(10, 11), 7, Color(OSSO, 1.0 if s.nivel == 1 else 0.7))
		var quando := "já sabe" if s.nivel == 1 else "nível %d" % s.nivel
		escreve(TEXTO, quando, o + Vector2(w, 18), 17, Color(OSSO, 0.6), 2, false)
		escreve(FORTE, s.titulo(), o + Vector2(28, 18), cabe(FORTE, s.titulo(), 19, w - 100), Color(OSSO, 0.95), 0, false)
		o.y += 26
	y = maxf(y, o.y) + 8
	icone(c.traco_icone, Vector2(x + 12, y + 14), 12, c.traco_cor)
	escreve(TITULO, c.traco_nome, Vector2(x + 32, y + 23), 28, c.traco_cor.lerp(OSSO, 0.3), 0, false)
	var px := x + 44 + TITULO.get_string_size(c.traco_nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	for i in c.traco_max:
		losango(Vector2(px + i * 14, y + 14), 5.0, c.traco_cor)
	y += 28
	y += paragrafo(c.traco_enche + " " + c.traco_gasta, Vector2(x, y), r.size.x, 19, Color(OSSO, 0.92))
	if not pe:
		icone("bolsa", Vector2(x + 10, y + 20), 10, Color(OSSO, 0.7))
		var leva := ", ".join(c.equipamento.values().map(func(e: Array) -> String: return e[1]))
		paragrafo(leva, Vector2(x + 28, y + 8), w - 28, 18, Color(OSSO, 0.72))
