class_name ComandosHud
extends PecaHud
## Toque e botões. A metade esquerda anda, a direita olha; os botões abrem-se em arco à volta do golpe,
## ao alcance do polegar. Um dedo que parte de um botão e arrasta também vira a câmera.
## Com controle ou teclado ficam só o poder, o frasco e os letreiros certos.

const GOLPE := Vector2(-92, -96) ## a partir do canto de baixo à direita da margem
## nome: [distância ao golpe, ângulo em graus, raio]
const ARCO := {
	"golpe": [0.0, 0.0, 58.0],
	"pesado": [124.0, 188.0, 40.0], "esquiva": [124.0, 140.0, 42.0], "salto": [124.0, 92.0, 38.0],
	"defesa": [219.0, 184.0, 38.0], "frasco": [219.0, 152.0, 33.0], "poder": [219.0, 122.0, 46.0], "mira": [219.0, 91.0, 29.0],
	"casa1": [294.0, 147.0, 32.0], "casa2": [294.0, 131.0, 32.0], "casa3": [294.0, 115.0, 32.0], "casa4": [294.0, 99.0, 32.0],
	"forma": [294.0, 163.0, 28.0], "arma": [294.0, 178.0, 27.0], "cavalo": [366.0, 124.0, 29.0], "troca": [366.0, 107.0, 25.0],
}
const COR_CASA := {"controle": Color(0.70, 0.52, 1.0), "forca": Color(0.42, 0.90, 0.70), "dano": Color(1.0, 0.50, 0.26), "guarda": Color(0.80, 0.80, 0.74)}
const ALCANCE := 41.0 ## meio alvo de 44 pontos num iPhone: nenhum botão se falha por ser pequeno
const VARA := 74.0
const LIMPO := 13.0 ## até aqui um dedo que mexe ainda conta como toque

var vara := Vector2.ZERO
var base := Vector2.ZERO

var _botoes := {} # nome -> [centro, raio]
var _dedos := {} # índice -> {papel, andou, nome}
var _apertado := {}
var _pulso := {} # nome -> 0 a 1, o clarão do toque
var _usar_k := 0.0
var _usar := {}


func arruma() -> void:
	super()
	var f := OpcoesCalcada.botoes
	var g := margem.end + GOLPE * f
	_botoes.clear()
	for n: String in ARCO:
		var a: Array = ARCO[n]
		_botoes[n] = [g + Vector2.from_angle(-deg_to_rad(a[1])) * float(a[0]) * f, float(a[2]) * f]
	_botoes["menu"] = [Vector2(margem.end.x - 24, margem.position.y + 28), 25.0]
	base = _casa()


func centro(nome: String) -> Vector2:
	return _botoes[nome][0]


func _casa() -> Vector2:
	return Vector2(margem.position.x + (128 if not de_pe() else 108), margem.end.y - 128)


# ---------- Entrada ----------

func _input(e: InputEvent) -> void:
	if not jogo or not hud.ligado or hud.painel.aberto():
		return
	InputRouter.escuta(e)
	if not jogo.a_correr:
		return
	var escala := size / get_viewport().get_visible_rect().size
	if e is InputEventScreenTouch:
		if e.pressed:
			_toca(e.index, e.position * escala)
		else:
			_larga(e.index, e.position * escala)
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		_arrasta(_dedos[e.index], e.position * escala, e.relative)


func _toca(i: int, p: Vector2) -> void:
	var d := {"papel": "olhar", "andou": 0.0, "nome": ""}
	_dedos[i] = d
	var n := _botao_em(p)
	if n != "":
		d.papel = "botao"
		d.nome = n
		_apertado[n] = true
		_pulso[n] = 0.0
		InputRouter.manda(n)
		return
	n = hud.chamada.alvo(p)
	if n != "":
		d.papel = "chamada"
		d.nome = n
		hud.chamada.aperta(n)
	elif p.distance_to(hud.minimapa.meio) < MinimapaHud.RAIO + 6:
		d.papel = "limpo"
		d.nome = "mapa"
	elif _usar_k > 0.5 and _faixa_usar().grow(12).has_point(p):
		d.papel = "limpo"
		d.nome = "usar"
		_apertado["usar"] = true
	elif p.x < size.x * 0.44 and p.y > size.y * (0.28 if not de_pe() else 0.5):
		d.papel = "vara"
		base = p.clamp(margem.position + Vector2(76, 76), margem.end - Vector2(76, 76))
		vara = Vector2.ZERO


