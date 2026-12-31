class_name FogoCalcada
extends Node3D
## Um lume: fogo da calçada, fogueira de vigia ou tocha. Só imagem e estado; as regras estão no jogo.

signal mudou(aceso: bool)

const CENA := preload("res://mundo_vfx/mundo/braseiro.tscn")
enum Tipo { FOGO, FOGUEIRA, TOCHA }

var tipo := Tipo.TOCHA
var aceso := false
var id := ""
## Resistência ao sopro do Sineiro, 0 a 1.
var folga := 1.0

var _b: Node3D
var _luz: OmniLight3D
var _chama: Node3D


static var _ferro: StandardMaterial3D


## Ferro batido que ainda se lê à sombra.
static func _ferro_claro() -> StandardMaterial3D:
	if _ferro == null:
		_ferro = StandardMaterial3D.new()
		_ferro.albedo_color = Color(0.36, 0.35, 0.38)
		_ferro.metallic = 0.2
		_ferro.roughness = 0.75
	return _ferro


static func cria(pai: Node3D, qual: Tipo, onde: Vector3, ja := true) -> FogoCalcada:
	var f := FogoCalcada.new()
	f.tipo = qual
	pai.add_child(f)
	f.global_position = onde
	ProxyContract.marca(f, ProxyContract.CHAO)
	f._b = CENA.instantiate()
	f.add_child(f._b)
	f._luz = f._b.get_node("Luz")
	f._chama = f._b.get_node("Chama")
	for n: String in ["Pe", "Taca"]:
		(f._b.get_node(n) as MeshInstance3D).material_override = _ferro_claro()
	f._luz.distance_fade_enabled = true
	f._luz.distance_fade_begin = 52.0
	f._luz.distance_fade_length = 16.0
	match qual:
		Tipo.FOGO:
			f._b.scale = Vector3.ONE * 1.35
			f._b.position.y = 0.72
			f._b.set("alcance", 17.0)
		Tipo.FOGUEIRA:
			for n in ["Pe", "Taca"]:
				(f._b.get_node(n) as Node3D).visible = false
			f._chama.position.y = 0.1
			f._chama.scale = Vector3(1.0, 0.8, 1.0)
			f._luz.position.y = 1.3
			f._b.set("alcance", 11.0)
			var m := MeshInstance3D.new()
			m.mesh = PecasCalcada.da("fogueira")
			f.add_child(m)
		Tipo.TOCHA:
			f._b.set("alcance", 9.5)
	f.aceso = not ja
	f.acende(ja)
	return f


func acende(sim: bool) -> void:
	folga = 1.0
	if sim == aceso:
		return
	aceso = sim
	_luz.visible = sim
	_chama.visible = sim
	mudou.emit(sim)
