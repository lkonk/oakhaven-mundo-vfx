class_name BarrasHud
extends PecaHud
## Canto de cima à esquerda: nível, Vida, Fôlego, Aprumo, gemas de Fulgor e o que se traz no saco.
## A barra do chefe, ao meio, também é daqui. Com tudo cheio e calmo as barras recuam.

const VIDA := Color(0.72, 0.13, 0.10)
const RALLY := Color(0.93, 0.56, 0.20) ## a vida que ainda se pode ganhar a bater
const FOLEGO := Color(0.58, 0.62, 0.36)
const APRUMO := Color(0.70, 0.66, 0.58)
const FULGOR := Color(0.52, 0.80, 0.94)

var _vida_lenta := 1.0
var _chefe: InimigoCalcada
var _chefe_lento := 1.0
var _forca := 1.0


func recomeca() -> void:
	_vida_lenta = 1.0
	_chefe = null
	super()


func novo_chefe(i: InimigoCalcada) -> void:
	_chefe = i
	_chefe_lento = 1.0
	if i:
		AudioBusManager.musica("chefe")


func avanca(delta: float) -> void:
	var h := jogo.heroi
	var p := jogo.partida
	_vida_lenta = lerpf(_vida_lenta, h.vida / h.vida_max, 1.0 - exp(-3.0 * delta))
	if _chefe:
		if not _chefe.ativo:
			_chefe = null
		else:
			_chefe_lento = lerpf(_chefe_lento, maxf(_chefe.vida, 0.0) / _chefe.vida_cheia, 1.0 - exp(-3.0 * delta))
	var cheio := h.vida >= h.vida_max * 0.995 and h.folego >= h.folego_max * 0.98 and hud.calma > 0.9
	_forca = move_toward(_forca, 0.66 if cheio else 1.0, delta * (0.8 if cheio else 5.0))
	assina([h.fsm.laco, int(h.fsm.folga_do_laco() * 20.0), int(h.vida * 2.0), int(h.rally.guardado * 3.0), int(_vida_lenta * 400.0), h.vida_max, int(h.folego), int(h.aprumo), int(h.fulgor * 40.0), h.traco.n, h.traco.maximo(), p.lumes, h.oficio.familia, int(h.oficio.carga), int(h.curar_em * 4.0),
		p.xp, p.pontos, p.gente, p.turfa, p.ferro, p.moedas, int(hud.calma * 20.0), int(_forca * 30.0),
		_mostra_chefe(), int(_chefe_lento * 400.0) if _chefe else 0, int(_chefe.vida) if _chefe else 0, margem])


func _mostra_chefe() -> bool:
	return _chefe != null and _chefe.ativo and _chefe.estado != InimigoCalcada.E.RONDA and _chefe.longe_de(jogo.heroi) < 60.0


