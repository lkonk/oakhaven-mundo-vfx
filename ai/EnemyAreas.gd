class_name EnemyAreas
extends Node3D
## Golpes que caem num sítio marcado no chão: primeiro o aviso, à vista de todos, depois a pancada.
## Sai quem anda. As marcas vêm da reserva (PoolManager), na camada dos avisos, que nunca é a primeira a faltar.

const CHAVE := &"projeta"
## Segundos que a marca fica depois de bater, a apagar-se.
const APAGA := 0.45

var jogo: JogoCalcada
var _l: Array[Dictionary] = []


## `demora`: segundos entre a marca e a pancada. `cor` é a de quem a lançou.
func marca(onde: Vector3, raio: float, demora: float, dano: float, de: InimigoCalcada, cor: Color) -> void:
	var p := jogo.no_chao(onde)
	demora = maxf(demora, EnemyBrainFSM.LEITURA)
	var no: Node3D = PoolManager.pede(CHAVE, PoolManager.AVISO) if PoolManager.tem(CHAVE) else null
	var a := {"p": p, "raio": raio, "bate": demora, "t": 0.0, "dano": dano, "de": de, "cor": cor, "no": no, "bateu": false}
	if no:
		no.set_meta("dono_rig", self)
		var m := VfxRig3D.materia_de_aviso(no)
		m.set_shader_parameter("cor_funda", cor * Color(0.22, 0.12, 0.12))
		m.set_shader_parameter("cor_meia", cor)
		m.set_shader_parameter("cor_clara", cor.lerp(Color.WHITE, 0.22))
		for k: String in ["comprido", "abre", "lados", "dentes", "voltas", "so_beira", "modo"]:
			m.set_shader_parameter(k, {"comprido": 1.0, "abre": 0.8, "dentes": 0.0}.get(k, 0))
		m.set_shader_parameter("raio", raio)
		m.set_shader_parameter("nivel_agua", MapaMundo.MAR)
		m.set_shader_parameter("entra", minf(0.22, demora * 0.4))
		m.set_shader_parameter("bate", demora)
		m.set_shader_parameter("ate", demora + 0.08)
		m.set_shader_parameter("sai", APAGA)
		m.set_shader_parameter("runas", 0.0)
		m.set_shader_parameter("gira", 0.15)
		m.set_shader_parameter("t", 0.0)
		(no as MeshInstance3D).material_override = m
		no.global_transform = VfxRig3D.deitado_em(p, raio, jogo.mundo.altura)
		a.mat = m
	_l.append(a)


func quantas() -> int:
	return _l.size()


func limpa() -> void:
	for a in _l:
		_devolve(a)
	_l.clear()


func _devolve(a: Dictionary) -> void:
	if a.no and PoolManager.esta_vivo(a.no) and a.no.get_meta("dono_rig", null) == self:
		PoolManager.devolve(a.no)
	a.no = null


func _physics_process(delta: float) -> void:
	if _l.is_empty():
		return
	var fora := false
	for a in _l:
		a.t += delta * jogo.mestre.tempo_em(a.p)
		if a.no:
			(a.mat as ShaderMaterial).set_shader_parameter("t", a.t)
		if not a.bateu and a.t >= float(a.bate):
			a.bateu = true
			_bate(a)
		if a.t > float(a.bate) + APAGA:
			_devolve(a)
			fora = true
	if fora:
		_l = _l.filter(func(a: Dictionary) -> bool: return a.t <= float(a.bate) + APAGA)


func _bate(a: Dictionary) -> void:
	var p: Vector3 = a.p
	var h := jogo.heroi
	jogo.efeitos.pancada(p, 0.45 * float(a.raio))
	jogo.efeitos.brilho(p + Vector3(0, 0.7, 0), float(a.raio) * 0.8, a.cor)
	AudioBusManager.toca("pancada", p, -5.0)
	var d := (h.global_position - p) * Vector3(1, 0, 1)
	if d.length() < float(a.raio) + 0.15 and absf(h.global_position.y - p.y) < 1.6:
		h.leva(a.dano, p, float(a.raio) > 2.4, a.de if is_instance_valid(a.de) and not a.de.morto else null)
