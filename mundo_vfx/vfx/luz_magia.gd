class_name LuzMagia
extends OmniLight3D
## Luz de um efeito com o seu clarão: o halo segue a força da luz, por isso acende, treme e apaga com ela.

const FEITIO := preload("res://shaders/poder_halo.gdshader")

## Tamanho do halo em relação ao alcance da luz.
@export var halo := 0.34
@export var raios := 0.0

var _no: MeshInstance3D
var _mat: ShaderMaterial
var _t := 0.0


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = FEITIO
	_no = MeshInstance3D.new()
	_no.mesh = QuadMesh.new()
	_no.material_override = _mat
	_no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_no.extra_cull_margin = 8.0
	_no.sorting_offset = 2.0
	add_child(_no)


func _process(delta: float) -> void:
	_t += delta
	_no.visible = light_energy > 0.03
	if not _no.visible:
		return
	_no.scale = Vector3.ONE * minf(omni_range * halo, 5.0) * 2.0
	_mat.set_shader_parameter("cor_meia", light_color)
	_mat.set_shader_parameter("cor_clara", light_color.lerp(Color.WHITE, 0.55))
	_mat.set_shader_parameter("raios", raios)
	_mat.set_shader_parameter("t", _t)
	_mat.set_shader_parameter("forca", 0.62 * (1.0 - exp(-light_energy * 0.45)))
