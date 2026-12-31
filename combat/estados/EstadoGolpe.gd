class_name EstadoGolpe
extends EstadoHeroi
## O golpe da arma: preparo, pancada (a HitBox abre), recuperação que se corta na janela certa.
## Guarda também a série e serve os golpes dados a cavalo (MountedCombatComponent), que não passam por este estado.

@export var hitbox: HitBox3D

## O golpe em curso, já com o que o ofício lhe juntou.
var atual := {}
## Pancadas já dadas neste golpe, e lugar na série.
var bateu := 0
var passo_n := 0

var _peso := 0.0
var _centro := Vector3.ZERO
var _sentiu := false # a pausa e o tremor desta pancada já saíram


func _ready() -> void:
	hitbox.tocou.connect(_tocou)


func comeca(g: Dictionary) -> void:
	h.fsm.gasta()
	if h.folego < 6.0:
		return
	h.folego = maxf(h.folego - (9.0 if not g.get("forte", false) else 18.0) * float(h.ficha.get("folego_k", 1.0)), 0.0)
	h.estado = estado
	g = h.oficio.prepara(g)
	atual = g
	bateu = 0
	acel = 22.0
	var m := h.jogo.mestre
	var para := h.para_onde() if h.mover.length() > 0.2 else h.frente()
	var a := h.alvo if h.preso else m.mais_perto(h.global_position, para, float(h.ficha.chega))
	h.sentido = ((a.global_position - h.global_position) * Vector3(1, 0, 1)).normalized() if a else para.normalized()
	h.figura.faz(g.a, {"ritmo": g.get("ritmo", 1.0), "entra": 0.07, "sai": 0.22})
	if not g.has("tiro") and not g.has("circulo"):
		h.rasto.comeca(h.figura)
	if g.get("atravessa", false): # passa por entre eles
		h.descansa(0.4)
		h.collision_mask = 1
	if g.get("recua", false):
		h.arremessa(-h.sentido * 15.0, 0.24)
		h.descansa(0.3)


## Muda a forma da arma e bate no mesmo gesto. A série continua do segundo golpe, já na forma nova.
func troca_de_forma() -> void:
	h.transforma()
	passo_n = 0
	comeca(h.forma.golpe_de_troca())
	atual.de = h.ficha.combo[0]


func quadro(delta: float, rumo: Vector3, forca: float, no_chao: bool) -> Vector3:
	var c := h.fsm.t * float(atual.get("ritmo", 1.0))
	var bate: float = atual.bate
	h.vira(delta, h.sentido, 16.0 if c < bate else 0.0)
	if bateu == 0 and c >= bate or bateu == 1 and atual.has("bate2") and c >= float(atual.bate2):
		bateu += 1
		pancada()
	if hitbox.aberta and not atual.has("chao"):
		hitbox.segue(h.global_position + h.sentido * 0.4)
	var ultima := bate if not atual.has("bate2") else float(atual.bate2)
	if bateu > (1 if atual.has("bate2") else 0) or bateu > 0 and c >= bate + dados.corta_golpe:
		if c >= (ultima if bateu > 1 or not atual.has("bate2") else bate) + dados.corta_golpe:
			h.rasto.para()
	if _corta(c, bate, ultima, no_chao):
		return Vector3.ZERO
	if c >= float(atual.fim):
		h.estado = CombatFSM.E.IDLE
		if forca > 0.1:
			h.figura.solta_acao(0.25)
		elif atual.has("volta"):
			h.figura.faz(atual.volta, {"entra": 0.05, "sai": 0.3})
		return rumo * h.ANDA
	# avança até ao alcance de quem está à frente, nunca por cima dele
	var chega_se := 1.0 if not atual.get("atravessa", false) else -9.0
	var q := h.alvo if h.preso and h.alvo else h.jogo.mestre.mais_perto(h.global_position, h.sentido, 5.0)
	var d := ((q.global_position - h.global_position) * Vector3(1, 0, 1)).length() - q.ficha.raio if q else INF
	if float(atual.passo) > 0.0 and c > bate - 0.2 and c < bate + 0.03 and d > chega_se:
		return h.sentido * float(atual.passo) / 0.23
	return Vector3.ZERO


## A recuperação corta-se logo a seguir à pancada. A esquiva e o aparo um pouco mais cedo do que o resto.
func _corta(c: float, bate: float, ultima: float, no_chao: bool) -> bool:
	var feito := bateu > 1 or not atual.has("bate2")
	var de := ultima if feito else bate
	if bateu == 0 or c < de + dados.corta_esquiva or not feito and c > float(atual.bate2) - 0.05:
		return false
	var ordem := h.fsm.ordem
	if h.defende and ordem == "" and no_chao or ordem == "esquiva" and h.folego > 5.0:
		h.estado = CombatFSM.E.IDLE
		h.ouve(no_chao)
		return true
	if c < de + dados.corta_golpe or not feito:
		return false
	if ordem == "forma" and h.forma.dados:
		troca_de_forma()
		return true
	if ordem == "golpe" and h.execucao.procura():
		h.estado = CombatFSM.E.IDLE
		h.ouve(no_chao)
		return true
	if ordem == "golpe" and atual.get("de", atual) in h.ficha.combo:
		passo_n = (passo_n + 1) % h.ficha.combo.size()
		comeca(h.ficha.combo[passo_n])
		return true
	if h.fsm.corta():
		h.estado = CombatFSM.E.IDLE
		h.ouve(no_chao)
		return true
	return false


