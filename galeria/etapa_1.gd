extends Node3D
## Mostra da Etapa 1: os quatro shaders e o WorldEnvironment, de perto e sem o resto do jogo.
## No Xogot: abrir res://galeria/etapa_1.tscn e correr esta cena. Arrastar roda; os botões mudam a hora, o contorno e a hachura.

const NOMES: Array[String] = ["Dia", "Tarde", "Noite", "Lua"]
const PONTOS: Array[Array] = [
	[Vector3(-6.0, 1.3, 0.0), 3.4, "toon_dark_fantasy + outline"],
	[Vector3(-2.2, 1.2, 0.0), 3.4, "dissolve no inimigo"],
	[Vector3(2.0, 1.4, 0.0), 4.6, "wind_sway nas crinas e no rabo"],
	[Vector3(6.2, 2.9, 0.0), 4.6, "wind_sway no estandarte"],
	[Vector3(0.6, 1.7, 0.0), 10.5, "tudo junto"],
]

var _ar: BiomeAtmosphere
var _figuras: Array[Figura] = []
var _morto: Figura
var _cavalo: BichoVivo
var _olho: Camera3D
var _letra: Label
var _t := 0.0
var _onde := 4
var _giro := 0.35
var _sobe := 0.16
var _meio := Vector3(0.6, 1.7, 0.0)
var _longe := 10.5
var _hora := 1
var _traco := true
var _riscos := true
## Se for 0 ou mais, prende a dissolução neste ponto (para fotografias).
var parado_em := -1.0


func _ready() -> void:
	_ar = BiomeAtmosphere.new()
	add_child(_ar)
	_chao()
	_figuras.append(_gente("brites", Vector3(-6.6, 0, 0.1), 0.5))
	_figuras.append(_gente("cavaleiro_negro", Vector3(-5.2, 0, -0.4), -0.2))
	_morto = _gente("afogado", Vector3(-2.2, 0, 0), 0.25)
	_cavalo = BichoVivo.new()
	add_child(_cavalo)
	_cavalo.prepara("cavalo", 1)
	_cavalo.position = Vector3(2.0, 0, 0)
	_cavalo.rotation.y += PI * 0.5
	for x: float in [5.4, 7.2]:
		var e := MeshInstance3D.new()
		e.mesh = PecasCalcada.da("estandarte")
		e.set_surface_override_material(e.mesh.get_surface_count() - 1, EstandartesMundo.pano(EstandartesMundo.PADRAO if x < 6.0 else EstandartesMundo.CORES.m_azul))
		e.position = Vector3(x, 0, -0.6)
		add_child(e)
	_lume(Vector3(-3.8, 0, -1.5))
	_lume(Vector3(4.3, 0, -1.3))
	_olho = Camera3D.new()
	_olho.fov = 48.0
	add_child(_olho)
	_botoes()
	_hora_vai(_hora)
	_acerta()


func _gente(quem: String, onde: Vector3, olha: float) -> Figura:
	var f := Figura.new()
	f.quem = quem
	add_child(f)
	f.position = onde
	f.rotation.y = PI + olha
	return f


func _chao() -> void:
	var c := MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.top_radius = 40.0
	d.bottom_radius = 40.0
	d.height = 0.5
	c.mesh = d
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/dissolve.gdshader") # sem se desfazer, é o toon mais simples
	m.set_shader_parameter("albedo_color", Color(0.36, 0.38, 0.40))
	m.set_shader_parameter("rim_strength", 0.0)
	c.material_override = m
	c.position.y = -0.25
	add_child(c)


## Um fogo do jogo: a chama passa de 1,05 e apanha o brilho; o resto da cena não.
func _lume(p: Vector3) -> void:
	var f := FogoCalcada.cria(self, FogoCalcada.Tipo.FOGUEIRA, p, true)
	f.rotation.y = 0.6


func _botoes() -> void:
	var c := CanvasLayer.new()
	add_child(c)
	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l: String in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + l, 44)
	c.add_child(margem)
	var linha := VBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_END
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_child(linha)
	_letra = Label.new()
	_letra.add_theme_font_size_override("font_size", 24)
	_letra.add_theme_constant_override("outline_size", 8)
	_letra.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.10))
	linha.add_child(_letra)
	var fila := HFlowContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(fila)
	for q: Array in [["Ver outro", func() -> void: vai((_onde + 1) % PONTOS.size())], ["Hora", func() -> void: _hora_vai((_hora + 1) % 4)], ["Contorno", _troca_traco], ["Hachura", _troca_riscos]]:
		var b := Button.new()
		b.text = q[0]
		b.custom_minimum_size = Vector2(120, 52)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(q[1])
		fila.add_child(b)


func vai(onde: int) -> void:
	_onde = onde
	_escreve()


func _hora_vai(h: int) -> void:
	_hora = h
	_ar.muda(h, 0.0 if _t < 0.1 else 1.5)
	_escreve()


func _troca_traco() -> void:
	_traco = not _traco
	_acerta()


func _troca_riscos() -> void:
	_riscos = not _riscos
	_acerta()


func _acerta() -> void:
	TracoFigura.ajusta(2.6 if _traco else 0.0, 0.7 if _riscos else 0.0)


func _escreve() -> void:
	_letra.text = "%s · %s" % [PONTOS[_onde][2], NOMES[_hora]]


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenDrag or (e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask):
		_giro -= e.relative.x * 0.006
		_sobe = clampf(_sobe + e.relative.y * 0.004, -0.05, 0.9)


func _process(delta: float) -> void:
	_t += delta
	for f in _figuras + [_morto]:
		f.anima(delta)
	_cavalo.anima(delta)
	var c := fmod(_t, 6.0)
	_morto.desfaz(parado_em if parado_em >= 0.0 else clampf((c - 1.6) / 2.6, 0.0, 1.0))
	var k := 1.0 - exp(-delta * 4.0)
	_meio = _meio.lerp(PONTOS[_onde][0], k)
	_longe = lerpf(_longe, PONTOS[_onde][1], k)
	_olho.position = _meio + Vector3(sin(_giro) * cos(_sobe), sin(_sobe), cos(_giro) * cos(_sobe)) * _longe
	_olho.look_at(_meio)
