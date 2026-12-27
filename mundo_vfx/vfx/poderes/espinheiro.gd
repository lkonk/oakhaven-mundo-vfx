class_name VfxEspinheiro
extends VfxPoder
## Silvas grossas rebentam do chão, enrolam-se umas nas outras e fecham uma gaiola de espinhos.

@export var seiva := Color(1.0, 0.12, 0.05)
@export var ramos := 9

const NASCE := 0.55
const FECHA := 1.5
var _silvas: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _racha: MeshInstance3D
var _marca: MeshInstance3D
var _terra: GPUParticles3D
var _po: GPUParticles3D
var _folhas: GPUParticles3D
var _sangue: GPUParticles3D
var _luz: OmniLight3D


func _monta() -> void:
	_marca = VfxForja.peca(self, null, VfxForja.mat("vfx_marca", {"cor": Color(0.09, 0.05, 0.04)}))
	_racha = VfxForja.peca(self, null, VfxForja.mat("vfx_selo", {"cor": seiva * 0.8, "cor_quente": Color(1.0, 0.5, 0.3), "pontas": 3, "runas": 9, "gira": 0.0, "brasa": 1.0}))
	for i in ramos:
		var m := VfxForja.mat("vfx_espinho", {"seiva": seiva})
		_mats.append(m)
		var s := VfxForja.peca(self, _silva(i), m)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_silvas.append(s)
	_terra = VfxForja.destrocos(self, 40, 1.5, {"raio": raio * 0.7, "anel": true, "espalha": 28.0, "gravidade": -15.0})
	_po = VfxForja.fumo(self, 24, 2.6, Color(0.12, 0.095, 0.075), Vector2(1.6, 3.4), {"raio": raio * 0.75, "vel": Vector2(0.6, 2.4), "gravidade": 0.3, "trava": 1.0, "espalha": 85.0})
	_folhas = VfxForja.faiscas(self, 60, 2.8, Color(0.75, 0.10, 0.05), Vector2(1, 4), {"raio": raio * 0.6, "espalha": 80.0, "gravidade": -1.2, "trava": 1.4, "largo": 0.08, "longo": 0.12})
	_folhas.position.y = 2.4
	_sangue = VfxForja.faiscas(self, 90, 0.8, seiva, Vector2(3, 9), {"raio": 0.6, "espalha": 90.0, "gravidade": -9.0})
	_sangue.position.y = 1.3
	_luz = VfxForja.luz(self, Color(1.0, 0.3, 0.15), raio * 3.5, 1.6)


