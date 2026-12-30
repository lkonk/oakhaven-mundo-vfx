class_name OpcoesCalcada
extends RefCounted
## Preferências do aparelho (não da partida): desempenho, som, câmara e controle.

const FICHEIRO := "user://calcada_opcoes.cfg"

static var perfil := 2
static var auto := true
## Os quatro volumes do jogo. O AudioBusManager reparte-os pelos barramentos.
static var volumes := {"geral": 1.0, "musica": 0.7, "efeitos": 0.9, "ambiente": 0.9}
static var tremor := true
static var sensivel := 1.0
static var controle := 0
static var zona_morta := 0.18
## Segundos em que um comando dado cedo de mais ainda conta.
static var memoria := 0.32
static var fluidez := false
## Tamanho dos botões de toque.
static var botoes := 1.0
static var _lido := false


static func le() -> void:
	if _lido:
		return
	_lido = true
	perfil = 2 if OS.has_feature("mobile") else 3
	var c := ConfigFile.new()
	if c.load(FICHEIRO) != OK:
		return
	perfil = clampi(int(c.get_value("a", "perfil", perfil)), 0, QualityProfiles.TABELA.size() - 1)
	auto = bool(c.get_value("a", "auto", auto))
	for v: String in volumes:
		volumes[v] = clampf(float(c.get_value("a", v, volumes[v])), 0.0, 1.0)
	tremor = bool(c.get_value("a", "tremor", tremor))
	sensivel = clampf(float(c.get_value("a", "sensivel", sensivel)), 0.4, 2.0)
	controle = clampi(int(c.get_value("a", "controle", controle)), 0, 3)
	fluidez = bool(c.get_value("a", "fluidez", fluidez))
	zona_morta = clampf(float(c.get_value("a", "zona_morta", zona_morta)), 0.05, 0.4)
	memoria = clampf(float(c.get_value("a", "memoria", memoria)), 0.1, 0.5)
	botoes = clampf(float(c.get_value("a", "botoes", botoes)), 0.85, 1.2)


static func grava() -> void:
	var c := ConfigFile.new()
	var d := {"perfil": perfil, "auto": auto, "tremor": tremor, "sensivel": sensivel, "controle": controle, "zona_morta": zona_morta, "memoria": memoria, "fluidez": fluidez, "botoes": botoes}
	d.merge(volumes)
	for k: String in d:
		c.set_value("a", k, d[k])
	c.save(FICHEIRO)