func sai() -> void:
	hitbox.fecha()
	h.rasto.para()


## A pancada em si: abre a HitBox, ou solta o tiro. `aberta`: segundos que fica a ver (a cavalo, mais).
func pancada(aberta := -1.0) -> void:
	var j := h.jogo
	var p := j.partida
	var dir := h.sentido
	_peso = float(atual.dano) * p.forca() * h.fsm.bonus()
	var mira := h.alvo if h.preso else j.mestre.mais_perto(h.global_position, dir, float(h.ficha.chega) if float(h.ficha.chega) > 9.0 else 15.0)
	if atual.has("circulo"):
		h.curar_em = 14.0
		j.abre_circulo(j.no_chao(h.global_position))
		return
	if atual.has("tiro"):
		h.dispara(_peso, mira)
		h.oficio.remata(atual, h.global_position, dir, _peso)
		return
	_centro = h.global_position + dir * 0.4
	if atual.has("chao"):
		_centro = j.no_chao(h.global_position + dir * 1.7)
		j.efeitos.pancada(_centro, atual.chao)
		AudioBusManager.toca("pancada", _centro, -2.0)
		j.camara.treme(0.3)
	AudioBusManager.toca("corta", h.global_position)
	if atual.has("lua"):
		j.efeitos.meia_lua(h.global_position + Vector3(0, 1.05, 0), h.rotation.y, float(atual.raio), h.ficha.rasto)
	_sentiu = false
	j.objetos.bate(_centro, float(atual.raio), dir, float(atual.arco) if not atual.has("chao") else 360.0, atual.get("forte", false))
	var leque := float(atual.arco) if not atual.has("chao") else 360.0
	if atual.get("atravessa", false): # já passou por quem queria ferir: apanha também quem ficou para trás
		leque = 360.0
		_centro -= dir * 1.2
	var n := hitbox.abre(_centro, atual.raio, dir, leque, dados.hitbox_aberta if aberta < 0.0 else aberta)
	h.oficio.remata(atual, _centro, dir, _peso)
	if h.quem == "fernao" and h.oficio.familia == "":
		n += _calor(n)
	if p.tem("brasa") and atual.get("de", {}) == h.ficha.combo[2]:
		j.efeitos.anel(_centro, Color(1.0, 0.4, 0.1), 4.0)
		j.mestre.fere(_centro, 3.8, 16.0 * p.fe(), Vector3.ZERO, 360.0, 2.0)
	if n > 0:
		h.fsm.elo("arma")
		h.acende_fulgor(0.10 * minf(n, 3) * (1.6 if atual.get("forte", false) else 1.0))
		_sente()


## O martelo de Fernão aquece a cada golpe certeiro; com cinco brasas, o Pesado rebenta.
func _calor(n: int) -> int:
	if atual.has("calor") and h.calor >= 5:
		var j := h.jogo
		h.calor = 0
		j.efeitos.anel(_centro, Color(1.0, 0.42, 0.1), 6.0)
		j.efeitos.fagulhas(_centro)
		AudioBusManager.toca("estoura", _centro, 3.0)
		j.camara.treme(0.7)
		return j.mestre.fere(_centro, 5.5, 70.0 * j.partida.forca(), Vector3.ZERO, 360.0, 9.0)
	if n > 0:
		h.calor = mini(h.calor + 1, 5)
	return 0


## A HitBox tocou num corpo: aqui, e só aqui, o golpe fere.
func _tocou(b: HurtBox3D) -> void:
	var i := b.dono as InimigoCalcada
	if i == null or i.morto or not i.ativo:
		return
	h.oficio.acerta(i, _peso, _centro, 5.0 if atual.get("forte", false) else 2.5, atual.get("forte", false), atual.get("pesado", false))
	if not i.morto and h.ficha.has("abala_k"):
		i.abala(_peso * float(h.ficha.abala_k))
	_sente()


## Peso da pancada, uma vez por cada uma: a câmera cede e o mundo para um instante.
func _sente() -> void:
	if _sentiu:
		return
	_sentiu = true
	var forte: bool = atual.get("forte", false)
	h.jogo.camara.golpe(h.sentido, 0.34 if forte else 0.18)
	h.jogo.impacto.para(0.085 if forte else 0.045)
