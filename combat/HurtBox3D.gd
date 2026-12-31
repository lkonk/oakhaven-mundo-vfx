class_name HurtBox3D
extends Area3D
## Onde um corpo pode ser ferido. É só a forma: quem decide o que acontece é o `dono`.
## Não vigia nada (monitoring desligado), por isso custa quase zero mesmo com muitos inimigos.

signal atingida(por: HitBox3D)

## Camadas de física próprias: não se misturam com o chão nem com os corpos.
const DO_HEROI := 1 << 8
const DO_INIMIGO := 1 << 9

@export_flags_3d_physics var camada := DO_INIMIGO
var dono: Node3D
var _cilindro := CylinderShape3D.new()


func _init() -> void:
	monitoring = false
	collision_mask = 0


func _ready() -> void:
	if dono == null:
		dono = get_parent() as Node3D
	collision_layer = camada
	if find_children("*", "CollisionShape3D", false).is_empty():
		var s := CollisionShape3D.new()
		s.shape = _cilindro
		add_child(s)


## O tamanho do corpo. Chamar uma vez, ao vestir a figura.
func mede(raio: float, altura: float) -> void:
	_cilindro.radius = raio
	_cilindro.height = altura
	position.y = altura * 0.5


## Desligada (morto, recolhido, a sair do chão) nenhuma HitBox a encontra.
func liga(sim: bool) -> void:
	collision_layer = camada if sim else 0
