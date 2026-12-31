class_name JornadaCalcada
extends Node
## A viagem de quem joga: a hora do mundo (só ambiente), o descanso, os marcos da calçada, os viajantes à porta,
## as moedas que ficam onde se cai, quem luta ao teu lado contra os senhores e o encontro com Ausenda.
## Não há ondas, nem portão a defender, nem noites a contar: o modo está em WorldModeConfig.

signal hora_mudou(fase: String)
signal descansou(ciclo: int)

const CEU := {"dia": 0, "tarde": 1, "noite": 2}
const DIZ_HORA := {"dia": "Amanheceu", "tarde": "Entardece", "noite": "Caiu a noite"}
## Ao fim da calçada, onde Ausenda responde.
const FIM_DA_CALCADA := Vector2(-260.0, 1528.0) ## o terreiro da Sé
const ARENA := 46.0 ## mais longe do que isto ela volta à água

var jogo: JogoCalcada
var ausenda: InimigoCalcada
var _legiao: Array[SoldadoCalcada] = []
var _senhor: InimigoCalcada
var _brasa: MeshInstance3D
var _leonor := 0.0
var _gelo := 0.0
var _t := 0.0


func prepara(j: JogoCalcada) -> void:
	jogo = j
	jogo.mestre.chefe_mudou.connect(func(i: InimigoCalcada) -> void: _senhor = i)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.3
	var lume := ShaderMaterial.new()
	lume.shader = preload("res://shaders/lume.gdshader")
	_brasa = VfxForja.peca(jogo, q, lume)
	_brasa.visible = false


func p() -> Partida:
	return jogo.partida


# ---------- A hora ----------

## Onde vai o dia inteiro, de 0 (nascer do sol) a 1.
func hora() -> float:
	var antes := 0.0
	var tudo := 0.0
	for f: Array in DadosCalcada.HORAS:
		if f[0] == p().fase:
			antes = tudo + minf(p().relogio, f[1])
		tudo += float(f[1])
	return antes / tudo


func _dura(fase: String) -> float:
	for f: Array in DadosCalcada.HORAS:
		if f[0] == fase:
			return f[1]
	return 1.0


## Em certas noites a lua nasce vermelha e anda mais gente fora de casa.
func lua_de_sangue() -> bool:
	return p().fase == "noite" and p().dia % DadosCalcada.LUA_DE_SANGUE == 0


## Põe o mundo de acordo com a partida, ao começar ou ao carregar.
func retoma() -> void:
	_larga_ausenda()
	_senhor = null
	_poe_ceu(0.0)
	for i in jogo.mundo.fogos.size():
		jogo.mundo.fogos[i].acende(i in p().marcos)
	_mostra_brasa()


func _poe_ceu(segundos: float) -> void:
	jogo.mundo.atmosfera.muda(3 if lua_de_sangue() else CEU.get(p().fase, 0), segundos)
	# a chuva sai do dia, para ser a mesma ao reabrir a partida
	var sorte := absi(hash(p().dia * 7 + CEU.get(p().fase, 0)))
	jogo.mundo.chove([0.55, 1.0][sorte / 5 % 2] if sorte % 5 == 0 else 0.0)


func _process(delta: float) -> void:
	if jogo == null or not jogo.a_correr:
		return
	_quadro_aliados(delta)
	_t += delta
	if _t > 0.25:
		_quadro_lume(_t)
		_t = 0.0
	if GameState.is_training_area or jogo.fundos.ativo(): # lá em baixo não há sol
		return
	p().relogio += delta
	if p().relogio > _dura(p().fase):
		passa_a({"dia": "tarde", "tarde": "noite", "noite": "dia"}.get(p().fase, "dia"), 16.0)


## Muda a hora do mundo. Ninguém perde nada com isso.
func passa_a(fase: String, segundos: float) -> void:
	if fase == "dia":
		GameState.proximo_dia()
		if p().obra("turfeira") > 0:
			p().ganha("turfa", 3 * p().obra("turfeira"))
			jogo.hud.nota("+%d turfa da turfeira" % (3 * p().obra("turfeira")), "turfa")
	else:
		GameState.muda_fase(fase)
	_poe_ceu(segundos)
	if ausenda == null:
		AudioBusManager.musica(fase)
	if segundos > 0.0:
		jogo.hud.nota(DIZ_HORA[fase] if not lua_de_sangue() else "A lua nasceu vermelha", fase)
	hora_mudou.emit(fase)
	SaveManager.grava()


## Na fogueira: deixar passar o tempo até à hora que se quer.
func espera_por(fase: String) -> void:
	var onde := jogo.heroi.global_position
	await jogo.muda_para(onde, jogo.heroi.rotation.y, func() -> void:
		passa_a(fase, 0.0)
		descansa())
	jogo.hud.titulo(DIZ_HORA[fase], jogo.mundo.lugar_em(onde).get("nome", ""))


