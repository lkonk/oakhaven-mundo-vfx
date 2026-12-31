class_name FiguraFera
extends Figura
## Um bicho com os mesmos comandos de uma figura de gente, para o inimigo não ter de saber a diferença.

const TOM := {"gargula": Color(0.62, 0.66, 0.74)}
const NOMES := {"ferido_b": "ferido", "derrubado": "ferido", "chamar": "sopra", "magia_solta": "", "magia_abre": "sopra", "levantar": ""}

var bicho: BichoVivo


func _monta() -> void:
	bicho = BichoVivo.new()
	add_child(bicho)
	bicho.prepara({"gargula": "draco"}.get(quem, quem), 0, TOM.get(quem, Color.WHITE))
	scale = Vector3.ONE * float(Elenco.LISTA.get(quem, {}).get("escala", 1.0))
	esqueleto = bicho.esqueleto
	malhas = [bicho.malha]
	pes = PesNoChao.new() # só para quem lhe mexe no peso: as patas já vêm assentes
	pes.active = false
	add_child(pes)
	bicho.acabou.connect(func(n: String) -> void:
		acao = ""
		acabou.emit(n))


func faz(nome: String, opcoes := {}) -> void:
	var n: String = NOMES.get(nome, nome)
	if n == "":
		return
	acao = nome
	bicho.faz(n, opcoes.get("ritmo", 1.0), opcoes.get("entra", 0.12), opcoes.get("fixa", false))


func apressa(ritmo: float) -> void:
	bicho.apressa(ritmo)


func solta_acao(_sai := 0.2) -> void:
	acao = ""
	bicho.larga()


func anima(delta: float) -> void:
	bicho.velocidade = velocidade / scale.x
	bicho.anima(delta)
	if _clarao > 0.0:
		_clarao = maxf(_clarao - delta * 6.5, 0.0)
		bicho.malha.set_instance_shader_parameter("clarao", _clarao)


func empunha(_nome: String, _par := false) -> void:
	pass


func osso(_nome: String) -> Vector3:
	return bicho.osso("cab").origin


func boca() -> Vector3:
	return bicho.osso("cab").origin
