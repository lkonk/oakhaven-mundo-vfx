extends RefCounted
## O cavaleiro fica direito na sela e a capa não estica, parado, a trote e a galope.
var r; var j
func ve(n: String, sim: bool, mais := "") -> void: print("LOG ", "ok   " if sim else "FALHA ", n, " ", mais)
func corre():
	var a: PackedStringArray = r.args()
	var p = Partida.new(); p.heroi = a[2] if a.size() > 2 else "mecia"
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	p.relogio = 9999.0
	await j.muda_para(Vector3(-300, 0, 760), 0.6); await r.seg(0.6)
	j.montaria.poe(j.heroi.global_position + Vector3(1.5, 0, 0), 0.6); await r.q(4)
	j.heroi.monta(); await r.seg(0.9); ve("montou", j.heroi.estado == 12)
	var f = j.heroi.figura
	j.camara.distancia = 1.9
	for fase in [["parado", 0.0, false], ["trote", 0.6, false], ["galope", 1.0, true]]:
		var pior := 1.0; var capa := 0.0; var vm := 0.0
		for i in 150:
			j.hud.comandos.vara = Vector2(sin(i * 0.05) * 0.4, -1).normalized() * fase[1]
			InputRouter.disparar = fase[2]
			await r.process_frame
			var t: Vector3 = (f.osso("neck_01") - f.osso("pelvis")).normalized()
			pior = minf(pior, t.y); vm = maxf(vm, j.montaria.v)
			if f.capa:
				for q in 9:
					var l := 0.0
					for k in range(1, 11): l += f.capa._p[k * 9 + q].distance_to(f.capa._p[(k - 1) * 9 + q])
					capa = maxf(capa, l)
		ve("tronco direito " + fase[0], pior > 0.6, "pior %.2f v %.1f" % [pior, vm])
		j.camara.giro = j.montaria.rumo + 1.0; await r.q(2); await r.foto(fase[0])
		ve("capa inteira " + fase[0], capa < f.capa.comprimento * f.scale.x * 1.15 if f.capa else true, "%.2f m" % capa)
	j.heroi.desmonta(); await r.seg(0.6); ve("desmontou", j.heroi.estado != 12)