# ---------- Descanso ----------

## O descanso enche o herói e o mundo: quem guardava um lugar volta a guardá-lo, e as ervas crescem.
## Senhores e veteranos vencidos não voltam.
func descansa() -> void:
	p().ciclo += 1
	p().colhidos.clear()
	if p().recado.get("pago", false):
		p().recado = {}
	_larga_ausenda()
	jogo.mundo_volta()
	jogo.heroi.cura_tudo()
	descansou.emit(p().ciclo)
	SaveManager.grava()


## Junto a um lume aceso, quem salvou o carvalho cura-se sem frasco.
func _quadro_lume(delta: float) -> void:
	var h := jogo.heroi
	if not p().perdidas.is_empty() and not GameState.is_training_area:
		_brasa.visible = h.global_position.distance_to(_brasa.global_position) < 160.0
		if Vector2(h.global_position.x - float(p().perdidas.x), h.global_position.z - float(p().perdidas.z)).length() < 2.2 and not h.morto:
			apanha_perdidas()
	if p().decidiu("carvalho") and h.vida > 0.0 and h.vida < h.vida_max and jogo.lume_perto(h.global_position, 14.0):
		h.vida = minf(h.vida + delta * 3.0, h.vida_max)


# ---------- Cair ----------

## Quem cai deixa as moedas onde caiu. Se cair outra vez antes de as ir buscar, perdem-se.
func larga_moedas() -> int:
	var n := p().moedas
	if n <= 0:
		return 0
	var o := jogo.heroi.global_position
	if jogo.fundos.ativo():
		var b := jogo.fundos.onde(jogo.fundos.reg)
		o = Vector3(b.x, 0, b.y)
	var q := jogo.mundo.pousa(o.x, o.z, 0.8)
	p().moedas = 0
	p().perdidas = {"x": q.x, "z": q.z, "n": n}
	_mostra_brasa()
	return n


func apanha_perdidas() -> void:
	var n := int(p().perdidas.get("n", 0))
	p().perdidas = {}
	_brasa.visible = false
	p().moedas += n # são as mesmas: a Moeda do Barqueiro não as dobra
	p().mudou.emit("moedas")
	AudioBusManager.diz("moeda")
	jogo.efeitos.brilho(jogo.heroi.global_position + Vector3(0, 1.0, 0), 2.2, Color(1.0, 0.72, 0.34))
	jogo.hud.nota("Recuperaste %d moedas" % n, "moedas")
	SaveManager.grava()


func _mostra_brasa() -> void:
	var q: Dictionary = p().perdidas
	_brasa.visible = not q.is_empty()
	if _brasa.visible:
		_brasa.global_position = Vector3(q.x, jogo.mundo.altura(q.x, q.z) + 0.9, q.z)


# ---------- Marcos da calçada ----------

func acende_marco(f: FogoCalcada) -> void:
	var i := jogo.mundo.fogos.find(f)
	if i < 0 or f.aceso:
		return
	f.acende(true)
	if GameState.is_training_area:
		return
	if i not in p().marcos:
		p().marcos.append(i)
		p().ganha("xp", 25)
	var falta := WorldModeConfig.MARCOS - p().marcos.size()
	if falta > 0:
		jogo.hud.nota("Marco da calçada: %d de %d" % [p().marcos.size(), WorldModeConfig.MARCOS], "fogo")
	else:
		jogo.hud.titulo("A calçada está acesa", "Ao fundo, alguém deixou de cantar para ouvir." if pode_chamar() else "Traz um badalo da Sé até ao fim dela.")
	SaveManager.grava()


## Ausenda responde quando a calçada está acesa e há um badalo para tocar. Depois do fim verdadeiro, já não está.
func pode_chamar() -> bool:
	return p().marcos.size() >= WorldModeConfig.MARCOS and p().badalos.size() >= WorldModeConfig.BADALOS_PARA_AUSENDA and "verdadeiro" not in p().finais


func usaveis(prova: Callable) -> void:
	if GameState.is_training_area or ausenda != null or not pode_chamar():
		return
	var y := jogo.mundo.altura(FIM_DA_CALCADA.x, FIM_DA_CALCADA.y)
	prova.call(Vector3(FIM_DA_CALCADA.x, y, FIM_DA_CALCADA.y), "Tocar o badalo", chama_ausenda, 4.0)


