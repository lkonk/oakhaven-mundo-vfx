class_name WeaponFormComponent
extends Node
## A arma de duas formas: rápida (a de sempre) e pesada ou estendida. Guarda a forma de cada arma,
## compõe os golpes da segunda a partir de WeaponFormData e manda a peça mudar na mão.

signal mudou(pesada: bool, dados: WeaponFormData)

var h: HeroiCalcada
var dados: WeaponFormData
var arma := ""

var _pesadas := {} # arma -> está na forma pesada
var _base := {}
var _outra := {}


func pesada() -> bool:
	return dados != null and _pesadas.get(arma, false)


## Ao pegar numa arma: fica com os golpes das duas formas e devolve os da atual.
func pega(nome: String, ficha: Dictionary) -> Dictionary:
	arma = nome
	dados = WeaponFormData.de(nome)
	_base = ficha
	_outra = _compoe(ficha) if dados else {}
	if dados:
		h.figura.prepara_forma(dados)
		h.figura.forma(1.0 if pesada() else 0.0, true)
	return ficha_atual()


func ficha_atual() -> Dictionary:
	return _outra if pesada() else _base


func nome() -> String:
	return dados.nome if pesada() else String(_base.get("arma", ""))


func muda() -> void:
	if dados == null:
		return
	_pesadas[arma] = not pesada()
	h.figura.forma(1.0 if pesada() else 0.0)
	mudou.emit(pesada(), dados)


## O golpe que se dá ao mudar a meio da série. Chamar já depois de `muda`.
func golpe_de_troca() -> Dictionary:
	var g: Dictionary = (dados.abre if pesada() else dados.fecha).duplicate()
	var primeiro: Dictionary = ficha_atual().combo[0]
	var outro: Dictionary = (_base if pesada() else _outra).combo[0]
	g.dano = float(g.dano) * maxf(float(primeiro.dano), float(outro.dano))
	g.raio = float(g.raio) + maxf(maxf(float(primeiro.raio), float(outro.raio)), 2.4)
	g.troca = true
	return g


func _compoe(base: Dictionary) -> Dictionary:
	var f := base.duplicate(true)
	f.arma = dados.nome
	f.folego_k = dados.folego
	f.abala_k = dados.abala
	if dados.rasto.a > 0.0:
		f.rasto = dados.rasto
	if not dados.golpes.is_empty():
		f.merge(dados.golpes.duplicate(true), true)
		if dados.firme:
			for g: Dictionary in f.combo + [f.pesado]:
				g.firme = true
		return f
	f.chega = float(f.chega) + dados.alcance
	for g: Dictionary in f.combo + [f.pesado, f.investe]:
		g.ritmo = float(g.get("ritmo", 1.0)) * dados.ritmo
		g.dano = float(g.dano) * dados.dano
		if dados.firme:
			g.firme = true
		if float(g.raio) > 0.0:
			g.raio = float(g.raio) + dados.alcance
			g.arco = minf(float(g.arco) * dados.arco, 360.0)
	return f
