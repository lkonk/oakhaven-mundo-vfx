class_name OpcoesCalcada
extends RefCounted
## Preferências do aparelho (não da partida): desempenho, som, câmara e controle.

const FICHEIRO := "user://calcada_opcoes.cfg"
## escala 3D, alcance da sombra, relva (0 a 1), alcance da relva, inimigos de pé, quadros por segundo, msaa
const PERFIS: Array[Dictionary] = [
	{"nome": "Bateria", "escala": 0.50, "sombra": 0.0, "relva": 0.0, "longe": 0.0, "lotacao": 7, "fps": 30, "msaa": 0},
	{"nome": "Leve", "escala": 0.60, "sombra": 45.0, "relva": 0.35, "longe": 26.0, "lotacao": 8, "fps": 60, "msaa": 0},
	{"nome": "Equilibrado", "escala": 0.72, "sombra": 65.0, "relva": 0.65, "longe": 36.0, "lotacao": 10, "fps": 60, "msaa": 1},
	{"nome": "Alto", "escala": 0.85, "sombra": 85.0, "relva": 1.0, "longe": 48.0, "lotacao": 12, "fps": 60, "msaa": 1},
	{"nome": "Máximo", "escala": 1.0, "sombra": 110.0, "relva": 1.0, "longe": 64.0, "lotacao": 14, "fps": 60, "msaa": 1},
]
const CONTROLES: Array[String] = ["Automático", "Switch / Nova Lite", "Xbox", "PlayStation"]

static var perfil := 2
static var auto := true
static var musica := 0.7
static var efeitos := 0.9
static var tremor := true
static var sensivel := 1.0
static var controle := 0
static var zona_morta := 0.18
static var fluidez := false
static var _lido := false


static func le() -> void:
	if _lido:
		return
	_lido = true
	perfil = 2 if OS.has_feature("mobile") else 3
	var c := ConfigFile.new()
	if c.load(FICHEIRO) != OK:
		return
	perfil = clampi(int(c.get_value("a", "perfil", perfil)), 0, 4)
	auto = bool(c.get_value("a", "auto", auto))
	musica = clampf(float(c.get_value("a", "musica", musica)), 0.0, 1.0)
	efeitos = clampf(float(c.get_value("a", "efeitos", efeitos)), 0.0, 1.0)
	tremor = bool(c.get_value("a", "tremor", tremor))
	sensivel = clampf(float(c.get_value("a", "sensivel", sensivel)), 0.4, 2.0)
	controle = clampi(int(c.get_value("a", "controle", controle)), 0, 3)
	fluidez = bool(c.get_value("a", "fluidez", fluidez))
	zona_morta = clampf(float(c.get_value("a", "zona_morta", zona_morta)), 0.05, 0.4)


static func grava() -> void:
	var c := ConfigFile.new()
	for k: String in ["perfil", "auto", "musica", "efeitos", "tremor", "sensivel", "controle", "zona_morta", "fluidez"]:
		c.set_value("a", k, {"perfil": perfil, "auto": auto, "musica": musica, "efeitos": efeitos, "tremor": tremor, "sensivel": sensivel, "controle": controle, "zona_morta": zona_morta, "fluidez": fluidez}[k])
	c.save(FICHEIRO)