## O botão mais perto do dedo, se o dedo lhe chegou.
func _botao_em(p: Vector2) -> String:
	var melhor := ""
	var perto := INF
	for n: String in _botoes:
		if n == "troca" and not jogo.heroi.assinatura.ativo():
			continue
		var d := p.distance_to(_botoes[n][0])
		if d < maxf(float(_botoes[n][1]) * 1.2, ALCANCE) and d - float(_botoes[n][1]) < perto:
			perto = d - float(_botoes[n][1])
			melhor = n
	return melhor


func _arrasta(d: Dictionary, p: Vector2, passo: Vector2) -> void:
	d.andou += passo.length()
	if d.papel == "vara":
		vara = ((p - base) / VARA).limit_length(1.35)
		if vara.length() > 1.3: # a base vai atrás do dedo
			base += (p - base) - (p - base).limit_length(VARA * 1.35)
		return
	if d.papel in ["chamada", "limpo"] and d.andou > LIMPO: # não era um toque: era a câmera
		_desiste(d)
		d.papel = "olhar"
	if d.papel == "olhar" or d.andou > LIMPO:
		jogo.camara.gira(passo * 1.15 * get_window().content_scale_factor)


func _desiste(d: Dictionary) -> void:
	_apertado.erase(d.nome)
	hud.chamada.aperta("")


func _larga(i: int, p: Vector2) -> void:
	var d: Dictionary = _dedos.get(i, {})
	_dedos.erase(i)
	if d.is_empty():
		return
	_desiste(d)
	match d.papel:
		"vara":
			vara = Vector2.ZERO
			base = _casa()
		"botao":
			if d.nome == "defesa":
				InputRouter.manda("defesa", false)
		"limpo":
			InputRouter.manda(d.nome)
		"chamada":
			if hud.chamada.alvo(p) == d.nome:
				hud.chamada.escolhe(d.nome)


func recomeca() -> void:
	_dedos.clear()
	_apertado.clear()
	_pulso.clear()
	_usar_k = 0.0
	vara = Vector2.ZERO
	base = _casa()
	if jogo and jogo.heroi:
		jogo.heroi.defende = false
		jogo.heroi.mover = Vector2.ZERO
		InputRouter.limpa()
	super()


func avanca(delta: float) -> void:
	var h := jogo.heroi
	if jogo.a_correr and not hud.painel.aberto():
		var m := vara if vara != Vector2.ZERO else InputRouter.vara
		InputRouter.disparar = vara.length() > 1.15 or InputRouter.a_correr()
		h.mover = m.limit_length(1.0) if not h.morto else Vector2.ZERO
		if InputRouter.olhar != Vector2.ZERO:
			jogo.camara.gira(InputRouter.olhar * delta * 560.0)
	elif vara != Vector2.ZERO or not _dedos.is_empty():
		recomeca()
	var u := jogo.usavel()
	if not u.is_empty():
		_usar = u
	_usar_k = move_toward(_usar_k, 0.0 if u.is_empty() else 1.0, delta * 7.0)
	for n: String in _pulso.keys():
		_pulso[n] += delta * 4.5
		if _pulso[n] >= 1.0:
			_pulso.erase(n)
	assina([vara.snappedf(0.02), base, _apertado.keys(), _pulso.values(), h.defende, h.preso, h.forma.pesada(), hud.etiquetas.executavel != null, h.estado == CombatFSM.E.RIDE, h.frascos, int(h.fulgor * 20.0), _estado_das_casas(), jogo.partida.item, h.assinatura.quantos(), jogo.partida.outra, InputRouter.casas_abertas,
		int(_usar_k * 20.0), _usar.get("texto", ""), InputRouter.fisico, InputRouter.marca(), InputRouter.disparar, hud.calma > 0.3, margem])


# ---------- Desenho ----------