## Cada badalo a mais tira-lhe força: com os três, a Sé inteira toca contra ela.
func chama_ausenda() -> void:
	if ausenda != null:
		return
	var n := p().badalos.size()
	jogo.mestre.recolhe_tudo()
	var o := Vector3(FIM_DA_CALCADA.x, 0.0, FIM_DA_CALCADA.y + 15.0)
	o.y = jogo.mundo.altura(o.x, o.z) + 0.05
	ausenda = jogo.mestre.solta("cantora", o, 0.0, {"perigo": clampi(2 + p().nivel() / 4, 2, 6), "vida": 1.45 - 0.15 * n})
	if ausenda == null:
		return
	ausenda.emerge()
	ausenda.lugar = "ausenda"
	ausenda.furia = false
	jogo.efeitos.agua(o)
	AudioBusManager.diz("badalada", 3.0)
	AudioBusManager.diz("canto", 2.0)
	AudioBusManager.musica("chefe")
	jogo.hud.titulo(ausenda.chama_se(), "Canta um nome, sempre o mesmo.")
	jogo.mestre.chefe_mudou.emit(ausenda)
	if p().decidiu("legiao"):
		for i in 3:
			var s := SoldadoCalcada.new()
			jogo.add_child(s)
			var x := FIM_DA_CALCADA.x - 1.8 + 1.8 * i
			var z := FIM_DA_CALCADA.y + 4.0 + absf(x - FIM_DA_CALCADA.x)
			s.prepara(jogo, Vector3(x, jogo.mundo.altura(x, z), z))
			s.figura.tinge(Color(0.45, 0.80, 1.0, 0.6))
			_legiao.append(s)


func ausenda_caiu() -> void:
	ausenda = null
	_solta_legiao()
	jogo.acaba("verdadeiro" if p().badalos.size() >= WorldModeConfig.BADALOS else "bom")


func _larga_ausenda() -> void:
	if ausenda != null and is_instance_valid(ausenda) and ausenda.ativo and not ausenda.morto:
		ausenda.recolhe()
		jogo.mestre.chefe_mudou.emit(null)
	ausenda = null
	_solta_legiao()


func _solta_legiao() -> void:
	for s in _legiao:
		s.queue_free()
	_legiao.clear()


# ---------- Quem luta contigo ----------

## Quem as histórias juntaram à viagem aparece nas lutas com senhores, estejam onde estiverem.
func _quadro_aliados(delta: float) -> void:
	if ausenda != null and not ausenda.morto and Vector2(jogo.heroi.global_position.x, jogo.heroi.global_position.z).distance_to(FIM_DA_CALCADA) > ARENA:
		_larga_ausenda()
		AudioBusManager.musica(p().fase)
		jogo.hud.nota("Ausenda voltou à água", "som")
		return
	if _senhor == null or not is_instance_valid(_senhor) or not _senhor.ativo or _senhor.morto or _senhor.estado == InimigoCalcada.E.RONDA:
		return
	_leonor += delta
	_gelo += delta
	var h := jogo.heroi
	var ele := _senhor.global_position
	if h.morto or ele.distance_to(h.global_position) > 40.0:
		return
	if p().decidiu("princesa") == "viva" and _leonor > 4.5:
		_leonor = 0.0
		var de := h.global_position - (ele - h.global_position).normalized() * 9.0 + Vector3(0, 6.5, 0)
		jogo.atira(de, _senhor, 16.0 + 2.0 * p().nivel(), "seta", de.direction_to(ele))
	if (p().decidiu("mago") == "livre" or p().decidiu("lente")) and _gelo > 12.0:
		_gelo = 0.0
		_senhor.sofre("gela", 3.0, 1.0)
		_senhor.leva(14.0 + 2.0 * p().nivel(), ele + Vector3.BACK, 0.5, "poder")
		jogo.efeitos.brilho(ele + Vector3(0, 1.0, 0), 2.6, Color(0.6, 0.85, 1.0))


# ---------- Viajantes ----------

## Os viajantes chegam um grupo por dia, uma vez cada um, e esperam o tempo que for preciso.
func ve_viajantes() -> void:
	var c := p().caravana
	if not c.is_empty() and not c.get("feita", false):
		if jogo.viajantes().is_empty():
			jogo.poe_viajantes(int(c.i))
		return
	if p().fase != "dia" or int(c.get("dia", 0)) == p().dia or p().chegados >= DadosCalcada.CARAVANAS.size():
		return
	if p().dia == 1 and p().relogio < 90.0: # deixa primeiro ver o mundo
		return
	p().caravana = {"i": p().chegados, "feita": false, "dentro": false, "dia": p().dia}
	jogo.poe_viajantes(p().chegados)
	p().chegados += 1
	if NpcCallChip.ate_a_porta(jogo.heroi.global_position) < 400.0:
		AudioBusManager.diz("badalada", -4.0)
		jogo.hud.nota("Há viajantes à porta da Portagem", "gente")
