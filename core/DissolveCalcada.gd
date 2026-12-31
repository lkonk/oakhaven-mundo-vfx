class_name DissolveCalcada
extends RefCounted
## Desfaz em brasa qualquer objeto (relíquias apanhadas, armas largadas, escudos mágicos) e depois apaga-o.
##     DissolveCalcada.desfaz(no, 0.9, Color(0.4, 0.8, 1.0))
## As figuras não passam por aqui: já trazem a dissolução no seu shader (figura.desfaz).

const TINTA := preload("res://shaders/dissolve.gdshader")


static func desfaz(no: Node3D, segundos := 0.9, borda := Color(1.0, 0.36, 0.07)) -> void:
	if no == null or not no.is_inside_tree():
		if no:
			no.queue_free()
		return
	var feitas: Array[ShaderMaterial] = []
	var pecas := no.find_children("*", "MeshInstance3D", true, false)
	if no is MeshInstance3D:
		pecas.append(no)
	for mi: MeshInstance3D in pecas:
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := _veste(mi.get_active_material(s), mi.mesh, s, borda)
			mi.set_surface_override_material(s, m)
			feitas.append(m)
		mi.material_override = null
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var poe := func(k: float) -> void:
		for m in feitas:
			m.set_shader_parameter("dissolve_amount", k)
	var t := no.create_tween()
	t.tween_method(poe, 0.0, 1.0, segundos).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(no.queue_free)


static func _veste(de: Material, malha: Mesh, s: int, borda: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TINTA
	m.set_shader_parameter("noise_texture", TracoFigura.RUIDO)
	m.set_shader_parameter("edge_color", borda)
	m.set_shader_parameter("altura", maxf(malha.get_aabb().size.y, 0.05))
	m.set_shader_parameter("noise_scale", 2.6)
	var tem_cor := malha is ArrayMesh and (malha as ArrayMesh).surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR != 0
	if de is BaseMaterial3D:
		var b := de as BaseMaterial3D
		m.set_shader_parameter("albedo_color", b.albedo_color)
		if b.albedo_texture:
			m.set_shader_parameter("albedo_texture", b.albedo_texture)
		m.set_shader_parameter("use_vertex_color", tem_cor and b.vertex_color_use_as_albedo)
	else:
		m.set_shader_parameter("use_vertex_color", tem_cor)
		if not tem_cor:
			m.set_shader_parameter("albedo_color", Color(0.32, 0.25, 0.18))
	return m
