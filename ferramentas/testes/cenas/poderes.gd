extends RefCounted
# poderes LISTA [perfil] [tarde|noite|dia] : LISTA = 12:0.3,0.6;13:0.2  (foto nesses instantes) ou "todos" (conta danos, sem fotos)
var r; var j
func monta(n := 4, dist := 7.0):
	var h = j.heroi
	j.mestre.recolhe_tudo()
	var f: Vector3 = h.frente()
	var l := []
	for k in n:
		var o: Vector3 = [Vector3(0,0,0), Vector3(1.9,0,0.9), Vector3(-1.8,0,1.2), Vector3(0.6,0,-2.2)][k]
		var q: Vector3 = h.global_position + f * dist + o
		var i = j._nasce(["afogado","lanceiro","afogado","rastejo"][k], q.x, q.z, "ensaio")
		if i: i.vida = 100000.0; l.append(i); i.sobe = 0.0
	return l
func corre():
	var a: PackedStringArray = r.args()
	var perfil := int(a[3]) if a.size() > 3 else 3
	var hora: String = a[4] if a.size() > 4 else "tarde"
	OpcoesCalcada.auto = false; OpcoesCalcada.perfil = perfil
	var p = Partida.new(); p.heroi = a[5] if a.size() > 5 else "gaspar"; p.poderes = range(PowersRegistry.TOTAL); p.dia = 3
	j.painel._deixa_a_cena()
	j.ensaia(p)
	while not j.a_correr: await r.process_frame
	j.aplica_opcoes()
	j.mundo.atmosfera.muda({"dia":0,"tarde":1,"noite":2}[hora], 0.0)
	var onde := Vector3(0,0,95)
	if a.size() > 6: var s: PackedStringArray = a[6].split(","); onde = Vector3(float(s[0]),0,float(s[1]))
	await j.muda_para(onde, float(a[7]) if a.size() > 7 else 0.0)
	j.hud.esquece()
	await r.seg(0.5)
	var PM = j.get_node("/root/PoolManager")
	if a[2] == "todos":
		for i in range(int(OS.get_environment("INI")), mini(int(OS.get_environment("INI")) + 15, PowersRegistry.TOTAL)):
			j.poe_heroi(onde, 0.0); j.heroi.vida = 60.0; j.heroi._repouso = 0.0; j.heroi._corre_t = 0.0
			await r.seg(0.1)
			var l = monta(); await r.seg(0.1)
			var antes := l.map(func(x): return x.vida)
			PM.pico = 0; j.magia._descansos.clear(); j.magia._folego = 0.0; j.heroi.fsm.desfaz_laco()
			var v0: float = j.heroi.vida
			var males := {}
			j.partida.poder = i; j.lanca_poder()
			var t := 0.0
			var fim: float = PowersRegistry.duracao(i)
			var maxlento := 1.0
			while t < fim + 0.3:
				await r.physics_frame; t += j.get_physics_process_delta_time()
				j.heroi.descansa(0.2)
				for x in l:
					for m in x.males: males[m] = true
					maxlento = minf(maxlento, j.mestre.tempo_em(x.global_position))
			var dano := 0.0
			for k in l.size(): dano += antes[k] - l[k].vida
			print("LOG %2d %-26s dano %5d vida %+.0f males %s tempo %.2f pico %d vivos %d fica %d" % [i, PowersRegistry.de(i).id, dano, j.heroi.vida - v0, males.keys(), maxlento, PM.pico, j.magia.em_curso(), PM.em_uso()])
		return
	for g in a[2].split(";"):
		var i := int(g.get_slice(":", 0))
		j.poe_heroi(onde, float(a[7]) if a.size() > 7 else 0.0); await r.seg(0.25)
		j.magia.limpa(); PM.devolve_tudo()
		var l = monta(4, 6.5); await r.seg(0.5)
		j.camara.inclina = -0.22; j.camara.distancia = 6.2
		j.partida.poder = i; j._mira() if false else null
		j.heroi.figura.faz("magia_solta", {"entra": 0.05, "sai": 0.3})
		j.lanca_poder()
		var ts = g.get_slice(":", 1).split(",")
		var t0: float = j.magia._vivos[-1].t if j.magia._vivos else 0.0
		for t in ts:
			while j.magia._vivos and j.magia._vivos[-1].t < float(t):
				if j.magia._vivos[-1].t > float(t) - 0.45: r.pinta(true); RenderingServer.render_loop_enabled = true
				await r.process_frame; j.heroi.descansa(0.3)
			await r.foto("%02d_%s_%s" % [i, PowersRegistry.de(i).id, t])
