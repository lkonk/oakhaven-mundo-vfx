class_name EscalaCamara
extends RefCounted
## A câmera respira: afasta-se a galope e junto de coisas gigantes, adianta-se ao cavalo e entra na curva.
## Só faz contas; quem mexe na lente é CamaraCalcada. Os números estão em data/camara_escala.tres.
## Para uma criatura contar como gigante: pô-la no grupo "gigantes" com um método `altura_de_gigante() -> float`.

const GRUPO := &"gigantes"
const VEZES := 0.2 # segundos entre procuras: as estátuas não fogem

class Marco:
	var onde := Vector3.ZERO ## no chão, ao centro
	var alto := 0.0
	var raio := 0.0

var dados: CameraScaleData
var jogo: JogoCalcada
var recuo := 0.0 ## metros a somar à distância
var campo := 0.0 ## graus a somar ao campo de vista
var altura := 1.5 ## do ponto que se segue
var ergue := 0.0 ## inclinação a mais, para cima
var rolo := 0.0
var fuga := Vector3.ZERO ## quanto o ponto que se segue sai do herói
var segue := 13.0
var gigante := 0.0 ## 0 a 1, quanto pesa o gigante mais próximo

var _marcos: Array[Marco] = []
var _perto: Marco
var _procura := 0.0
var _chefe := 0.0


func _init(j: JogoCalcada) -> void:
	jogo = j
	dados = load("res://data/camara_escala.tres")


## As construções altas entram uma vez, ao abrir o mundo.
func aprende(obras: ObrasMundo) -> void:
	_marcos.clear()
	for p: ObrasMundo.Peca in obras.pecas:
		if p.alto >= dados.alto_min and p.raio <= dados.raio_max:
			var m := Marco.new()
			m.onde = Vector3(p.meio_.x, p.meio_.y - p.alto * 0.5, p.meio_.z)
			m.alto = p.alto
			m.raio = p.raio
			_marcos.append(m)


func quadro(delta: float, foco: Vector3, giro: float, inclina: float, em_pe: bool) -> void:
	var h := jogo.heroi
	var m := jogo.montaria
	var monta := h.estado == CombatFSM.E.RIDE
	var vel := m.v if monta else h.figura.velocidade
	var corre := smoothstep(0.0, Montaria.GALOPE, vel) if monta else 0.0
	_procura -= delta
	if _procura <= 0.0:
		_procura = VEZES
		_perto = _maior(foco)
		_chefe = _luta()
	var peso := _pesa(foco)
	gigante = _chega(gigante, peso, delta)
	var forca := gigante * (1.0 if monta else dados.a_pe)
	var quer_recuo := (lerpf(dados.recuo_parado, dados.recuo_galope, corre) if monta else 0.0) + forca * dados.recuo_gigante + _chefe
	recuo = lerpf(recuo, quer_recuo, 1.0 - exp(-(2.4 if quer_recuo < recuo else 1.6) * delta))
	var quer_campo := dados.campo_galope * corre if monta else dados.campo_corrida * clampf((vel - 5.0) / 1.7, 0.0, 1.0)
	campo = lerpf(campo, quer_campo + forca * dados.campo_gigante, 1.0 - exp(-3.0 * delta))
	altura = lerpf(altura, lerpf(dados.altura.x, dados.altura.y, corre) if monta else 1.75 if h.estado == CombatFSM.E.SWIM else 1.5, 1.0 - exp(-7.0 * delta))
	ergue = lerpf(ergue, _olha_para_cima(foco, giro, inclina, em_pe) * forca, 1.0 - exp(-1.6 * delta))
	var f := Vector3.ZERO
	var deita := 0.0
	segue = lerpf(segue, dados.segue.x, 1.0 - exp(-3.0 * delta))
	if monta:
		var curva := clampf(m.fisica.w * m.v / 11.0, -1.0, 1.0) # esquerda positiva
		f = m.frente() * dados.adianta * corre - m.global_basis.x * dados.dentro * curva
		deita = curva * dados.rolo if jogo.impacto.com_tremor else 0.0
		segue = lerpf(segue, lerpf(dados.segue.x, dados.segue.y, clampf(absf(m.fisica.puxa) / 5.0, 0.0, 1.0)), 1.0 - exp(-6.0 * delta))
	fuga = fuga.lerp(f, 1.0 - exp(-2.6 * delta))
	rolo = lerpf(rolo, deita, 1.0 - exp(-3.2 * delta))


## Sem passagem suave: ao mudar de lugar ou ao abrir o jogo.
func assenta(foco: Vector3) -> void:
	_perto = _maior(foco)
	gigante = _pesa(foco)
	fuga = Vector3.ZERO
	rolo = 0.0


func _chega(de: float, para: float, delta: float) -> float:
	return lerpf(de, para, 1.0 - exp(-(dados.entra if para > de else dados.sai) * delta))


## Tamanho no olhar: altura a dividir pela distância à parede.
func _tamanho(g: Marco, foco: Vector3) -> float:
	var d := maxf(Vector2(g.onde.x - foco.x, g.onde.z - foco.z).length() - g.raio * 0.7, 4.0)
	return maxf(g.onde.y + g.alto - foco.y, 0.0) / d


func _pesa(foco: Vector3) -> float:
	return smoothstep(dados.tamanho.x, dados.tamanho.y, _tamanho(_perto, foco)) if _perto else 0.0


func _maior(foco: Vector3) -> Marco:
	var bom: Marco = null
	var nota := dados.tamanho.x * 0.6
	for g in _marcos:
		if absf(g.onde.x - foco.x) < 400.0 and absf(g.onde.z - foco.z) < 400.0:
			var t := _tamanho(g, foco)
			if t > nota:
				nota = t
				bom = g
	for n: Node in jogo.get_tree().get_nodes_in_group(GRUPO):
		var c := n as Node3D
		if c and c.has_method(&"altura_de_gigante"):
			var g := Marco.new()
			g.onde = c.global_position
			g.alto = c.call(&"altura_de_gigante")
			g.raio = g.alto * 0.3
			if _tamanho(g, foco) > nota:
				nota = _tamanho(g, foco)
				bom = g
	return bom


## Só ergue o que falta para o topo caber na imagem, e só quando se olha para lá.
func _olha_para_cima(foco: Vector3, giro: float, inclina: float, em_pe: bool) -> float:
	if _perto == null:
		return 0.0
	var a := Vector2(_perto.onde.x - foco.x, _perto.onde.z - foco.z)
	var frente := Vector2(-sin(giro), -cos(giro)).dot(a.normalized())
	var topo := atan2(_perto.onde.y + _perto.alto - foco.y, maxf(a.length(), 6.0))
	return clampf(topo - inclina - (0.56 if em_pe else 0.46), 0.0, dados.ergue) * smoothstep(0.3, 0.8, frente)


## Quem se tem à frente em luta também conta, se for grande.
func _luta() -> float:
	var a := jogo.heroi.alvo
	if a == null or not is_instance_valid(a) or a.ficha.altura < dados.chefe_min:
		return 0.0
	return dados.recuo_chefe * clampf(a.ficha.altura - dados.chefe_min + 0.5, 0.5, 2.0)