func _draw() -> void:
	if not jogo or not hud.ligado:
		return
	var h := jogo.heroi
	var p := jogo.partida
	var o := margem.position + Vector2(34, 36)
	var largo := minf(270.0, size.x * 0.34)
	mancha(o + Vector2(largo * 0.42, 14), Vector2(largo * 1.0, 104), Color(TINTA, 0.30 + 0.26 * _forca))
	# anel: a experiência à volta, o nível no meio
	var n := p.nivel()
	var de := DadosCalcada.xp_de(n)
	disco(o, 29, Color(TINTA, 0.74))
	anel(o, 31, Color(OSSO, 0.40), true)
	draw_arc(o, 26.5, -PI * 0.5, -PI * 0.5 + TAU * clampf(float(p.xp - de) / maxf(DadosCalcada.xp_de(n + 1) - de, 1.0), 0.0, 1.0), 40, BRASA, 2.6, true)
	escreve(TITULO, str(n), o + Vector2(0, 11), 32, OSSO, 1)
	if p.pontos > 0 or p.lumes > 0:
		losango(o + Vector2(23, -23), 9.0, TINTA)
		losango(o + Vector2(23, -23), 6.5, BRASA)
	var b := o + Vector2(42, -27)
	barra(Rect2(b, Vector2(largo * minf(h.vida_max / 140.0, 1.0), 11)), h.vida / h.vida_max, Color(VIDA, _forca), _vida_lenta)
	if h.rally.guardado > 0.5: # rally
		var barra_vida := Rect2(b, Vector2(largo * minf(h.vida_max / 140.0, 1.0), 11))
		var de_k := h.vida / h.vida_max
		var ate_k := minf(de_k + h.rally.guardado / h.vida_max, 1.0)
		var pulsa := 0.78 + 0.22 * sin(Time.get_ticks_msec() * 0.012)
		tinta(Rect2(BARRA.position + Vector2(BARRA.size.x * de_k, 0), Vector2(BARRA.size.x * (ate_k - de_k), BARRA.size.y)),
			Rect2(barra_vida.position + Vector2(barra_vida.size.x * de_k, 0), Vector2(barra_vida.size.x * (ate_k - de_k), barra_vida.size.y)), Color(RALLY, pulsa))
	barra(Rect2(b + Vector2(-1, 17), Vector2(largo * 0.80, 7)), h.folego / h.folego_max, Color(FOLEGO, _forca))
	barra(Rect2(b + Vector2(-3, 29), Vector2(largo * 0.62, 4.5)), h.aprumo / h.aprumo_max, Color(APRUMO, _forca))
	var g := b + Vector2(7, 51)
	for i in 3: # fulgor
		var c := g + Vector2(i * 23, 0)
		var q := clampf(h.fulgor - i, 0.0, 1.0)
		if q >= 1.0:
			mancha(c, Vector2(20, 20), Color(FULGOR, 0.42))
		losango(c, 9.0, Color(TINTA, 0.80))
		if q > 0.02:
			losango(c, 7.0 * q, FULGOR if q >= 1.0 else Color(0.32, 0.48, 0.58))
		losango(c, 8.6, Color(OSSO, 0.62), false)
	var classe := h.traco.classe # o traço do ofício: hastes, brasas, gotas ou velas
	for i in h.traco.maximo():
		var c := g + Vector2(80 + i * 17, 0)
		if i < h.traco.n:
			mancha(c, Vector2(15, 15), Color(classe.traco_cor, 0.45))
		icone(classe.traco_icone, c, 8.5, classe.traco_cor.lerp(OSSO, 0.25) if i < h.traco.n else Color(OSSO, 0.26))
	for i in h.oficio.carga_max: # a medida da segunda arma
		var c := g + Vector2(94 + h.traco.maximo() * 17 + i * 15, 0)
		losango(c, 5.6, Color(TINTA, 0.8))
		losango(c, 4.6, h.ficha.rasto if h.oficio.carga >= i + 0.99 else Color(OSSO, 0.28), h.oficio.carga >= i + 0.99)
	if p.heroi == "gaspar" and h.curar_em > 0.0:
		draw_arc(g + Vector2(94 + h.traco.maximo() * 17 + h.oficio.carga_max * 15, 0), 8, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - h.curar_em / 14.0), 20, BRASA, 2.4, true)
	if hud.calma > 0.02:
		_saco(Vector2(margem.position.x + 14, o.y + 62), hud.calma)
	if h.fsm.laco > 0 and hud.calma < 0.35:
		_laco(Vector2(margem.position.x + 82, o.y + 58), h.fsm)
	if _mostra_chefe():
		_barra_chefe()


## O laço: um elo por cada troca entre arma e feitiço, a apagar-se enquanto não vem a seguinte.
func _laco(o: Vector2, f: CombatFSM) -> void:
	var folga := f.folga_do_laco()
	for i in f.laco:
		draw_arc(o + Vector2(i * 11, 0), 7.0, 0, TAU, 20, Color(TINTA, 0.8), 4.5, true)
		draw_arc(o + Vector2(i * 11, 0), 7.0, 0, TAU, 20, Color(BRASA, 0.35 + 0.65 * folga), 2.2, true)
	escreve(FORTE, "+%d%%" % roundi((f.bonus() - 1.0) * 100.0), o + Vector2(f.laco * 11 + 6, 7), 20, Color(OSSO, 0.45 + 0.55 * folga), 0)


func _saco(o: Vector2, forca: float) -> void:
	var p := jogo.partida
	mancha(o + Vector2(118, 0), Vector2(230, 40), Color(TINTA, 0.55 * forca))
	for q: Array in [["gente", p.gente], ["turfa", p.turfa], ["ferro", p.ferro], ["moedas", p.moedas]]:
		var t := str(q[1])
		icone(q[0], o, 11.5, Color(OSSO, 0.88 * forca))
		escreve(FORTE, t, o + Vector2(16, 7), 21, Color(OSSO, 0.96 * forca))
		o.x += 44 + FORTE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x


func _barra_chefe() -> void:
	var w := minf(520.0, size.x * 0.44) if not de_pe() else margem.size.x - 90.0
	var c := Vector2(size.x * 0.5, margem.position.y + (46.0 if not de_pe() else 228.0))
	mancha(c + Vector2(0, -8), Vector2(w * 0.62, 60), Color(TINTA, 0.50))
	escreve(TITULO, _chefe.chama_se(), c - Vector2(0, 12), cabe(TITULO, _chefe.chama_se(), 31, w), OSSO, 1)
	barra(Rect2(c - Vector2(w * 0.5, 0), Vector2(w, 9)), _chefe.vida / _chefe.vida_cheia, MAR, _chefe_lento)
	for s: float in [-1.0, 1.0]:
		losango(c + Vector2(s * (w * 0.5 + 9), 4.5), 4.5, Color(BRASA, 0.9))
