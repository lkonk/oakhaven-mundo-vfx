class_name VfxRevoadaDeCorvos
extends VfxPoder
## Um bando de sombra levanta-se à volta do herói, corre em torrente e roda sobre o alvo.

@export var cor := Color(0.42, 0.30, 0.75)
@export var corvos := 72

const PARTE := 0.75
const CHEGA := 1.35
const SOBE := 3.5
var _bando: MultiMeshInstance3D
var _sorte: Array[Vector4] = []
var _antes := PackedVector3Array()
var _penas: GPUParticles3D
var _sai: GPUParticles3D
var _golpes: GPUParticles3D
var _bruma: GPUParticles3D
var _sombra: MeshInstance3D
var _garras: Array[MeshInstance3D] = []
var _luz: OmniLight3D


func _monta() -> void:
	_bando = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _corvo()
	mm.instance_count = corvos
	_bando.multimesh = mm
	_bando.material_override = VfxForja.mat("vfx_corvo", {"fio": cor})
	_bando.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bando.custom_aabb = AABB(Vector3(-22, -3, -22), Vector3(44, 24, 44))
	add_child(_bando)
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	for i in corvos:
		_sorte.append(Vector4(rng.randf(), rng.randf(), rng.randf(), rng.randf_range(0.75, 1.3)))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf() ** 2.0, 0))
	_antes.resize(corvos)
	_sombra = VfxForja.peca(self, null, VfxForja.mat("vfx_marca", {"cor": Color(0.05, 0.04, 0.09)}))
	_penas = VfxForja.particulas(self, _pena(), 46, 3.0, {"raio": raio * 0.6, "espalha": 90.0, "gravidade": -1.1, "trava": 0.9, "vel": Vector2(1, 4), "explosao": 0.25})
	(_penas.process_material as ParticleProcessMaterial).angle_max = 360.0
	(_penas.process_material as ParticleProcessMaterial).angular_velocity_max = 160.0
	_penas.position.y = 2.2
	_sai = VfxForja.fumo(self, 16, 1.6, Color(0.05, 0.04, 0.075), Vector2(1.0, 2.2), {"raio": 0.9, "vel": Vector2(0.8, 2.6), "gravidade": 1.0, "trava": 1.4, "espalha": 80.0, "densidade": 0.75})
	_bruma = VfxForja.fumo(self, 24, 2.6, Color(0.055, 0.045, 0.085), Vector2(2.0, 3.8), {"raio": raio * 0.8, "vel": Vector2(0.4, 1.8), "gravidade": 0.5, "orbita": 3.0, "espalha": 80.0, "explosao": 0.2, "densidade": 0.6})
	_golpes = VfxForja.faiscas(self, 90, 0.5, cor, Vector2(3, 8), {"raio": raio * 0.5, "espalha": 90.0, "gravidade": -4.0, "explosao": 0.0, "sempre": true})
	_golpes.position.y = 1.2
	for i in 4:
		var g := VfxForja.peca(self, VfxForja.crescente(1.7 + 0.3 * i, 0.5, 2.0), VfxForja.energia(cor * 0.35, cor, Color(0.9, 0.86, 1.0), {"escala": Vector2(1.2, 0.4), "corre": Vector2(1.4, 0.1), "ponta_mole": 0.95, "base_dura": 0.02, "afina_x": true, "corte": 0.1, "revela_em_x": true, "forca": 0.8}))
		_garras.append(g)
	_luz = VfxForja.luz(self, cor, raio * 3.2, 2.0)


## Silhueta: corpo, cauda e duas asas recortadas. Frente em -Z.
func _corvo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, ea: float, eb: float, ec: float) -> void:
		for q: Array in [[a, ea], [b, eb], [c, ec]]:
			st.set_uv(Vector2(0, q[1]))
			st.add_vertex(q[0])
	tri.call(Vector3(0, 0, -0.30), Vector3(0.055, 0.02, -0.12), Vector3(-0.055, 0.02, -0.12), 0.3, 0.0, 0.0)
	tri.call(Vector3(0.055, 0.02, -0.12), Vector3(0.0, 0.0, 0.18), Vector3(-0.055, 0.02, -0.12), 0.0, 0.0, 0.0)
	tri.call(Vector3(0, 0, 0.10), Vector3(0.085, 0, 0.34), Vector3(-0.085, 0, 0.34), 0.0, 1.0, 1.0)
	for s: float in [-1.0, 1.0]:
		var o := Vector3(s * 0.03, 0.01, -0.10)
		var r := Vector3(s * 0.03, 0.01, 0.10)
		var c := Vector3(s * 0.26, 0.0, -0.17)
		tri.call(o, c, r, 0.0, 0.4, 0.0)
		var antes := c
		for k in 4: # penas da ponta
			var a := lerpf(-0.15, 0.95, k / 3.0)
			var p := c + Vector3(s * cos(a) * 0.34, 0, sin(a) * 0.34) * (1.0 - 0.13 * k)
			var b := c.lerp(r, 0.12 + 0.22 * k)
			tri.call(c.lerp(r, 0.2 * k), p, b, 0.0, 1.0, 0.3)
			var meio := c.lerp(p, 0.62) # a mão da asa fecha entre as penas
			if k > 0:
				tri.call(c, antes, meio, 0.0, 0.5, 0.5)
			antes = meio
		tri.call(c, antes, r, 0.0, 0.5, 0.0)
	st.generate_normals()
	return st.commit()


