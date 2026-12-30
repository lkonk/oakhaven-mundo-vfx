class_name EfeitosCalcada
extends EfeitosJogo
## Acrescenta aos efeitos do teste os que são só deste jogo.


func prepara() -> void:
	super()
	_faz("lua", 2, func() -> Node3D:
		var c := VfxForja.peca(self, VfxForja.crescente(1.0, 0.36, 4.6), VfxForja.energia(Color(0.05, 0.1, 0.25), Color(0.45, 0.62, 1.0), Color(0.95, 0.98, 1.0), {"corre": Vector2(0.4, 1.6), "escala": Vector2(3.0, 1.0), "forca": 0.9}))
		c.visible = false
		return c)
	_faz("cinza", 3, func() -> Node3D: return VfxForja.faiscas(self, 44, 1.1, Color(1.0, 0.45, 0.12), Vector2(4, 11), {"raio": 0.5, "espalha": 75.0, "gravidade": -9.0, "largo": 0.04, "longo": 0.3}))


## `em` é a matéria de quem levou: carne, metal ou alma (ou o nome antigo da espécie).
func golpe(onde: Vector3, dir: Vector3, em: String) -> void:
	super(onde, dir, {"alma": "espectro", "metal": "cavaleiro"}.get(em, em))


func fagulhas(onde: Vector3) -> void:
	_solta("cinza", onde + Vector3(0, 0.2, 0))
	_solta("pedra", onde)


func meia_lua(onde: Vector3, giro: float, raio: float, cor: Color) -> void:
	var c: MeshInstance3D = _tira("lua")
	c.global_position = onde
	c.rotation = Vector3(0.10, giro + 2.0, 0)
	c.scale = Vector3(raio, 1.0, raio)
	c.visible = true
	var m: ShaderMaterial = c.material_override
	m.set_shader_parameter("cor_meio", cor)
	var t := create_tween().set_parallel()
	t.tween_property(c, "rotation:y", giro - 1.4, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_method(func(k: float) -> void: m.set_shader_parameter("corte", k), 0.08, 1.0, 0.34).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(func() -> void: c.visible = false)
