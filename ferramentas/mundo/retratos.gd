extends SceneTree
## retratos.gd: fotografa cada árvore de frente, sem luz, para os cartões de longe.
## Uso (com janela): godot -s ferramentas/web/retratos.gd   -> assets/pintura/retratos.png (5 x 4 quadros)

const L := 256

func _init() -> void:
	_vai.call_deferred()


func _vai() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(L * 2, L * 2)
	v.transparent_bg = true
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.far = 200.0
	v.add_child(c)
	var m := ShaderMaterial.new()
	var s := Shader.new()
	s.code = (load("res://shaders/folha_aventura.gdshader") as Shader).code.replace("\"aventura.gdshaderinc\"", "\"res://shaders/aventura.gdshaderinc\"")
	s.code = s.code.replace("render_mode cull_disabled;", "render_mode cull_disabled, unshaded;").replace("if (some < ruido || entra < 1.0 - ruido) discard;", "").replace("if (perto < 3.2 && ruido > smoothstep(1.2, 3.2, perto)) discard;", "")
	# luz do alto já pintada: o cimo claro, o pé escuro
	s.code = s.code.replace("	ROUGHNESS = 1.0;", "	ALBEDO *= mix(0.62, 1.12, smoothstep(-0.5, 0.9, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y)) * mix(0.7, 1.0, smoothstep(0.0, 0.5, folha));\n	ROUGHNESS = 1.0;")
	m.shader = s
	m.set_shader_parameter("folhas", load("res://assets/pintura/folhas.png"))
	m.set_shader_parameter("grao", load("res://assets/pintura/grao.png"))
	m.set_shader_parameter("vento", Vector4(1, 0, 0, 0))
	m.set_shader_parameter("ate", 9999.0)
	var n := MeshInstance3D.new()
	n.material_override = m
	v.add_child(n)
	var atlas := Image.create(L * 5, L * 4, false, Image.FORMAT_RGBA8)
	for i in FloraMundo.ARVORES.size():
		var malha: Mesh = load("res://world/flora/%s_p.res" % FloraMundo.ARVORES[i])
		n.mesh = malha
		var a := malha.get_aabb()
		var t := maxf(a.end.y, maxf(a.size.x, a.size.z)) * 1.06
		c.size = t
		c.position = Vector3(0, t * 0.47, 60)
		for q in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(L, L, Image.INTERPOLATE_LANCZOS)
		im.fix_alpha_edges()
		atlas.blit_rect(im, Rect2i(0, 0, L, L), Vector2i((i % 5) * L, (i / 5) * L))
	atlas.fix_alpha_edges()
	atlas.save_png("res://assets/pintura/retratos.png")
	quit()