## Tubo que sai do chão, sobe a rodar e fecha por cima do alvo.
func _silva(i: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 400 + i
	var a0 := TAU * i / ramos + rng.randf_range(-0.15, 0.15)
	var sentido := 1.0 if i % 2 else -1.0
	var volta := rng.randf_range(1.3, 2.3) * sentido
	var alto := rng.randf_range(3.0, 4.3)
	var grosso := rng.randf_range(0.17, 0.27)
	var linha := func(v: float) -> Vector3:
		var r := raio * (0.92 + 0.28 * sin(v * PI * 0.9)) * (1.0 - 0.93 * pow(v, 2.3))
		var a := a0 + volta * v
		var y := -0.6 + (alto + 0.6) * sin(minf(v * 1.18, 1.0) * PI * 0.5) - 1.5 * smoothstep(0.7, 1.0, v)
		return Vector3(cos(a) * r, y + 0.13 * sin(v * 19.0 + i), sin(a) * r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const L := 7
	const S := 40
	for j in S + 1:
		var v := float(j) / S
		var c: Vector3 = linha.call(v)
		var t := ((linha.call(minf(v + 0.01, 1.0)) as Vector3) - (linha.call(maxf(v - 0.01, 0.0)) as Vector3)).normalized()
		var x := t.cross(Vector3.UP).normalized()
		var y := x.cross(t)
		var g := grosso * (1.0 - 0.85 * v)
		for k in L + 1:
			var q := TAU * k / L
			var n := x * cos(q) + y * sin(q)
			st.set_normal(n)
			st.set_uv(Vector2(float(k) / L, v))
			st.set_color(Color(g, 0, 0))
			st.add_vertex(c + n * g)
	for j in S:
		for k in L:
			var b := j * (L + 1) + k
			for e: int in [b, b + 1, b + L + 1, b + 1, b + L + 2, b + L + 1]:
				st.add_index(e)
	var base := (S + 1) * (L + 1)
	for e in 34: # espinhos
		var v := 0.12 + 0.86 * e / 34.0
		var c: Vector3 = linha.call(v)
		var t := ((linha.call(v + 0.01) as Vector3) - c).normalized()
		var d := t.cross(Vector3.UP).normalized().rotated(t, rng.randf() * TAU)
		var g := grosso * (1.0 - 0.85 * v)
		var comp := rng.randf_range(0.2, 0.42) * (1.0 - 0.4 * v)
		var lado := t.cross(d) * comp * 0.17
		var ponta := c + d * (g + comp) + t * comp * 0.55
		var pes: Array[Vector3] = [c + d * g * 0.7 + t * comp * 0.2, c + d * g * 0.7 - t * comp * 0.12 + lado, c + d * g * 0.7 - t * comp * 0.12 - lado]
		for k in 3:
			var n := (pes[(k + 1) % 3] - pes[k]).cross(ponta - pes[k]).normalized()
			for z: Array in [[pes[k], 0.0], [ponta, 1.0], [pes[(k + 1) % 3], 0.0]]:
				st.set_normal(n)
				st.set_uv(Vector2(z[1], v))
				st.set_color(Color(0, 1, 0))
				st.add_vertex(z[0])
				st.add_index(base)
				base += 1
	return st.commit()


func _comeca() -> void:
	_marca.mesh = VfxForja.disco(raio * 1.4, chao, alvo, 0.04)
	_racha.mesh = VfxForja.disco(raio * 1.15, chao, alvo, 0.07)
	for i in ramos: # as raízes assentam na altura do chão de cada uma
		var a := TAU * i / ramos
		_silvas[i].position.y = clampf(float(chao.call(alvo.x + cos(a) * raio, alvo.z + sin(a) * raio)) - alvo.y, -1.0, 1.0) * 0.6


func _quadro(_d: float) -> void:
	var seca := suave(3.9, 5.0)
	var aperta := suave(FECHA + 0.35, FECHA + 0.5)
	var pulso := exp(-maxf(t - FECHA - 0.45, 0.0) * 2.5) * aperta
	for i in ramos:
		var q := NASCE + 0.035 * ((i * 4) % ramos)
		_mats[i].set_shader_parameter("cresce", 1.2 * (1.0 - pow(1.0 - entre(q, FECHA), 2.2)) if t > q else 0.0)
		_mats[i].set_shader_parameter("pulsa", pulso + 0.3)
		_mats[i].set_shader_parameter("seca", seca)
		_silvas[i].visible = t > q and seca < 1.0
		_silvas[i].scale = Vector3(1.0 - 0.24 * aperta, 1.0 - 0.07 * aperta, 1.0 - 0.24 * aperta)
		_silvas[i].rotation.y = 0.35 * aperta
	var s: ShaderMaterial = _racha.material_override
	s.set_shader_parameter("desenha", suave(0.0, NASCE))
	s.set_shader_parameter("apaga", suave(3.4, 4.8))
	s.set_shader_parameter("forca", 0.6 + pulso)
	_marca.visible = t > NASCE
	(_marca.material_override as ShaderMaterial).set_shader_parameter("quanto", 1.0 - suave(4.6, duracao))
	_luz.light_energy = 0.8 * suave(0.0, 0.6) * (1.0 - seca) + 4.5 * pulso
	if uma_vez("nasce", NASCE):
		_terra.restart()
		_po.restart()
		impacto.emit(alvo, raio)
		abalo.emit(0.55)
	if uma_vez("aperta", FECHA + 0.42):
		_sangue.restart()
		_folhas.restart()
		impacto.emit(alvo, raio)
		abalo.emit(0.8)
