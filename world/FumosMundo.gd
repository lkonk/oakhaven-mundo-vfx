class_name FumosMundo
extends MultiMeshInstance3D
## O fumo das fogueiras e dos marcos, que se vê de longe e diz onde descansar. Uma só chamada de desenho para todos.

func ergue(fogos: Array[FogoCalcada], mat: ShaderMaterial) -> void:
	name = "Fumos"
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = _coluna()
	m.instance_count = fogos.size()
	multimesh = m
	for i in fogos.size():
		m.set_instance_transform(i, Transform3D(Basis.IDENTITY, fogos[i].global_position))
		_marca(fogos[i].aceso, i)
		fogos[i].mudou.connect(_marca.bind(i))
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(8000, 700, 8000)) # quem mostra ou esconde é o shader


func _marca(aceso: bool, i: int) -> void:
	multimesh.set_instance_custom_data(i, Color(1.0 if aceso else 0.0, fmod(i * 0.618, 1.0), 0, 0))


## Uma tira de 1 x 1 em oito lanços, para o vento a dobrar.
static func _coluna() -> ArrayMesh:
	var f := SurfaceTool.new()
	f.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		for x: float in [0.0, 1.0]:
			f.set_uv(Vector2(x, 1.0 - i / 8.0))
			f.add_vertex(Vector3(x - 0.5, i / 8.0, 0))
	for i in 8:
		for k: int in [0, 1, 2, 2, 1, 3]:
			f.add_index(i * 2 + k)
	return f.commit()