func _draw() -> void:
	if not jogo or not hud.ligado:
		return
	if _usar_k > 0.02:
		_desenha_usar()
	if InputRouter.fisico:
		_letreiros()
		return
	var ativo := vara != Vector2.ZERO
	disco(base, VARA, Color(TINTA, 0.22 if ativo else 0.12))
	anel(base, VARA, Color(OSSO, 0.44 if ativo else 0.24))
	for i in 4:
		losango(base + Vector2.from_angle(i * PI * 0.5) * VARA, 3.6, Color(OSSO, 0.50 if ativo else 0.34))
	var q := base + vara.limit_length(1.0) * VARA
	disco(q, 28, Color(BRASA if InputRouter.disparar else OSSO, 0.52 if ativo else 0.20))
	if InputRouter.disparar and ativo:
		icone("correr", q, 15, Color(TINTA, 0.9))
	for n: String in _botoes:
		if n != "troca" or jogo.heroi.assinatura.ativo():
			_botao(n)


func _faixa_usar() -> Rect2:
	var w := FORTE.get_string_size(_usar.get("texto", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 84
	return Rect2(Vector2(size.x * 0.5 - w * 0.5, size.y * (0.76 if not de_pe() else 0.62)), Vector2(w, 56))


func _desenha_usar() -> void:
	var k := smoothstep(0.0, 1.0, _usar_k)
	var r := _faixa_usar()
	r.position.y += 10.0 * (1.0 - k)
	var vivo := _apertado.has("usar")
	faixa(r.grow_individual(18, 0, 44, 0), Color(BRASA, 0.82 * k) if vivo else Color(TINTA, 0.82 * k))
	if not vivo:
		fio(Vector2(r.get_center().x, r.end.y - 3), r.size.x * 0.5, Color(BRASA, 0.85 * k), 7.0)
	var c := r.position + Vector2(32, 28)
	if InputRouter.fisico:
		glifo("usar", c, 16, -1, k)
	else:
		icone("usar", c, 18, Color(TINTA if vivo else BRASA, k))
	escreve(FORTE, _usar.get("texto", ""), r.position + Vector2(64, 36), 23, Color(TINTA if vivo else OSSO, k), 0, false)


func _botao(n: String) -> void:
	var c: Vector2 = _botoes[n][0]
	var r: float = _botoes[n][1]
	var h := jogo.heroi
	var executa: bool = n == "golpe" and hud.etiquetas.executavel != null
	var vivo: bool = executa or _apertado.has(n) or (n == "forma" and h.forma.pesada()) or (n == "defesa" and h.defende) or (n == "mira" and h.preso) or (n == "cavalo" and h.estado == CombatFSM.E.RIDE)
	disco(c, r, Color(BRASA, 0.42) if vivo else Color(TINTA, 0.46))
	anel(c, r, Color(BRASA if vivo else OSSO, 0.95 if vivo else 0.50), n == "golpe")
	if _pulso.has(n):
		var k: float = _pulso[n]
		anel(c, r * (1.0 + 0.34 * k), Color(BRASA, 0.7 * (1.0 - k)))
	var cor := Color(OSSO, 0.96)
	var desenho := n
	match n:
		"poder":
			desenho = _icone_grande()
			if h.assinatura.ativo():
				if h.assinatura.quantos() <= 0 and not GameState.is_training_area:
					cor = Color(OSSO, 0.3)
				_conta(c + Vector2(r * 0.72, r * 0.68), h.assinatura.quantos())
			else:
				anel(c, r - 5, Color(BRASA, 0.62))
		"casa1", "casa2", "casa3", "casa4":
			_casa_de_poder(int(n.right(1)) - 1, c, r)
			return
		"frasco":
			if h.frascos <= 0:
				cor = Color(OSSO, 0.3)
			disco(c + Vector2(r * 0.76, r * 0.70), 12, Color(TINTA, 0.85))
			escreve(FORTE, str(h.frascos), c + Vector2(r * 0.76, r * 0.70 + 7), 20, OSSO, 1, false)
		"arma": # mostra a que está guardada
			desenho = icone_arma(jogo.partida.eq.get("arma" if jogo.partida.outra else "seg", {}))
		"golpe":
			if executa:
				desenho = "mira"
		"forma":
			desenho = "engrenagem"
			for s: float in [-1.0, 1.0]: # duas setas: uma forma, a outra
				losango(c + Vector2(s * (r + 1.0), 0), 5.0, Color(BRASA if h.forma.pesada() == (s > 0.0) else OSSO, 0.9))
	icone(desenho, c, r * (0.60 if n != "troca" else 0.52), cor)


static func icone_arma(i: Dictionary) -> String:
	return {"espada": "espada", "montante": "espadas", "martelo": "malho"}.get(i.get("t", "espada"), i.get("t", "espada"))


## O botão grande: o lume da classe, ou o consumível que está à mão.
func _icone_grande() -> String:
	var h := jogo.heroi
	return PowersRegistry.de(h.assinatura.item()).icone if h.assinatura.ativo() else String(h.caster.classe.basico_escola)


func _conta(q: Vector2, n: int) -> void:
	disco(q, 12, Color(TINTA, 0.85))
	escreve(FORTE, str(n), q + Vector2(0, 7), 20, OSSO, 1, false)


## O feitiço ou a habilidade desta casa (0 a 3); -1 se está por aprender.
func _na_casa(k: int) -> int:
	var h := jogo.heroi
	return h.assinatura.na_casa(k) if h.assinatura.ativo() else h.caster.na_casa(k)


func _estado_das_casas() -> Array:
	return range(4).map(func(k: int) -> Array:
		var i := _na_casa(k)
		return [i, int(jogo.descanso(i) * 80.0) if i >= 0 else 0])


## Uma casa: a cor diz a categoria, a sombra que desce diz quanto falta, e o número os segundos.
func _casa_de_poder(k: int, c: Vector2, r: float) -> void:
	var i := _na_casa(k)
	if i < 0:
		icone("cadeado", c, r * 0.5, Color(OSSO, 0.34))
		return
	var h := jogo.heroi
	var falta := jogo.descanso(i)
	var seg := jogo.magia.segundos(i)
	var cor: Color = COR_CASA[PowersRegistry.categoria(i)]
	var n := PowersRegistry.custo(i)
	var paga: bool = h.fulgor >= n - 0.001 or GameState.is_training_area
	var pronto: bool = falta <= 0.0 and paga
	icone(PowersRegistry.de(i).icone, c, r * 0.62, Color(OSSO, 0.97 if pronto else 0.34))
	if falta > 0.0:
		draw_arc(c, r - 4, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - falta), 40, cor, 3.6, true)
		if seg > 0.6:
			escreve(FORTE, str(ceili(seg)), c + Vector2(0, 9), 25, Color(OSSO, 0.98), 1)
	else:
		draw_arc(c, r - 4, 0, TAU, 40, Color(cor, 0.95 if paga else 0.35), 2.6, true)
	for g in n:
		var q := c + Vector2((g - (n - 1) * 0.5) * 13, r + 1)
		losango(q, 6.0, TINTA)
		losango(q, 4.2, BarrasHud.FULGOR if h.fulgor > g + 0.999 or GameState.is_training_area else Color(0.32, 0.44, 0.52))


## Com controle ou teclado, só o que muda: as quatro casas, o botão grande, o frasco e as letras certas.
func _letreiros() -> void:
	var h := jogo.heroi
	var c := margem.end + Vector2(-52, -70)
	disco(c, 42, Color(TINTA, 0.62))
	anel(c, 42, Color(BRASA if InputRouter.casas_abertas else OSSO, 0.9 if InputRouter.casas_abertas else 0.45))
	icone(_icone_grande(), c, 25, Color(OSSO, 0.96 if not h.assinatura.ativo() or h.assinatura.quantos() > 0 or GameState.is_training_area else 0.3))
	if h.assinatura.ativo():
		_conta(c + Vector2(31, 28), h.assinatura.quantos())
	glifo("poder", c + Vector2(0, 54), 14)
	var f := c - Vector2(100, 0)
	disco(f, 32, Color(TINTA, 0.62))
	anel(f, 32, Color(OSSO, 0.45))
	icone("frasco", f, 20, Color(OSSO, 0.96 if h.frascos > 0 else 0.3))
	_conta(f + Vector2(25, 22), h.frascos)
	glifo("frasco", f + Vector2(0, 54), 14)
	for k in 4:
		var q := c + Vector2(-(3 - k) * 78.0 + 8.0, -122)
		disco(q, 32, Color(TINTA, 0.62))
		anel(q, 32, Color(BRASA if InputRouter.casas_abertas else OSSO, 0.8 if InputRouter.casas_abertas else 0.35))
		_casa_de_poder(k, q, 32)
		glifo("casa%d" % (k + 1), q - Vector2(0, 46), 12)
