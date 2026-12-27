class_name EfeitosJogo
extends Node3D
## Efeitos curtos do combate e dos passos, sempre reaproveitados.

var _fila := {}
var _vez := {}


func prepara() -> void:
	_faz("aco", 5, func() -> Node3D: return VfxForja.faiscas(self, 26, 0.45, Color(1.0, 0.62, 0.28), Vector2(3, 9), {"raio": 0.08, "espalha": 55.0, "gravidade": -14.0, "largo": 0.02, "longo": 0.28}))
	_faz("sangue", 5, func() -> Node3D: return VfxForja.fumo(self, 9, 0.55, Color(0.17, 0.015, 0.02), Vector2(0.25, 0.7), {"raio": 0.08, "vel": Vector2(1.5, 4.0), "gravidade": -3.0, "trava": 3.0, "espalha": 40.0, "densidade": 1.0}))
	_faz("alma", 4, func() -> Node3D: return VfxForja.faiscas(self, 30, 0.7, Color(0.25, 0.95, 0.8), Vector2(2, 6), {"raio": 0.15, "espalha": 80.0, "gravidade": 1.0, "trava": 4.0, "largo": 0.04, "longo": 0.22}))
	_faz("po", 10, func() -> Node3D: return VfxForja.fumo(self, 7, 0.9, Color(0.30, 0.26, 0.21), Vector2(0.4, 0.9), {"raio": 0.12, "vel": Vector2(0.4, 1.2), "gravidade": 0.25, "trava": 2.0, "espalha": 80.0, "densidade": 0.35}))
	_faz("pedra", 3, func() -> Node3D: return VfxForja.destrocos(self, 16, 1.1, {"raio": 0.4, "espalha": 55.0, "gravidade": -16.0}))
	_faz("gota", 5, func() -> Node3D: return VfxForja.faiscas(self, 16, 0.5, Color(0.35, 0.48, 0.55), Vector2(1.5, 3.5), {"raio": 0.12, "espalha": 40.0, "gravidade": -12.0, "largo": 0.025, "longo": 0.1}))
	_faz("clarao", 5, func() -> Node3D:
		var c := VfxForja.peca(self, QuadMesh.new(), VfxForja.mat("clarao", {"cor": Color(1.0, 0.7, 0.45)}))
		c.visible = false
		return c)
	_faz("onda", 4, func() -> Node3D:
		var q := PlaneMesh.new()
		q.size = Vector2.ONE * 2.0
		var c := VfxForja.peca(self, q, VfxForja.mat("vfx_onda", {"cor": Color(1, 0.6, 0.3)}))
		c.visible = false
		return c)


func _faz(nome: String, n: int, f: Callable) -> void:
	var l := []
	for i in n:
		l.append(f.call())
	_fila[nome] = l
	_vez[nome] = 0


func _tira(nome: String) -> Node3D:
	var l: Array = _fila[nome]
	_vez[nome] = (int(_vez[nome]) + 1) % l.size()
	return l[_vez[nome]]


func _solta(nome: String, onde: Vector3, dir := Vector3.UP) -> void:
	var p: GPUParticles3D = _tira(nome)
	p.global_position = onde
	(p.process_material as ParticleProcessMaterial).direction = dir
	p.restart()


func golpe(onde: Vector3, dir: Vector3, em: String) -> void:
	match em:
		"espectro":
			_solta("alma", onde, -dir + Vector3.UP * 0.5)
		"cavaleiro":
			_solta("aco", onde, -dir + Vector3.UP * 0.6)
		_:
			_solta("sangue", onde, -dir + Vector3.UP * 0.4)
			_solta("aco", onde, -dir + Vector3.UP * 0.3)
	brilho(onde, 0.9, Color(1.0, 0.7, 0.45))


func brilho(onde: Vector3, tamanho: float, cor: Color) -> void:
	var c: MeshInstance3D = _tira("clarao")
	c.global_position = onde
	c.visible = true
	(c.material_override as ShaderMaterial).set_shader_parameter("cor", cor)
	c.scale = Vector3.ONE * tamanho
	var t := create_tween()
	t.tween_property(c, "scale", Vector3.ONE * tamanho * 0.15, 0.13).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: c.visible = false)


func aparo(onde: Vector3) -> void:
	_solta("aco", onde)
	_solta("aco", onde, Vector3(0, 0.3, 1))
	brilho(onde, 1.9, Color(1.0, 0.85, 0.6))


func poeira(onde: Vector3, q: float) -> void:
	var p: GPUParticles3D = _tira("po")
	p.global_position = onde + Vector3(0, 0.05, 0)
	p.scale = Vector3.ONE * q
	p.restart()


func agua(onde: Vector3) -> void:
	_solta("gota", Vector3(onde.x, maxf(onde.y, MapaRelevo.NIVEL_AGUA), onde.z))


func pancada(onde: Vector3, q: float) -> void:
	_solta("pedra", onde)
	poeira(onde, q * 1.6)
	poeira(onde + Vector3(0.6, 0, 0.3), q * 1.3)
	anel(onde, Color(0.75, 0.6, 0.45), 3.0 * q)


func anel(onde: Vector3, cor: Color, raio: float) -> void:
	var c: MeshInstance3D = _tira("onda")
	var m: ShaderMaterial = c.material_override
	c.global_position = onde + Vector3(0, 0.25, 0)
	c.scale = Vector3(raio, 1, raio)
	c.visible = true
	m.set_shader_parameter("cor", cor)
	var t := create_tween()
	t.tween_method(func(k: float) -> void: m.set_shader_parameter("k", k), 0.0, 1.0, 0.5)
	t.tween_callback(func() -> void: c.visible = false)
