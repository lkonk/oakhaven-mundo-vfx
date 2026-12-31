class_name NpcCallChip
extends PecaHud
## Chamada compacta: diz quem espera, para que lado e a que distância; ao pé dos viajantes deixa decidir ali mesmo.
## Fica por baixo do minimapa, fora do centro. Só conta um toque limpo dentro do botão desenhado:
## um dedo que arrasta por cima dele continua a virar a câmera.

const MURO := Vector3(-260, 9, 221) ## à frente da porta das Ruínas da Portagem
const CHAMA := 400.0 ## mais longe do que isto não se chama ninguém
const PERTO := 16.0 ## metros a que já se pode decidir
const ALTO := 46.0

var _alvos: Array[Array] = [] # [Rect2, ação]
var _que := {} # {icone, texto, onde, gente}
var _k := 0.0
var _apertado := ""


func recomeca() -> void:
	_k = 0.0
	_apertado = ""
	super()


## O botão debaixo do dedo: "abrir", "recusar", "ver", "mapa" ou "".
func alvo(p: Vector2) -> String:
	if _k < 0.6:
		return ""
	for a in _alvos:
		if (a[0] as Rect2).grow_individual(3, 6, 3, 12).has_point(p):
			return a[1]
	return ""


func aperta(nome: String) -> void:
	_apertado = nome


func escolhe(nome: String) -> void:
	_apertado = ""
	match nome:
		"abrir":
			jogo.painel.decide(true)
		"recusar":
			jogo.painel.decide(false)
		"ver":
			jogo.painel.repara()
		"mapa":
			InputRouter.manda("mapa")


## Quem chama agora. Só um de cada vez, os viajantes primeiro.
func _chama() -> Dictionary:
	if GameState.is_training_area or ate_a_porta(jogo.heroi.global_position) > CHAMA:
		return {}
	if jogo.espera_gente():
		return {"icone": "gente", "texto": "Viajantes à porta", "onde": MURO, "gente": true}
	var r := jogo.partida.recado
	if r.get("feito", false) and not r.get("pago", false):
		for m in jogo.moradores:
			if m.ficha.servico == "recado":
				return {"icone": "fala", "texto": String(m.ficha.nome).get_slice(",", 0) + " espera-te", "onde": m.global_position, "gente": false}
	return {}


static func ate_a_porta(p: Vector3) -> float:
	return Vector2(p.x - MURO.x, p.z - MURO.z).length()


func longe() -> float:
	var d: Vector3 = _que.onde - jogo.heroi.global_position
	return Vector2(d.x, d.z).length()


## Radianos que a seta roda: zero é em frente da câmera.
func _rumo() -> float:
	var d: Vector3 = _que.onde - jogo.heroi.global_position
	var b := jogo.camara.lente.global_basis
	return Vector2(-b.z.x, -b.z.z).angle_to(Vector2(d.x, d.z))


func avanca(delta: float) -> void:
	var q := _chama()
	_k = move_toward(_k, 0.0 if q.is_empty() else 1.0, delta * 3.0)
	if not q.is_empty():
		_que = q
	elif _k <= 0.0:
		_que = {}
	if _que.is_empty():
		_alvos.clear()
		assina([])
		return
	var d := longe()
	assina([_que.texto, int(d if d < 60.0 else snappedf(d, 5.0)), int(_rumo() * 14.0), int(_k * 20.0), _apertado, d < PERTO, hud.minimapa.fundo(), margem])


func _draw() -> void:
	_alvos.clear()
	if not jogo or not hud.ligado or _que.is_empty():
		return
	var y := hud.minimapa.fundo() + 8 - 14.0 * (1.0 - smoothstep(0.0, 1.0, _k))
	if _que.gente and longe() < PERTO:
		_perto(y)
	else:
		_longe(y)


func _longe(y: float) -> void:
	var t: String = _que.texto
	var m := "%d m" % int(longe() if longe() < 60.0 else snappedf(longe(), 5.0))
	var w := FORTE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + FORTE.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 96
	var r := Rect2(margem.end.x - w, y, w, ALTO)
	faixa(r.grow_individual(20, 0, 26, 0), Color(TINTA, 0.78 * _k), true)
	icone(_que.icone, r.position + Vector2(18, ALTO * 0.5), 14, Color(BRASA, _k))
	escreve(FORTE, t, r.position + Vector2(39, ALTO * 0.5 + 7), 20, Color(OSSO, _k), 0, false)
	icone("seta", Vector2(r.end.x - FORTE.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x - 26, r.get_center().y), 11, Color(BRASA, _k), _rumo())
	escreve(FORTE, m, Vector2(r.end.x - 6, r.get_center().y + 7), 20, Color(OSSO, 0.86 * _k), 2, false)
	_alvos.append([r, "mapa"])


func _perto(y: float) -> void:
	var c: Dictionary = DadosCalcada.CARAVANAS[int(jogo.partida.caravana.i)]
	var l: Array[Array] = [["ver", "olho", "Ver"], ["abrir", "abrir", "Entrem"], ["recusar", "recusar", "Sigam"]]
	var x := margem.end.x
	var larguras := []
	for q in l:
		larguras.append(FORTE.get_string_size(q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 52)
	var w := 0.0
	for q: float in larguras:
		w += q + 6
	x -= w
	mancha(Vector2(x + w * 0.5, y + 36), Vector2(w * 0.78, 86), Color(TINTA, 0.50 * _k))
	escreve(TITULO, c.nome, Vector2(margem.end.x - 6, y + 22), cabe(TITULO, c.nome, 27, 330), Color(OSSO, _k), 2)
	y += 32
	for i in l.size():
		var r := Rect2(x, y, larguras[i], ALTO)
		var vivo: bool = _apertado == l[i][0]
		faixa(r.grow_individual(6, 0, 12, 0), Color(BRASA, 0.80 * _k) if vivo else Color(TINTA, 0.84 * _k), i == 0)
		icone(l[i][1], r.position + Vector2(20, ALTO * 0.5), 13, Color(TINTA if vivo else BRASA, _k))
		escreve(FORTE, l[i][2], r.position + Vector2(38, ALTO * 0.5 + 7), 20, Color(TINTA if vivo else OSSO, _k), 0, false)
		_alvos.append([r, l[i][0]])
		x += larguras[i] + 6
