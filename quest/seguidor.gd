class_name SeguidorCalcada
extends Node3D
## Quem anda atrás do herói ou à frente dele numa história: gente, um carro ou uma luz.

const FEITIO := {"velho": "anciao", "mae": "taberneira", "mae2": "moca", "menino": "moca", "tome": "guarda", "leonor": "moca", "lia": "moca", "lopa": "moca"}
const TAMANHO := {"menino": 0.66, "tome": 0.80, "lia": 0.68}

var jogo: JogoCalcada
var quem := ""
var figura: Figura
var alma := false
var _v := 0.0
var _roda := 0.0
var _y := 0.0


func prepara(j: JogoCalcada, q: String, onde: Vector3, fantasma := false) -> void:
	jogo = j
	quem = q
	alma = fantasma
	global_position = onde
	if q == "luz":
		VfxForja.faiscas(self, 26, 1.0, Color(1.0, 0.85, 0.5), Vector2(0.2, 0.9), {"raio": 0.12, "espalha": 180.0, "gravidade": 0.5, "explosao": 0.0, "sempre": true, "largo": 0.05, "longo": 0.1})
		VfxForja.luz(self, Color(1.0, 0.78, 0.4), 9.0, 1.4)
		return
	if q == "carro":
		var m := MeshInstance3D.new()
		m.mesh = PecasCalcada.da("carroca")
		m.rotation.y = PI * 0.5
		add_child(m)
		return
	figura = Figura.new()
	figura.quem = FEITIO.get(q, "moca")
	add_child(figura)
	figura.scale *= float(TAMANHO.get(q, 1.0))
	figura.pes.chao = jogo.mundo.altura
	ManchaContacto.junta(figura, 0.34)
	if alma:
		figura.tinge(Color(0.45, 0.80, 1.0, 0.65))


## Anda para `alvo` até ficar a `para` metros. Devolve se já lá está.
func vai(delta: float, alvo: Vector3, v: float, para := 0.3) -> bool:
	var d := (alvo - global_position) * Vector3(1, 0, 1)
	var chegou := d.length() <= para
	_v = lerpf(_v, 0.0 if chegou else v, 1.0 - exp(-6.0 * delta))
	if d.length() > 0.05 and not chegou:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-7.0 * delta))
	if _v > 0.02:
		global_position += d.normalized() * minf(_v * delta, d.length())
	var h := jogo.mundo.altura(global_position.x, global_position.z) + (1.5 if quem == "luz" else 0.0)
	global_position.y = lerpf(global_position.y, h, 1.0 - exp(-12.0 * delta))
	_anima(delta)
	return chegou


func _anima(delta: float) -> void:
	if figura == null:
		return
	_y += delta
	var longe := global_position.distance_to(jogo.heroi.global_position)
	if longe > 60.0 or longe > 24.0 and _y < 0.05:
		return
	figura.pes.active = longe < 16.0
	figura.anda(_v / figura.scale.x)
	figura.anima(_y)
	_y = 0.0