func _pena() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.24)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.02, 0.018, 0.03)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	return q


func _comeca() -> void:
	_sombra.mesh = VfxForja.disco(raio * 1.1, chao, alvo, 0.05)
	_sai.position = origem - alvo
	_sai.restart()
	for i in corvos:
		_antes[i] = _lugar(i, 0.0)
	_golpes.emitting = false


func _lugar(i: int, q: float) -> Vector3:
	var s := _sorte[i]
	var o := origem - alvo
	var a := s.x * TAU + q * (4.0 + 2.0 * s.y)
	# 1: sobe em espiral à volta do herói
	var p1 := o + Vector3(cos(a) * (0.9 + 1.7 * s.z), 0.2 + q * (2.2 + 1.6 * s.y), sin(a) * (0.9 + 1.7 * s.z))
	# 3: roda sobre o alvo, em funil
	var h := 0.4 + 3.4 * s.y
	var w := -a * 1.35
	var r := (0.6 + raio * 0.75 * (0.35 + 0.65 * s.y)) * (0.75 + 0.35 * sin(q * 3.0 + s.z * 9.0))
	var p3 := Vector3(cos(w) * r, h + 0.5 * sin(q * 5.0 + s.x * 20.0), sin(w) * r)
	# 2: torrente
	var k := smoothstep(0.0, 1.0, clampf((q - PARTE - s.z * 0.35) / (CHEGA - PARTE), 0.0, 1.0))
	var p := p1.lerp(p3, k) + Vector3(0, 1.4 * sin(k * PI), 0) + Vector3(sin(s.x * 40.0), 0, cos(s.x * 40.0)) * sin(k * PI) * 1.1
	# 4: abre-se e foge para o céu
	var f := maxf(q - SOBE - s.x * 0.35, 0.0)
	return p + Vector3(cos(w) * f * 6.0, f * f * 5.5 + f * 2.0, sin(w) * f * 6.0)


func _quadro(_d: float) -> void:
	var mm := _bando.multimesh
	for i in corvos:
		var p := _lugar(i, t)
		var v := p - _antes[i]
		_antes[i] = p
		if v.length() < 0.002:
			v = Vector3.FORWARD * 0.01
		var tam := lerpf(0.55, 1.0, suave(PARTE, CHEGA)) * _sorte[i].w * suave(_sorte[i].z * 0.3, _sorte[i].z * 0.3 + 0.25) * (1.0 - suave(duracao - 0.7, duracao))
		var frente := v.normalized()
		var lado := frente.cross(Vector3.UP).normalized() if absf(frente.y) < 0.98 else Vector3.RIGHT
		var b := Basis(lado, lado.cross(frente), -frente) * Basis(Vector3.FORWARD, 0.5)
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * maxf(tam, 0.001)), p))
	var ha := suave(CHEGA, CHEGA + 0.3) * (1.0 - suave(SOBE, SOBE + 0.5))
	_sombra.visible = ha > 0.0
	(_sombra.material_override as ShaderMaterial).set_shader_parameter("quanto", ha * 0.9)
	_golpes.emitting = ha > 0.5
	for i in 4:
		var q := CHEGA + 0.25 + i * 0.5
		var k := entre(q, q + 0.34)
		var g := _garras[i]
		g.visible = k > 0.0 and k < 1.0
		g.position = Vector3(0, 1.0 + 0.25 * (i % 2), 0)
		g.basis = Basis(Vector3.UP, i * 2.1 - k * 1.6) * Basis(Vector3.FORWARD, [0.6, -0.7, 0.3, -0.35][i])
		(g.material_override as ShaderMaterial).set_shader_parameter("revela", minf(k * 2.0, 1.0))
		(g.material_override as ShaderMaterial).set_shader_parameter("corte", lerpf(0.05, 0.95, k * k))
	for i in 9:
		if uma_vez(i, CHEGA + 0.15 + i * 0.24):
			impacto.emit(alvo, raio)
			abalo.emit(0.14)
	if uma_vez("bruma", CHEGA):
		_bruma.restart()
		_penas.restart()
		abalo.emit(0.4)
	_luz.light_energy = 1.3 * ha
