extends SceneTree
## Tira o retrato das quatro árvores para os cartões de longe. Precisa de placa gráfica (ou xvfb + lavapipe):
##   godot --path . -s ferramentas/retrato_arvores.gd -- PASTA    e depois    python3 ferramentas/retrato_arvores.py PASTA
## Recorte a direito, sem luz: o relevo da copa é o material de longe que o faz.

const CRU := "shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D folhas : source_color, repeat_disable, filter_linear_mipmap;
void fragment() {
	vec4 t = texture(folhas, UV);
	float casca = step(0.744, UV.x) * step(0.666, UV.y);
	ALPHA = max(t.a, casca);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALBEDO = t.rgb * mix(0.22, 1.12, COLOR.g);
}"


func _initialize() -> void:
	_tira.call_deferred()


func _tira() -> void:
	var pasta := OS.get_cmdline_user_args()[0]
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = CRU
	m.set_shader_parameter("folhas", load("res://assets/texturas/folhas.webp"))
	for i in 4:
		var alto := FloraCalcada.ALTOS[i]
		var v := SubViewport.new()
		v.size = Vector2i(1024, 2048)
		v.transparent_bg = true
		v.own_world_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(v)
		var a := MeshInstance3D.new()
		a.mesh = FloraCalcada.da("arvore%d" % i)
		a.material_override = m
		v.add_child(a)
		var c := Camera3D.new()
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		c.size = alto
		c.position = Vector3(0, alto * 0.5, 40)
		c.far = 90.0
		v.add_child(c)
		c.current = true
		for k in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png("%s/arvore%d.png" % [pasta, i])
		var d := a.mesh.surface_get_arrays(0)
		print("arvore%d  %d triângulos, caixa %s" % [i, (d[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, a.mesh.get_aabb().size.snapped(Vector3.ONE * 0.1)])
		v.queue_free()
	quit()
