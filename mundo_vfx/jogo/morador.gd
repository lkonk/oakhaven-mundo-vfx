class_name Morador
extends StaticBody3D
## Gente da vila: segue uma rotina, vira-se para quem chega e conversa, uma fala de cada vez.

## rotina: [x, z, clipe, segundos, olha (graus)]. Com vários pontos, anda de um para o outro.
const GENTE: Array[Dictionary] = [
	{"quem": "ferreiro", "nome": "Bento, o ferreiro", "rotina": [[11.6, 9.6, "lenha", 14.0, -95.0], [11.0, 6.5, "bracos_cruzados", 7.0, 60.0]],
		"falas": ["O aço aguenta uma noite. A muralha, talvez duas.", "Toque em Golpe três vezes seguidas: o terceiro parte ossos.", "Se o bruto levantar o martelo, role. Não tente aparar por orgulho."]},
	{"quem": "anciao", "nome": "Anselmo", "rotina": [[-7.0, -8.7, "ajoelhado", 30.0, 55.0]],
		"falas": ["Rezo pelos que atravessaram a ponte.", "Um deles ainda guarda o pátio do castelo. Chamava-se Aldric.", "Quando o olho dele brilhar, a lâmina vem logo atrás."]},
	{"quem": "taberneira", "nome": "Dulce", "rotina": [[-9.6, -1.0, "falar", 10.0, -110.0], [-7.5, 3.5, "bracos_cruzados", 8.0, -60.0]],
		"falas": ["Ainda há sopa. Ninguém pergunta de quê.", "No Menu há doze poderes. Experimente longe da minha porta."]},
	{"quem": "moca", "nome": "Inês", "rotina": [[6.3, -8.6, "colher", 9.0, -70.0], [5.5, 1.0, "parado", 4.0, 40.0], [8.5, 15.5, "regar", 9.0, -60.0], [5.5, 1.0, "parado", 3.0, 150.0]],
		"falas": ["O poço devolve vozes, à noite. Finjo que não ouço.", "No pântano as luzes andam. Não as siga."]},
	{"quem": "guarda", "nome": "Rui, da ronda", "rotina": [[3.2, -7.5, "parado", 7.0, 5.0], [3.6, 20.0, "parado", 7.0, 180.0]],
		"falas": ["Alto. Ah, é você. Passe.", "Aperte Defesa bem no instante do golpe e eles abrem a guarda. Segurar também serve, mas cansa.", "Do outro lado da ponte já não é nosso."]},
]

var ficha := {}
var jogo: JogoTeste
var figura: Figura
var a_falar := false

var _i := 0
var _t := 0.0
var _anda := false
var _v := 0.0
var _y := 0.0


func prepara(j: JogoTeste) -> void:
	jogo = j
	collision_layer = 2
	collision_mask = 0
	var c := CapsuleShape3D.new()
	c.radius = 0.34
	c.height = 1.75
	var s := CollisionShape3D.new()
	s.shape = c
	s.position.y = 0.88
	add_child(s)
	figura = Figura.new()
	figura.quem = ficha.quem
	add_child(figura)
	figura.pes.chao = jogo.mundo.altura
	var p: Array = ficha.rotina[0]
	global_position = Vector3(p[0], jogo.mundo.altura(p[0], p[1]), p[1])
	_chega()


func _chega() -> void:
	_anda = false
	_t = 0.0
	var p: Array = ficha.rotina[_i]
	figura.faz(p[2], {"entra": 0.4})
	figura.pes.peso = 0.0 if p[2] in ["ajoelhado", "sentado"] else 1.0


func fala(sim: bool) -> void:
	a_falar = sim
	if sim:
		figura.pes.peso = 1.0
		figura.faz("falar", {"entra": 0.35})
	elif _anda:
		figura.solta_acao(0.3)
	else:
		_chega()


func _physics_process(delta: float) -> void:
	var longe := global_position.distance_to(jogo.heroi.global_position)
	if longe > 70.0:
		return
	_t += delta
	var p: Array = ficha.rotina[_i]
	var olha := deg_to_rad(p[4])
	var quer := 0.0
	if a_falar:
		var d := jogo.heroi.global_position - global_position
		olha = atan2(-d.x, -d.z)
		if longe > 4.5:
			jogo.hud.fecha_fala()
	elif _anda:
		var d := Vector3(p[0], 0, p[1]) - global_position * Vector3(1, 0, 1)
		olha = atan2(-d.x, -d.z)
		if d.length() < 0.15:
			_chega()
		elif ((jogo.heroi.global_position - global_position) * Vector3(1, 0, 1)).length() > 0.95 or d.dot(jogo.heroi.global_position - global_position) < 0.0:
			quer = 1.25
	elif _t > float(p[3]) and ficha.rotina.size() > 1:
		_i = (_i + 1) % ficha.rotina.size()
		_anda = true
		figura.solta_acao(0.4)
		figura.pes.peso = 1.0
	rotation.y = lerp_angle(rotation.y, olha, 1.0 - exp(-4.0 * delta))
	_v = lerpf(_v, quer, 1.0 - exp(-5.0 * delta))
	if _v > 0.02:
		var n := global_position - global_basis.z * _v * delta
		n.y = lerpf(global_position.y, jogo.mundo.altura(n.x, n.z), 1.0 - exp(-14.0 * delta))
		global_position = n
	_y += delta
	if longe > 45.0 or (longe > 22.0 and _y < 0.05):
		return
	figura.pes.active = longe < 16.0
	figura.anda(_v)
	figura.anima(_y)
	_y = 0.0
