extends RefCounted
# joga sozinho: um passo por quadro
var j; var r; var habil := 0.6; var posto := Vector3(0,0,14); var pr := 0; var lad := 1.0; var dv := 0; var dvd := Vector3.ZERO
func passo():
	var h = j.heroi
	if h.morto or not j.a_correr: j.hud.comandos.vara = Vector2.ZERO; return
	var a = j.mestre.mais_perto(h.global_position, h.frente(), 26.0)
	var vai = Vector3.ZERO
	h.defende = false
	if a:
		h.alvo = a; h.preso = true
		var d = (a.global_position - h.global_position) * Vector3(1,0,1)
		if d.length() > 2.4 + a.ficha.raio: vai = d.normalized()
		var perigo = a._olho.visible and d.length() < 5.0
		if perigo and randf() < habil * 0.12: h.pede("esquiva"); vai = d.normalized().cross(Vector3.UP)
		elif h.vida < h.vida_max * 0.4 and h.frascos > 0: h.pede("frasco")
		elif d.length() < 12 and randf() < (0.10 if h.caster.can_use_magic() else 0.04): h.pede(["poder", "casa1", "casa2", "casa3", "casa4"].pick_random())
		elif d.length() < 3.0 + a.ficha.raio and randf() < 0.3: h.pede("golpe" if randf() < 0.85 else "pesado")
	else:
		h.preso = false
		var d = (posto - h.global_position) * Vector3(1,0,1)
		if d.length() > 1.5: vai = d.normalized()
	if dv > 0: dv -= 1; vai = dvd
	elif vai != Vector3.ZERO and h.estado == 0 and h.is_on_wall() and h.get_real_velocity().length() < 1.5:
		pr += 1
		if pr > 12:
			pr = 0; dv = 40; var n = h.get_wall_normal() * Vector3(1,0,1); dvd = (Vector3(-n.z,0,n.x) * lad + n * 0.2).normalized()
			if randf() < 0.4: lad = -lad
	else: pr = 0
	var l = Basis(Vector3.UP, -j.camara.vista()) * vai
	j.hud.comandos.vara = Vector2(l.x, l.z)
