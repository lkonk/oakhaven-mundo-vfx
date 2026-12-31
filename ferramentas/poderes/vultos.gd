extends SceneTree
## Esculpe as aparições dos poderes e grava-as em assets/vultos/. Tudo por código, nada à mão.
##   godot --headless --path . -s ferramentas/poderes/vultos.gd [-- nome,nome]     (Godot 4.7; os ficheiros abrem no 4.3)
## Metros, frente em -Z, pivô no chão (ou onde a peça roda). Depois: importar o projeto e correr a prova `poderes`.

const Barro := preload("res://ferramentas/poderes/barro.gd")
const SAI := "res://assets/vultos/"
const QUADROS := 8
const ACESO := 2.0


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var so := a[0].split(",") if a.size() > 0 else PackedStringArray()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAI))
	for n: String in ["proa", "vela", "leviata_cabeca", "leviata_corpo", "leviata_cauda", "corvo", "corvo_asa", "corvo_asa_e", "manopla", "farol", "feixe", "cadafalso", "lamina", "pendulo", "arco_se", "grade", "lanterna", "carneiro", "ancora", "elo", "andorinha", "vagalhao", "gelo"]:
		if so.is_empty() or n in so:
			_grava(n, call(n))
	for q: Array in [["cavalo", 7800], ["loba", 3600]]:
		if so.is_empty() or q[0] in so:
			_bicho(q[0], q[1])
	quit()


func _grava(nome: String, m: ArrayMesh) -> void:
	ResourceSaver.save(m, SAI + nome + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%-16s %5d triângulos  %s" % [nome, m.surface_get_array_index_len(0) / 3, m.get_aabb().size.snappedf(0.01)])


# ---------- Mar ----------

## Meio galeão afogado: a proa, o convés, a carranca e o mastro partido. Corta-se em z = 2,4 (fica enterrado).
func proa() -> ArrayMesh:
	var b := Barro.new()
	var tabuas := 10
	var casca := func(s: float, w: float, lado: float, fora: float) -> Vector3:
		var quilha := -2.2 + 3.3 * pow(s, 4.0)
		var borda := 1.9 + 1.6 * s * s
		var larg := 2.15 * pow(maxf(1.0 - pow(s, 2.4), 0.0), 0.75) * pow(sin(minf(w, 1.0) * PI * 0.5), 0.6)
		return Vector3(lado * (larg + fora), lerpf(quilha, borda, w), 2.4 - 7.4 * s - 1.7 * w * s * s)
	for lado: float in [-1.0, 1.0]:
		var buraco := func(i: int, j: int) -> bool:
			var t := j / 2
			return Vector2i(i, t) in ([Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(5, 6), Vector2i(7, 5), Vector2i(2, 7), Vector2i(10, 7), Vector2i(11, 7)] if lado > 0.0 else [Vector2i(3, 4), Vector2i(4, 4), Vector2i(4, 5), Vector2i(3, 5), Vector2i(9, 6), Vector2i(9, 7), Vector2i(10, 6), Vector2i(7, 8), Vector2i(1, 6)])
		b.pano(13, tabuas * 2 - 1, func(u: float, k: float) -> Vector3:
			var j := roundi(k * (tabuas * 2 - 1))
			var w := (j / 2 + j % 2) / float(tabuas)
			return casca.call(u, w, lado, 0.09 * (1 - j % 2)),
			func(u: float, k: float) -> float:
				var j := roundi(k * (tabuas * 2 - 1))
				return (0.34 if j % 2 == 1 else 0.86) + 0.12 * Barro.acaso(Vector3(floorf(u * 4.0 + (j / 2) * 0.37), j / 2, lado)), false, buraco)
		b.pano(10, 5, func(u: float, k: float) -> Vector3: return casca.call(u * 0.97, 0.12 + k * 0.82, lado, -0.20), 0.10, true, Callable(), false)
		# borda, escoras e cintas
		var corre := []
		var cinta := []
		for i in 9:
			corre.append((casca.call(i / 8.0, 1.0, lado, 0.05) as Vector3) + Vector3(0, 0.42, 0))
			cinta.append(casca.call(i / 8.0, 0.68, lado, 0.13))
		b.tubo(corre, [0.10, 0.10, 0.10, 0.10, 0.10, 0.10, 0.10, 0.10, 0.10], 5, 0.95, 1)
		b.tubo(cinta, [0.09, 0.09, 0.09, 0.09, 0.09, 0.09, 0.09, 0.09, 0.07], 4, 0.55, 1)
		for i in 13:
			if i in [3, 4, 8]:
				continue
			var p: Vector3 = casca.call(i / 13.0, 1.0, lado, 0.02)
			b.bloco(p + Vector3(0, 0.2, 0), Vector3(0.05, 0.24, 0.05), 0.75)
		# escovém, âncora e corrente
		var f: Vector3 = casca.call(0.72, 0.74, lado, 0.16)
		b.tubo([f, f + Vector3(lado * 0.15, -0.7, 0.1), f + Vector3(lado * 0.12, -1.5, 0.05)], [0.05, 0.05, 0.05], 4, 0.35)
		var g := f + Vector3(lado * 0.16, -1.5, 0.05)
		b.tubo([g, g + Vector3(0, -1.15, 0)], [0.07, 0.09], 5, 0.40)
		b.tubo([g + Vector3(0, -0.75, -0.62), g + Vector3(0, -1.12, -0.38), g + Vector3(0, -1.24, 0), g + Vector3(0, -1.12, 0.38), g + Vector3(0, -0.75, 0.62)], [0.02, 0.08, 0.10, 0.08, 0.02], 5, 0.42, 2)
	# convés
	b.pano(9, 9, func(u: float, k: float) -> Vector3:
		var a: Vector3 = casca.call(u * 0.95, 0.90, 1.0, -0.05)
		return Vector3(lerpf(-a.x, a.x, k), a.y, a.z), func(u: float, k: float) -> float: return 0.45 + 0.16 * Barro.acaso(Vector3(roundf(k * 9.0), roundf(u * 3.0), 1)), false, Callable(), false)
	# roda de proa, gurupés e carranca de braços abertos para trás
	b.tubo([Vector3(0, -2.3, 1.0), Vector3(0, -1.5, -2.4), Vector3(0, 0.4, -4.7), Vector3(0, 2.4, -6.1), Vector3(0, 3.9, -6.9), Vector3(0, 4.35, -6.6)], [0.16, 0.18, 0.20, 0.19, 0.15, 0.05], 6, 0.62, 3)
	b.tubo([Vector3(0, 3.0, -4.6), Vector3(0, 4.3, -7.4), Vector3(0.1, 5.5, -10.0)], [0.20, 0.16, 0.05], 7, 0.80)
	b.tubo([Vector3(0, 1.1, -5.6), Vector3(0, 1.9, -6.5), Vector3(0, 2.6, -6.95), Vector3(0, 3.02, -7.25), Vector3(0, 3.22, -7.40)], [0.16, 0.34, 0.40, 0.30, 0.13], 9, 1.0, 4)
	b.casco([[Vector3(0, 3.42, -7.18), 0.02, 0.02, 0.02], [Vector3(0, 3.45, -7.34), 0.21, 0.24, 0.24], [Vector3(0, 3.44, -7.56), 0.20, 0.22, 0.25], [Vector3(0, 3.40, -7.74), 0.05, 0.08, 0.10]], 9, 1.0)
	for s: float in [-1.0, 1.0]:
		b.tubo([Vector3(s * 0.24, 2.95, -7.12), Vector3(s * 0.72, 2.72, -6.75), Vector3(s * 0.95, 3.05, -6.1)], [0.12, 0.10, 0.05], 6, 1.0)
		b.folha(Vector3(s * 0.10, 3.5, -7.2), Vector3(s * 0.55, 3.2, -6.0), 0.22, Vector3(s * 0.6, 0.8, 0), 0.6, 0.1)
		b.espigao(Vector3(s * 0.14, 3.60, -7.36), Vector3(s * 0.32, 4.15, -7.25), 0.06, 0.9)
	b.espigao(Vector3(0, 3.62, -7.40), Vector3(0, 4.35, -7.40), 0.07, 0.9)
	# mastro partido, verga, cesto e cabos
	b.tubo([Vector3(0, 1.4, -0.7), Vector3(0.05, 5.0, -0.5), Vector3(0.0, 8.7, -0.3)], [0.27, 0.22, 0.15], 8, 0.82)
	for k in 5:
		b.espigao(Vector3(0.07 * cos(k * 1.3), 8.5, -0.3 + 0.07 * sin(k * 1.3)), Vector3(0.18 * cos(k * 1.3), 9.0 + 0.35 * Barro.acaso(Vector3(k, 1, 2)), -0.3 + 0.18 * sin(k * 1.3)), 0.06, 0.95, 4)
	b.tubo([Vector3(-3.0, 6.75, -0.75), Vector3(0, 7.0, -0.72), Vector3(3.1, 6.95, -0.75)], [0.05, 0.14, 0.05], 6, 0.8)
	b.torno([Vector2(0.18, 0.0), Vector2(0.55, 0.12), Vector2(0.66, 0.55), Vector2(0.60, 0.55), Vector2(0.48, 0.16), Vector2(0.0, 0.14)], 9, 0.7, false, Vector3(0, 7.6, -0.35))
	for q: Array in [[Vector3(0, 8.2, -0.35), Vector3(0.05, 5.1, -9.2)], [Vector3(0, 7.7, -0.3), Vector3(1.95, 2.4, 0.9)], [Vector3(0, 7.7, -0.3), Vector3(-1.95, 2.4, 0.9)], [Vector3(0, 7.7, -0.3), Vector3(2.05, 2.4, -0.4)], [Vector3(0, 7.7, -0.3), Vector3(-2.05, 2.4, -0.4)], [Vector3(3.0, 6.95, -0.75), Vector3(1.8, 2.6, -2.2)], [Vector3(-2.9, 6.75, -0.75), Vector3(-1.8, 2.6, -2.2)]]:
		b.tubo([q[0], (q[0] as Vector3).lerp(q[1], 0.5) + Vector3(0, -0.18, 0), q[1]], [0.035, 0.035, 0.035], 3, 0.35, 2)
	return b.coze(0.8, 1.6)


## Pano de vela rasgado, pendurado na verga da proa (as mesmas coordenadas).
func vela() -> ArrayMesh:
	var b := Barro.new()
	b.pano(14, 12, func(u: float, w: float) -> Vector3:
		var s := u * 2.0 - 1.0
		var baixo := 3.0 + 0.5 * sin(u * 9.0) + 0.9 * pow(absf(s), 3.0)
		var bojo := sin(w * PI * 0.85) * (1.0 - s * s * 0.75) * 1.5
		return Vector3(s * (2.9 - 0.25 * sin(w * PI)), lerpf(6.85, baixo, w), -0.85 - bojo),
		func(_u: float, w: float) -> float: return 1.0 - 0.35 * w, true, func(i: int, j: int) -> bool: return Vector2i(i, j) in [Vector2i(3, 8), Vector2i(4, 8), Vector2i(4, 9), Vector2i(3, 9), Vector2i(4, 10), Vector2i(9, 4), Vector2i(10, 5), Vector2i(10, 4), Vector2i(11, 10), Vector2i(11, 11), Vector2i(10, 11), Vector2i(1, 11), Vector2i(6, 11), Vector2i(7, 11), Vector2i(7, 10)], false)
	return b.coze(0.3)


## Cabeça da besta: a olhar para -Z, boca aberta. O pescoço acaba em z = 0,4, com 0,95 de raio.
func leviata_cabeca() -> ArrayMesh:
	var b := Barro.new()
	var pele := func(u: float, w: float) -> float: return 0.72 + 0.20 * sin(u * TAU * 5.0) * (1.0 - w) + (0.25 if u > 0.5 else 0.0) * 0.4
	b.casco([[Vector3(0, 0, 0.45), 0.86, 0.92, 0.70], [Vector3(0, 0.10, -0.35), 1.06, 1.02, 0.42], [Vector3(0, 0.12, -1.15), 0.98, 0.84, 0.26], [Vector3(0, 0.02, -2.1), 0.66, 0.50, 0.20], [Vector3(0, -0.06, -2.9), 0.40, 0.34, 0.16], [Vector3(0, -0.12, -3.25), 0.05, 0.06, 0.05]], 16, pele, 4)
	# maxila de baixo, descaída
	b.x = Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0, -0.30, -0.10))
	b.casco([[Vector3(0, -0.15, 0.55), 0.55, 0.30, 0.42], [Vector3(0, -0.16, -0.40), 0.86, 0.12, 0.44], [Vector3(0, -0.10, -1.40), 0.66, 0.08, 0.34], [Vector3(0, 0.0, -2.35), 0.36, 0.08, 0.22], [Vector3(0, 0.10, -2.75), 0.05, 0.04, 0.05]], 14, 0.62, 4)
	for s: float in [-1.0, 1.0]:
		for k in 8:
			var z := -0.55 - k * 0.26
			var x := lerpf(0.76, 0.24, pow(k / 7.0, 1.4)) * s
			b.espigao(Vector3(x, -0.05, z), Vector3(x * 1.05, 0.30 + 0.22 * ((k + 1) % 2), z - 0.06), 0.075, 1.25, 5, Vector3(s * 0.05, 0, 0))
	b.espigao(Vector3(0, -0.50, -1.2), Vector3(0, -1.15, -1.0), 0.14, 0.8)
	b.espigao(Vector3(0, -0.38, -1.9), Vector3(0, -0.92, -1.8), 0.11, 0.8)
	b.x = Transform3D.IDENTITY
	# goela acesa
	b.casco([[Vector3(0, -0.28, 0.35), 0.40, 0.30, 0.40], [Vector3(0, -0.30, -0.35), 0.62, 0.22, 0.46], [Vector3(0, -0.28, -0.75), 0.05, 0.05, 0.05]], 10, ACESO, 2)
	for s: float in [-1.0, 1.0]:
		for k in 10:
			var z := -0.62 - k * 0.255
			var x := lerpf(0.88, 0.22, pow(k / 9.0, 1.3)) * s
			b.espigao(Vector3(x, -0.12, z), Vector3(x * 1.02, -0.48 - 0.28 * (k % 2), z - 0.05), 0.085, 1.25, 5, Vector3(s * 0.05, 0, 0))
		# arcada, olho, chifres e barbatana da face
		b.tubo([Vector3(s * 0.62, 0.92, -0.35), Vector3(s * 0.90, 0.80, -0.95), Vector3(s * 0.74, 0.55, -1.75)], [0.10, 0.20, 0.05], 6, 0.95)
		b.casco([[Vector3(s * 0.86, 0.52, -0.92), 0.02, 0.02, 0.02], [Vector3(s * 0.88, 0.52, -1.10), 0.13, 0.13, 0.13], [Vector3(s * 0.84, 0.50, -1.30), 0.02, 0.02, 0.02]], 8, ACESO, 2)
		b.tubo([Vector3(s * 0.70, 0.85, -0.20), Vector3(s * 1.15, 1.45, 0.45), Vector3(s * 1.25, 1.55, 1.35), Vector3(s * 1.05, 1.95, 2.0)], [0.24, 0.18, 0.11, 0.01], 7, 1.1)
		b.tubo([Vector3(s * 0.92, 0.35, 0.05), Vector3(s * 1.45, 0.45, 0.60), Vector3(s * 1.60, 0.30, 1.20)], [0.15, 0.10, 0.01], 6, 1.05)
		for k in 5:
			b.folha(Vector3(s * 0.92, -0.05 - k * 0.12, 0.10), Vector3(s * (1.75 - k * 0.12), 0.35 - k * 0.42, 1.25 - k * 0.10), 0.20, Vector3(0, 1, 0.3), 0.55, 0.15)
	for k in 6:
		var z := -1.9 + k * 0.42
		b.espigao(Vector3(0, 0.50 + 0.42 * smoothstep(-2.0, -0.8, z), z), Vector3(0, 0.95 + 0.62 * smoothstep(-2.0, -0.4, z), z + 0.38), 0.10 + 0.02 * k, 1.0)
	return b.coze(0.8, 0.9)


## Um gomo do corpo: 1,3 m de comprido, 0,95 de raio, escama por cima, ventre estriado e uma lâmina no dorso.
func leviata_corpo() -> ArrayMesh:
	var b := Barro.new()
	b.casco([[Vector3(0, 0, 0.80), 0.70, 0.74, 0.62], [Vector3(0, 0, 0.35), 0.90, 0.92, 0.74], [Vector3(0, 0, -0.35), 0.98, 1.00, 0.78], [Vector3(0, 0, -0.60), 0.84, 0.86, 0.70]], 16, func(u: float, w: float) -> float: return (0.95 - 0.25 * w if u > 0.5 else 0.60) + (0.16 if fposmod(u * 16.0, 2.0) < 1.0 else 0.0), 2)
	for s: float in [-1.0, 0.0, 1.0]:
		for q in 2:
			var a := s * 0.52
			var z := 0.45 - q * 0.62
			b.folha(Vector3(sin(a) * 0.86, cos(a) * 0.90, z - 0.30), Vector3(sin(a) * 1.10, cos(a) * 1.16, z + 0.52), 0.32, Vector3(sin(a), cos(a), 0), 0.78 + 0.1 * q, 0.10, 0.4)
	b.pano(5, 5, func(u: float, w: float) -> Vector3: return Vector3((u - 0.5) * 0.10 * (1.0 - w), 0.86 + w * (1.15 - 0.4 * absf(u - 0.5)), -0.42 + w * 0.95 + (u - 0.5) * 0.9 * (1.0 - w * 0.85)), func(_u: float, w: float) -> float: return 0.7 + 0.5 * w, true, Callable(), false)
	for s: float in [-1.0, 1.0]:
		b.espigao(Vector3(s * 0.88, 0.05, -0.1), Vector3(s * 1.42, -0.10, 0.62), 0.12, 1.1)
	return b.coze(0.65, 0.7)


func leviata_cauda() -> ArrayMesh:
	var b := Barro.new()
	b.casco([[Vector3(0, 0, -0.6), 0.84, 0.86, 0.70], [Vector3(0, 0, 0.6), 0.58, 0.60, 0.48], [Vector3(0, 0, 1.8), 0.30, 0.32, 0.26], [Vector3(0, 0, 2.8), 0.10, 0.12, 0.10]], 12, 0.72, 3)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			b.folha(Vector3(s * 0.05, 0, 2.2 + k * 0.10), Vector3(s * (2.3 - k * 0.42), 0.10, 3.3 + k * 0.34), 0.34, Vector3.UP, 0.95 - k * 0.08, 0.0, 0.5)
	for k in 4:
		b.espigao(Vector3(0, 0.55 - k * 0.12, 0.1 + k * 0.6), Vector3(0, 1.25 - k * 0.20, 0.7 + k * 0.6), 0.10, 1.0)
	return b.coze(0.6, 0.7)


# ---------- Corvo ----------

func corvo() -> ArrayMesh:
	var b := Barro.new()
	b.casco([[Vector3(0, -0.02, 1.15), 0.06, 0.05, 0.05], [Vector3(0, 0, 0.55), 0.34, 0.26, 0.26], [Vector3(0, 0.02, -0.15), 0.46, 0.36, 0.44], [Vector3(0, 0.14, -0.75), 0.34, 0.32, 0.40], [Vector3(0, 0.30, -1.15), 0.24, 0.24, 0.26], [Vector3(0, 0.34, -1.48), 0.23, 0.24, 0.22], [Vector3(0, 0.30, -1.74), 0.10, 0.12, 0.12]], 12, 0.7, 4)
	# bico em gancho, aberto
	b.tubo([Vector3(0, 0.36, -1.62), Vector3(0, 0.38, -1.95), Vector3(0, 0.27, -2.25), Vector3(0, 0.10, -2.32)], [0.13, 0.11, 0.06, 0.005], 7, 1.15)
	b.tubo([Vector3(0, 0.24, -1.60), Vector3(0, 0.14, -1.90), Vector3(0, 0.05, -2.10)], [0.09, 0.06, 0.005], 6, 1.0)
	for s: float in [-1.0, 1.0]:
		b.casco([[Vector3(s * 0.19, 0.42, -1.46), 0.01, 0.01, 0.01], [Vector3(s * 0.20, 0.42, -1.54), 0.055, 0.055, 0.055], [Vector3(s * 0.17, 0.42, -1.62), 0.01, 0.01, 0.01]], 6, ACESO, 2)
		# garras para a frente
		b.tubo([Vector3(s * 0.20, -0.30, 0.05), Vector3(s * 0.26, -0.72, -0.10), Vector3(s * 0.26, -0.92, -0.42)], [0.13, 0.08, 0.05], 6, 0.6)
		for k in 3:
			b.tubo([Vector3(s * 0.26, -0.92, -0.42), Vector3(s * 0.26 + (k - 1) * 0.13, -0.98, -0.66), Vector3(s * 0.26 + (k - 1) * 0.16, -1.16, -0.80)], [0.05, 0.045, 0.004], 5, 1.1)
	# penas eriçadas no pescoço e leque da cauda
	for k in 14:
		var a := (k % 7 - 3) * 0.42
		var z := -1.05 + (k / 7) * 0.32
		b.folha(Vector3(sin(a) * 0.22, 0.26 + cos(a) * 0.20, z), Vector3(sin(a) * 0.46, 0.24 + cos(a) * 0.42, z + 0.52), 0.11, Vector3(sin(a), cos(a), 0), 0.75, 0.04, 0.3, 3)
	for k in 9:
		var a := (k - 4) * 0.13
		b.folha(Vector3(sin(a) * 0.12, 0.02, 0.75), Vector3(sin(a) * 1.5, -0.10 - absf(a) * 0.2, 0.75 + cos(a) * 1.55), 0.15, Vector3.UP, func(_u: float, w: float) -> float: return 0.45 + 0.45 * w, 0.0, 0.7)
	return b.coze(0.7, 0.5)


## Asa direita, para +X, com a frente em -Z: braço, dez remiges como dedos, secundárias e coberturas. 3,6 m.
func corvo_asa() -> ArrayMesh:
	var b := Barro.new()
	var ombro := Vector3(0.15, 0.05, -0.15)
	var punho := Vector3(1.75, 0.22, -0.55)
	b.tubo([ombro, Vector3(0.95, 0.26, -0.10), punho, Vector3(2.25, 0.18, -0.40)], [0.17, 0.12, 0.09, 0.03], 7, 0.8)
	var claro := func(_u: float, w: float) -> float: return 0.40 + 0.55 * w
	for k in 10: # primárias: abrem do rumo da asa para trás
		var q := k / 9.0
		var a := lerpf(-0.08, 1.15, q)
		var o := punho.lerp(Vector3(2.15, 0.17, -0.40), 1.0 - q)
		b.folha(o, o + Vector3(cos(a), -0.05 - 0.05 * (1.0 - q), sin(a)) * lerpf(2.0, 1.55, q), 0.155, Vector3(0.1, 1, 0), claro, 0.10, 0.78, 6)
	for k in 11: # secundárias
		var q := k / 10.0
		var o := punho.lerp(ombro + Vector3(0, 0.02, 0.1), q)
		var a := lerpf(1.22, 1.72, q)
		b.folha(o, o + Vector3(cos(a), -0.06, sin(a)) * lerpf(1.48, 1.02, q), 0.17, Vector3.UP, claro, 0.05, 0.6)
	for linha in 2:
		for k in 13:
			var q := k / 12.0
			var o := Vector3(2.15, 0.23, -0.44).lerp(ombro + Vector3(0, 0.10, 0), q) + Vector3(0, 0.05 + 0.03 * linha, 0)
			var a := lerpf(0.75, 1.65, q)
			b.folha(o, o + Vector3(cos(a), -0.04, sin(a)) * (0.80 - 0.32 * linha), 0.14, Vector3.UP, 0.62 + 0.18 * linha, 0.03, 0.4, 3)
	return b.coze(0.55, 0.5)


## A outra asa: espelho, com as faces viradas outra vez para fora.
func corvo_asa_e() -> ArrayMesh:
	var a := corvo_asa().surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in v.size():
		v[i].x = -v[i].x
		n[i].x = -n[i].x
	for k in range(0, ind.size(), 3):
		var q := ind[k]
		ind[k] = ind[k + 1]
		ind[k + 1] = q
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = a[Mesh.ARRAY_TEX_UV]
	arr[Mesh.ARRAY_INDEX] = ind
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Andorinha de brasa: o corpo de um tiro. Asas em V, cauda em forquilha, 0,7 m.
func andorinha() -> ArrayMesh:
	var b := Barro.new()
	b.casco([[Vector3(0, 0, 0.26), 0.015, 0.015, 0.015], [Vector3(0, 0, 0.0), 0.06, 0.05, 0.05], [Vector3(0, 0.01, -0.16), 0.055, 0.05, 0.05], [Vector3(0, 0, -0.30), 0.004, 0.004, 0.004]], 7, 1.0, 2)
	for s: float in [-1.0, 1.0]:
		b.pano(6, 2, func(u: float, w: float) -> Vector3:
			var corda := lerpf(0.17, 0.0, pow(u, 1.4))
			return Vector3(s * (0.03 + u * 0.52), 0.17 * sin(u * 1.9), -0.10 + 0.34 * u * u - 0.10 * sin(u * PI) + (w - 0.3) * corda), 1.0, true, Callable(), false)
		b.folha(Vector3(0, 0, 0.18), Vector3(s * 0.13, 0.02, 0.50), 0.035, Vector3.UP, 1.0, 0.0, 0.3, 3)
	return b.coze(0.0)


# ---------- Ferro ----------

## Manopla de gigante: sai do chão, de palma para -X, que é para onde varre. 5,4 m.
func manopla() -> ArrayMesh:
	var b := Barro.new()
	var faixa := func(u: float, w: float) -> float: return 0.80 + 0.14 * Barro.acaso(Vector3(floorf(u * 8.0), floorf(w * 7.0), 3)) - (0.25 if w < 0.05 else 0.0)
	b.x = Transform3D(Basis.from_scale(Vector3(0.88, 1, 1.12)), Vector3.ZERO)
	b.torno([Vector2(0.62, -1.4), Vector2(0.66, 0.0), Vector2(0.80, 1.0), Vector2(0.96, 1.85), Vector2(1.10, 2.05), Vector2(1.10, 2.18), Vector2(0.92, 2.18), Vector2(0.60, 1.9)], 10, faixa, false)
	for y: float in [0.15, 0.75, 1.35]:
		var r := 0.70 + 0.17 * y
		b.torno([Vector2(r, y - 0.10), Vector2(r + 0.09, y - 0.07), Vector2(r + 0.09, y + 0.07), Vector2(r, y + 0.10)], 10, 0.55, false)
	b.torno([Vector2(0.52, 1.8), Vector2(0.55, 2.35), Vector2(0.50, 2.75)], 10, 0.45, false)
	b.x = Transform3D.IDENTITY
	for k in 5: # espigões do canhão, do lado de fora
		b.espigao(Vector3(0.86, 0.45 + k * 0.32, (k % 2 - 0.5) * 0.5), Vector3(1.42, 0.62 + k * 0.32, (k % 2 - 0.5) * 0.7), 0.13, 1.1)
	# palma e costas da mão, em chapas
	b.bloco(Vector3(0, 3.20, 0), Vector3(0.30, 0.62, 0.66), 0.62, Basis.IDENTITY, Vector2(0.92, 1.14))
	for k in 3:
		b.bloco(Vector3(0.30, 2.82 + k * 0.38, 0), Vector3(0.13, 0.24, 0.62 + 0.06 * k), 0.92 - 0.10 * (k % 2), Basis(Vector3.BACK, 0.10), Vector2(0.8, 0.94))
	b.bloco(Vector3(-0.28, 3.10, 0.05), Vector3(0.05, 0.34, 0.40), 0.35)
	var dedo := func(raiz: Vector3, base: Basis, larg: float, compr: Array, dobra: Array) -> void:
		var o := raiz
		var g := base
		for k in 3:
			g = g * Basis(Vector3.BACK, dobra[k])
			var m: float = compr[k] * 0.5
			b.bloco(o + g.y * m, Vector3(larg * (0.92 - 0.10 * k), m, larg * (1.0 - 0.10 * k)), 0.70, g, Vector2(0.86, 0.86))
			b.bloco(o + g.y * m * 0.85 + g.x * larg * 0.72, Vector3(larg * 0.42, m * 0.88, larg * 0.92), 0.98, g, Vector2(0.55, 0.78)) # chapa
			b.torno([Vector2(0.0, -larg * 0.95), Vector2(larg * 0.8, -larg * 0.6), Vector2(larg * 1.02, 0.0), Vector2(larg * 0.8, larg * 0.6), Vector2(0.0, larg * 0.95)], 7, 0.5, false, o)
			o += g.y * compr[k]
		b.espigao(o - g.y * 0.06, o + g.y * 0.30 - g.x * 0.12, larg * 0.62, 1.15)
	for k in 4:
		var z := (k - 1.5) * 0.40
		dedo.call(Vector3(0.02, 3.86 - 0.05 * absf(k - 1.4), z), Basis(Vector3.RIGHT, (k - 1.5) * 0.10), 0.185, [[0.62, 0.52, 0.38], [0.70, 0.58, 0.42], [0.68, 0.56, 0.42], [0.54, 0.44, 0.34]][k], [0.10, 0.34, 0.42])
		b.espigao(Vector3(0.30, 3.88, z), Vector3(0.82, 4.08, z), 0.13, 1.2)
	dedo.call(Vector3(-0.12, 2.95, -0.72), Basis(Vector3.RIGHT, -0.85) * Basis(Vector3.UP, 0.5), 0.20, [0.55, 0.48, 0.36], [0.35, 0.25, 0.30])
	return b.coze(0.8, 0.8)


## Cadafalso: dois postes com calha, travessa, escoras e estrado. O golpe cai no pivô.
func cadafalso() -> ArrayMesh:
	var b := Barro.new()
	for s: float in [-1.0, 1.0]:
		for k in 4: # poste em troços, para a madeira não ser lisa
			b.bloco(Vector3(s * 1.42, 0.78 + k * 1.45, 0), Vector3(0.20 - 0.01 * k, 0.70, 0.22 - 0.01 * k), 0.92 + 0.14 * (k % 2), Basis.IDENTITY, Vector2.ONE, 0.025)
		b.bloco(Vector3(s * 1.20, 3.1, 0), Vector3(0.05, 2.9, 0.10), 0.38)
		b.bloco(Vector3(s * 1.42, 0.10, 0), Vector3(0.30, 0.20, 1.25), 0.66, Basis.IDENTITY, Vector2(0.9, 0.96), 0.03)
		for f: float in [-1.0, 1.0]:
			b.bloco(Vector3(s * 1.42, 0.95, f * 0.62), Vector3(0.10, 1.02, 0.10), 0.85, Basis(Vector3.RIGHT, -f * 0.58))
		for y: float in [1.45, 2.9, 4.35]:
			b.bloco(Vector3(s * 1.42, y, 0), Vector3(0.24, 0.09, 0.26), 0.42)
		b.espigao(Vector3(s * 1.42, 6.45, 0), Vector3(s * 1.52, 7.35, 0), 0.20, 1.1, 4)
		b.espigao(Vector3(s * 1.95, 6.25, 0), Vector3(s * 2.55, 6.75, 0), 0.16, 1.1, 4)
	b.bloco(Vector3(0, 6.22, 0), Vector3(2.0, 0.26, 0.30), 0.90, Basis.IDENTITY, Vector2(0.96, 0.8), 0.03)
	b.bloco(Vector3(0, 5.78, 0), Vector3(1.40, 0.10, 0.16), 0.5)
	# roldana e corda pelo lado
	b.x = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 6.72, 0))
	b.torno([Vector2(0.0, -0.09), Vector2(0.34, -0.09), Vector2(0.28, 0.0), Vector2(0.34, 0.09), Vector2(0.0, 0.09)], 12, 0.6, false)
	b.x = Transform3D.IDENTITY
	b.tubo([Vector3(0.32, 6.72, 0.0), Vector3(1.0, 5.4, 0.45), Vector3(1.62, 1.6, 0.40)], [0.04, 0.04, 0.04], 4, 0.45)
	return b.coze(0.5, 0.8)


## A folha do cadafalso, em viés, com o peso por cima. O pivô é o meio do gume.
func lamina() -> ArrayMesh:
	var b := Barro.new()
	var p := PackedVector3Array()
	var t := PackedFloat32Array()
	# gume em viés: de baixo à esquerda para cima à direita, em cunha
	for q: Array in [[-1.18, -0.42, 0.0, 1.35], [1.18, 0.42, 0.0, 1.35], [1.18, 0.78, 0.07, 0.95], [-1.18, -0.06, 0.07, 0.95], [1.18, 1.75, 0.09, 0.62], [-1.18, 1.75, 0.09, 0.62]]:
		for s: float in [-1.0, 1.0]:
			p.append(Vector3(q[0], q[1], q[2] * s))
			t.append(q[3])
	b._mete(p, t, PackedInt32Array([1, 5, 3, 1, 7, 5, 7, 9, 5, 7, 11, 9, 0, 2, 4, 0, 4, 6, 6, 4, 8, 6, 8, 10, 0, 6, 1, 1, 6, 7, 6, 10, 7, 7, 10, 11, 2, 3, 4, 4, 3, 5, 4, 5, 8, 8, 5, 9, 8, 9, 10, 10, 9, 11]), false)
	b.bloco(Vector3(0, 1.98, 0), Vector3(1.22, 0.30, 0.24), 0.55, Basis.IDENTITY, Vector2(0.9, 0.8))
	for k in 5:
		for s: float in [-1.0, 1.0]:
			b.torno([Vector2(0.0, -0.06), Vector2(0.075, -0.03), Vector2(0.075, 0.03), Vector2(0.0, 0.06)], 6, 1.1, false, Vector3((k - 2) * 0.46, 1.98, s * 0.24))
	b.tubo([Vector3(-0.22, 2.2, 0), Vector3(-0.16, 2.62, 0), Vector3(0.16, 2.62, 0), Vector3(0.22, 2.2, 0)], [0.06, 0.06, 0.06, 0.06], 6, 0.7)
	b.tubo([Vector3(0, 2.6, 0), Vector3(0, 6.2, 0)], [0.035, 0.035], 4, 0.4)
	return b.coze(0.5, 0.6)


## Pêndulo de relógio com folha de machado. O pivô é o eixo, lá em cima; a folha está a 10 m.
func pendulo() -> ArrayMesh:
	var b := Barro.new()
	b.tubo([Vector3(0, 0.3, 0), Vector3(0, -4.0, 0), Vector3(0, -8.4, 0)], [0.10, 0.12, 0.17], 7, 0.75, 3)
	for y: float in [-2.2, -4.4, -6.3, -7.6]:
		b.torno([Vector2(0.12, -0.20), Vector2(0.24, -0.06), Vector2(0.24, 0.06), Vector2(0.12, 0.20)], 8, 1.0, false, Vector3(0, y, 0))
	# mostrador, virado para os dois lados
	b.x = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -8.55, 0))
	b.torno([Vector2(0.0, -0.20), Vector2(0.62, -0.20), Vector2(0.78, -0.13), Vector2(0.78, 0.13), Vector2(0.62, 0.20), Vector2(0.0, 0.20)], 18, func(_u: float, w: float) -> float: return 1.05 if absf(w - 0.5) < 0.25 else 0.55, false)
	for s: float in [-1.0, 1.0]:
		for k in 12:
			var a := TAU * k / 12.0
			b.bloco(Vector3(cos(a) * 0.50, s * 0.21, sin(a) * 0.50), Vector3(0.09, 0.03, 0.025), 1.2, Basis(Vector3.UP, -a))
		b.bloco(Vector3(0.12, s * 0.23, 0.10), Vector3(0.24, 0.02, 0.03), ACESO, Basis(Vector3.UP, -0.7))
		b.bloco(Vector3(-0.05, s * 0.23, -0.18), Vector3(0.03, 0.02, 0.20), ACESO)
	b.x = Transform3D.IDENTITY
	# a folha: meia-lua de gume para baixo e pontas arrebitadas
	for s: float in [-1.0, 1.0]:
		b.pano(28, 3, func(u: float, w: float) -> Vector3:
			var a := (u - 0.5) * 2.75
			var fora := Vector3(sin(a) * 2.35, -8.15 - cos(a) * 2.35, 0)
			var dentro := Vector3(sin(a) * 1.62, -7.72 - cos(a) * 1.45, 0)
			var q: float = [0.0, 0.18, 0.6, 1.0][roundi(w * 3.0)]
			var g: float = [0.0, 0.05, 0.10, 0.12][roundi(w * 3.0)] * (1.0 - pow(absf(u * 2.0 - 1.0), 3.0))
			return fora.lerp(dentro, q) + Vector3(0, 0, s * g), func(u: float, w: float) -> float: return 1.35 if w < 0.4 else 0.62 + 0.18 * (roundi(u * 28.0) % 2), false, Callable(), false)
	for s: float in [-1.0, 1.0]:
		b.tubo([Vector3(s * 0.5, -8.9, 0), Vector3(s * 0.85, -9.35, 0), Vector3(s * 0.62, -9.75, 0)], [0.10, 0.12, 0.08], 6, 0.85)
		b.tubo([Vector3(0, -8.0, 0), Vector3(s * 0.75, -7.75, 0), Vector3(s * 1.25, -8.05, 0), Vector3(s * 1.5, -8.6, 0)], [0.10, 0.09, 0.07, 0.03], 6, 0.9)
	return b.coze(0.6, 0.8)


## Âncora de navio velho, 2,9 m: braços abertos em X, crava-se em y = 0 e puxa-se pelo anel do topo.
func ancora() -> ArrayMesh:
	var b := Barro.new()
	b.bloco(Vector3(0, 1.38, 0), Vector3(0.17, 1.22, 0.15), 0.72, Basis.IDENTITY, Vector2(0.68, 0.68))
	b.bloco(Vector3(0, 2.16, 0), Vector3(0.80, 0.12, 0.13), 0.55, Basis(Vector3.BACK, 0.05)) # cepo de madeira
	for s: float in [-1.0, 1.0]:
		b.bloco(Vector3(s * 0.62, 2.16 + s * 0.03, 0), Vector3(0.06, 0.16, 0.17), 1.0, Basis(Vector3.BACK, 0.05))
		b.tubo([Vector3(0, 0.10, 0), Vector3(s * 0.52, 0.16, 0), Vector3(s * 0.96, 0.52, 0), Vector3(s * 1.20, 1.06, 0)], [0.23, 0.21, 0.17, 0.05], 7, func(_u: float, w: float) -> float: return 0.62 + 0.5 * w, 4, false)
		# unha larga, virada para dentro
		var pe := Vector3(s * 0.98, 0.56, 0)
		var bico := Vector3(s * 1.22, 1.24, 0)
		b.folha(pe - (bico - pe) * 0.25, bico, 0.34, Vector3(-s, 0.35, 0).normalized(), 1.12, 0.0, 0.12, 5)
		b.folha(pe - (bico - pe) * 0.25 + Vector3(s * 0.05, 0, 0), bico + Vector3(s * 0.04, 0, 0), 0.32, Vector3(s, -0.35, 0).normalized(), 0.5, 0.0, 0.12, 5)
	b.bloco(Vector3(0, 0.08, 0), Vector3(0.24, 0.26, 0.22), 0.9, Basis(Vector3.BACK, PI * 0.25))
	var p := []
	var r := []
	for k in 13:
		var a := TAU * k / 12.0
		p.append(Vector3(sin(a) * 0.24, 2.76 + cos(a) * 0.24, 0))
		r.append(0.06)
	b.tubo(p, r, 6, 1.1, 1)
	for k in 11: # cracas e algas
		var q := Vector3(Barro.acaso(Vector3(k, 1, 0)) * 0.10, 0.45 + 0.17 * k, 0.17 * (1.0 if k % 2 == 0 else -1.0))
		b.bloco(q, Vector3.ONE * (0.05 + 0.035 * absf(Barro.acaso(Vector3(k, 2, 0)))), 1.2, Basis(Vector3(1, 1, 0).normalized(), k * 1.3), Vector2(0.4, 0.4))
	for k in 6:
		var x := [-0.66, -0.42, -0.24, 0.30, 0.48, 0.70][k] as float
		b.folha(Vector3(x, 2.10, 0.10), Vector3(x + 0.08 * (k % 3 - 1), 1.45 - 0.16 * (k % 3), 0.16), 0.07, Vector3.BACK, 0.34, 0.04, 0.4, 4)
	return b.coze(0.6, 0.5)


## Molho de lâminas de gelo que rompe o chão, 2 m, a cair para -Z.
func gelo() -> ArrayMesh:
	var b := Barro.new()
	for q: Array in [[0.0, 0.0, 2.0, 0.27, -0.30, 0.05], [-0.30, 0.10, 1.35, 0.20, -0.16, -0.42], [0.32, 0.04, 1.50, 0.21, -0.22, 0.40], [0.10, 0.32, 0.95, 0.17, 0.22, 0.16], [-0.16, -0.30, 0.85, 0.16, -0.62, -0.20], [0.44, -0.24, 0.62, 0.13, -0.5, 0.75], [-0.50, -0.12, 0.60, 0.12, -0.3, -0.85]]:
		var pe := Vector3(q[0], -0.15, q[1])
		var d := Vector3(sin(q[5]), 1.0, sin(q[4])).normalized()
		var e := d.cross(Vector3.BACK).normalized()
		var g := d.cross(e)
		var h: float = q[2]
		var r: float = q[3]
		b.pano(5, 3, func(u: float, w: float) -> Vector3:
			var k := roundi(w * 3.0)
			var a: float = u * TAU + q[0] * 5.0
			var raio: float = r * [0.80, 1.0, 0.72, 0.0][k] * (1.0 + 0.22 * sin(a * 2.0 + 1.0))
			return pe + d * h * [0.0, 0.30, 0.66, 1.0][k] + (e * cos(a) + g * sin(a) * 0.62) * raio,
			func(u: float, w: float) -> float: return 0.30 + 0.72 * w + (0.34 if roundi(u * 5.0) % 2 == 0 else 0.0), false)
	return b.coze(0.55, 0.6)


## Vagalhão a rebentar para -Z: 7,4 m de largura, 3,3 de alto. As costas são sulcos de água; a crista abre-se em garras de espuma.
func vagalhao() -> ArrayMesh:
	var b := Barro.new()
	var alto := func(u: float) -> float:
		var e := 1.0 - pow(absf(u * 2.0 - 1.0), 3.2)
		return maxf(e, 0.0) * (2.45 + 0.42 * sin(u * 11.0 + 0.8) + 0.24 * sin(u * 23.0)) + 0.06
	var perfil: Array[Vector2] = [Vector2(2.9, 0.0), Vector2(2.1, 0.13), Vector2(1.35, 0.36), Vector2(0.72, 0.66), Vector2(0.18, 0.90), Vector2(-0.42, 1.0), Vector2(-1.02, 0.93), Vector2(-1.36, 0.72), Vector2(-1.18, 0.60), Vector2(-0.72, 0.52), Vector2(-0.38, 0.30), Vector2(-0.46, 0.0)]
	var m := perfil.size() - 1
	b.pano(56, m * 2, func(u: float, w: float) -> Vector3:
		var k := w * m
		var i := mini(int(k), m - 1)
		var q := perfil[i].cubic_interpolate(perfil[i + 1], perfil[maxi(i - 1, 0)], perfil[mini(i + 2, m)], k - i)
		var h: float = alto.call(u)
		var x := (u * 2.0 - 1.0) * 3.7
		var sulco := 0.13 * sin(x * 5.2 + q.x * 0.9 + sin(x * 1.7) * 1.4) * smoothstep(0.02, 0.35, q.y) * (1.0 - smoothstep(0.45, 0.6, w))
		return Vector3(x * (1.0 - 0.06 * q.y), maxf(q.y * h + sulco, 0.0), q.x * (0.35 + 0.65 * h / 2.6) + absf(u * 2.0 - 1.0) * 0.9),
		func(u: float, w: float) -> float:
			var x := (u * 2.0 - 1.0) * 3.7
			var risca := smoothstep(0.35, 0.95, sin(x * 5.2 + sin(x * 1.7) * 1.4 + 0.6))
			var q := 0.26 + 0.55 * smoothstep(0.05, 0.42, w) + 0.22 * risca * smoothstep(0.08, 0.3, w)
			if w > 0.36 + 0.05 * sin(x * 3.1) and w < 0.70:
				q = 1.38
			return q if w < 0.70 else 0.50)
	for k in 17: # garras de espuma
		var u := 0.075 + 0.85 * k / 16.0
		var h: float = alto.call(u)
		var x := (u * 2.0 - 1.0) * 3.5
		var c := 0.62 + 0.38 * absf(Barro.acaso(Vector3(k, 3, 1)))
		var z := -0.45 * h / 2.6 + absf(u * 2.0 - 1.0) * 0.9
		var l := signf(x) * 0.12 * (k % 3)
		b.tubo([Vector3(x, h * 0.90, z + 0.45), Vector3(x + l, h + 0.34 * c, z - 0.02), Vector3(x + l * 2.0, h + 0.42 * c, z - 0.60 * c), Vector3(x + l * 2.6, h + 0.02, z - 1.02 * c), Vector3(x + l * 2.8, h - 0.30, z - 0.92 * c)], [0.30, 0.25 * c, 0.19 * c, 0.11, 0.01], 6, 1.4, 2)
	for k in 26: # gotas soltas por cima
		var u := 0.06 + 0.88 * absf(Barro.acaso(Vector3(k, 7, 2)))
		var h: float = alto.call(u)
		var r := 0.05 + 0.08 * absf(Barro.acaso(Vector3(k, 9, 4)))
		var o := Vector3((u * 2.0 - 1.0) * 3.6, h + 0.45 + 0.55 * absf(Barro.acaso(Vector3(k, 5, 3))), -0.4 + 0.8 * Barro.acaso(Vector3(k, 6, 5)) + absf(u * 2.0 - 1.0) * 0.9)
		b.torno([Vector2(0.001, -r), Vector2(r * 0.9, 0), Vector2(0.001, r * 1.5)], 5, 1.4, true, o)
	return b.coze(0.45, 0.5)


## Elo de corrente ao longo de Z, 0,5 m.
func elo() -> ArrayMesh:
	var b := Barro.new()
	b.x = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	var p := []
	var r := []
	for k in 13:
		var a := TAU * k / 12.0
		p.append(Vector3(sin(a) * 0.17, cos(a) * 0.17 + signf(snappedf(cos(a), 0.01)) * 0.11, 0))
		r.append(0.055)
	b.tubo(p, r, 6, 0.9, 1)
	return b.coze(0.4, 0.2, 10)


# ---------- Pedra e luz ----------

func farol() -> ArrayMesh:
	var b := Barro.new()
	var listra := func(u: float, w: float) -> float:
		return (1.0 if int(floorf(w * 15.0 + 0.01)) / 2 % 2 == 0 else 0.42) + 0.10 * Barro.acaso(Vector3(floorf(u * 14.0), floorf(w * 15.0), 5))
	b.pano(14, 15, func(u: float, w: float) -> Vector3:
		var r := lerpf(1.36, 0.86, pow(w, 0.7))
		return Vector3(cos(u * TAU) * r, -0.4 + w * 6.0, sin(u * TAU) * r), listra, false)
	b.torno([Vector2(1.9, -1.2), Vector2(1.72, 0.10), Vector2(1.45, 0.42), Vector2(1.30, 0.42)], 14, 0.60, false)
	# varanda, guarda, casa da luz e telhado
	b.torno([Vector2(0.86, 5.15), Vector2(1.18, 5.48), Vector2(1.38, 5.56), Vector2(1.38, 5.72), Vector2(0.55, 5.72)], 14, 0.82, false)
	for k in 14:
		var a := TAU * k / 14.0
		b.bloco(Vector3(cos(a) * 1.27, 5.95, sin(a) * 1.27), Vector3(0.035, 0.24, 0.035), 0.5)
	b.pano(28, 4, func(u: float, w: float) -> Vector3:
		var a := u * TAU
		return Vector3(cos(a) * (1.27 + 0.045 * cos(w * TAU)), 6.20 + 0.045 * sin(w * TAU), sin(a) * (1.27 + 0.045 * cos(w * TAU))), 0.6, true, Callable(), false)
	for k in 7:
		var a := TAU * k / 7.0
		b.bloco(Vector3(cos(a) * 0.68, 6.25, sin(a) * 0.68), Vector3(0.055, 0.58, 0.055), 0.45, Basis(Vector3.UP, -a))
	b.torno([Vector2(0.60, 5.72), Vector2(0.60, 5.90), Vector2(0.0, 5.90)], 12, ACESO, false)
	b.torno([Vector2(0.70, 6.80), Vector2(1.02, 6.76), Vector2(0.92, 6.92), Vector2(0.40, 7.55), Vector2(0.12, 7.95), Vector2(0.0, 8.0)], 12, 0.78, false)
	b.espigao(Vector3(0, 7.85, 0), Vector3(0, 8.85, 0), 0.07, 1.1)
	b.bloco(Vector3(0, 8.35, 0), Vector3(0.24, 0.03, 0.03), 1.0)
	# porta e janelas acesas
	for q: Array in [[0.0, 0.95, 0.30, 0.55], [2.2, 2.35, 0.12, 0.24], [4.1, 3.45, 0.12, 0.24], [0.35, 4.35, 0.12, 0.24], [5.4, 1.75, 0.12, 0.24]]:
		var g := Basis(Vector3.UP, q[0])
		var w := (float(q[1]) + 0.4) / 6.0
		var r := lerpf(1.36, 0.86, pow(w, 0.7))
		b.bloco(g * Vector3(0, q[1], r - 0.03), Vector3(q[2] + 0.07, float(q[3]) + 0.08, 0.10), 0.62, g, Vector2(0.7, 1))
		b.bloco(g * Vector3(0, q[1], r + 0.05), Vector3(q[2], q[3], 0.05), ACESO, g, Vector2(0.55, 1))
	# rochedo
	for k in 11:
		var a := TAU * k / 11.0 + 0.2
		var s := 0.45 + 0.28 * Barro.acaso(Vector3(k, 4, 1))
		b.bloco(Vector3(cos(a) * 1.95, 0.0, sin(a) * 1.95), Vector3(0.62, 0.55 + s, 0.55), 0.48 + 0.08 * (k % 3), Basis.from_euler(Vector3(0.25 * Barro.acaso(Vector3(k, 1, 1)), -a, 0.3)), Vector2(0.45, 0.5), 0.12)
	return b.coze(0.7, 1.3)


## Feixe de luz: nasce no pivô e abre para -Z, 1 m de comprido. UV.y corre do princípio ao fim.
func feixe() -> ArrayMesh:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ind := PackedInt32Array()
	for j in 9:
		for i in 17:
			var w := j / 8.0
			var a := TAU * i / 16.0
			p.append(Vector3(cos(a) * lerpf(0.05, 0.5, w), sin(a) * lerpf(0.05, 0.5, w), -w))
			n.append(Vector3(cos(a), sin(a), 0.4).normalized())
			uv.append(Vector2(i / 16.0, w))
	for j in 8:
		for i in 16:
			var a := j * 17 + i
			ind.append_array([a, a + 1, a + 17, a + 1, a + 18, a + 17])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ind
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Portão de catedral: arco quebrado, contrafortes e pináculos. Vão de 3,6 m, 7 m de alto.
func arco_se() -> ArrayMesh:
	var b := Barro.new()
	var vao := func(a: float, r: float) -> Vector3: # arco quebrado: dois centros
		var s := signf(a)
		var g := absf(a)
		return Vector3(s * (r - 1.8 - 1.0 + 1.0) if false else s * (cos(g) * r - 1.0), 2.4 + sin(g) * r, 0)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			b.bloco(Vector3(s * 2.12, 0.24 + k * 0.48, 0), Vector3(0.32 + 0.03 * (k % 2), 0.235, 0.42), 0.70 + 0.14 * (k % 2) + 0.06 * Barro.acaso(Vector3(k, s, 0)), Basis.IDENTITY, Vector2.ONE, 0.02)
			b.torno([Vector2(0.10, 0.0), Vector2(0.10, 0.48)], 7, 0.92, true, Vector3(s * 1.78, k * 0.48, 0.30))
		b.bloco(Vector3(s * 2.05, 2.46, 0), Vector3(0.46, 0.09, 0.52), 1.0)
		for k in 8: # aduelas
			var a := (k + 0.5) / 8.0 * 1.205
			var o: Vector3 = vao.call(s * a, 3.12)
			b.bloco(o, Vector3(0.34, 0.245, 0.42), 0.72 + 0.16 * (k % 2), Basis(Vector3.BACK, s * a), Vector2(1.0, 1.0), 0.015)
			var i: Vector3 = vao.call(s * a, 2.74)
			b.bloco(i + Vector3(0, 0, 0.30), Vector3(0.07, 0.24, 0.10), 0.98, Basis(Vector3.BACK, s * a))
		# contraforte e pináculo
		for k in 5:
			b.bloco(Vector3(s * 3.0, 0.55 + k * 1.05, 0), Vector3(0.50 - 0.045 * k, 0.47, 0.62 - 0.05 * k), 0.84 + 0.14 * (k % 2), Basis.IDENTITY, Vector2(0.97, 0.97), 0.02)
			b.bloco(Vector3(s * 3.0, 1.10 + k * 1.05, 0), Vector3(0.57 - 0.045 * k, 0.05, 0.69 - 0.05 * k), 0.95)
		b.bloco(Vector3(s * 3.0, 2.2, 0.60), Vector3(0.14, 0.62, 0.05), 0.22, Basis.IDENTITY, Vector2(0.5, 1))
		b.torno([Vector2(0.40, 5.35), Vector2(0.34, 5.6), Vector2(0.06, 7.0), Vector2(0.0, 7.1)], 4, 0.85, false, Vector3(s * 3.0, 0, 0))
		for k in 4:
			for f: float in [-1.0, 1.0]:
				var r := 0.30 - 0.055 * k
				b.espigao(Vector3(s * 3.0 + f * r, 5.7 + k * 0.32, 0), Vector3(s * 3.0 + f * (r + 0.17), 5.88 + k * 0.32, 0), 0.05, 1.05, 4)
		# empena
		for k in 7:
			var q := k / 6.0
			b.bloco(Vector3(s * lerpf(2.55, 0.12, q), lerpf(4.35, 7.05, q), 0), Vector3(0.30, 0.16, 0.34), 0.90 - 0.12 * (k % 2), Basis(Vector3.BACK, -s * 0.84))
			b.espigao(Vector3(s * lerpf(2.6, 0.2, q), lerpf(4.5, 7.15, q), 0), Vector3(s * (lerpf(2.6, 0.2, q) + 0.22), lerpf(4.5, 7.15, q) + 0.32, 0), 0.07, 1.05, 4)
	b.torno([Vector2(0.12, 7.1), Vector2(0.24, 7.35), Vector2(0.08, 7.5), Vector2(0.20, 7.75), Vector2(0.0, 8.35)], 6, 1.05, false)
	# olho de vidro aceso na empena
	b.x = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 5.72, 0))
	b.torno([Vector2(0.44, -0.30), Vector2(0.60, -0.30), Vector2(0.60, 0.30), Vector2(0.44, 0.30)], 12, 0.95, false)
	b.torno([Vector2(0.0, -0.10), Vector2(0.44, -0.10), Vector2(0.44, 0.10), Vector2(0.0, 0.10)], 12, ACESO, false)
	b.x = Transform3D.IDENTITY
	return b.coze(0.5, 0.8)


## A grade do portão: barras, cintas e pontas. Desce do arco; o pivô é a linha do chão.
func grade() -> ArrayMesh:
	var b := Barro.new()
	for k in 7:
		var x := (k - 3) * 0.52
		var topo := 2.4 + sqrt(maxf(2.8 * 2.8 - pow(absf(x) + 1.0, 2.0), 0.0))
		b.bloco(Vector3(x, topo * 0.5 + 0.18, 0), Vector3(0.065, topo * 0.5 - 0.18, 0.065), 0.72 + 0.1 * (k % 2), Basis(Vector3.UP, PI * 0.25))
		b.espigao(Vector3(x, 0.42, 0), Vector3(x, -0.12, 0), 0.13, 1.15, 4)
	for y: float in [0.75, 1.45, 2.15, 2.85, 3.55]:
		var l := 1.72 if y < 2.4 else sqrt(2.8 * 2.8 - pow(y - 2.4, 2.0)) - 1.0
		b.bloco(Vector3(0, y, 0), Vector3(l, 0.07, 0.05), 0.60)
		for k in 7:
			if absf((k - 3) * 0.52) < l:
				for s: float in [-1.0, 1.0]:
					b.bloco(Vector3((k - 3) * 0.52, y, s * 0.075), Vector3(0.055, 0.055, 0.03), 1.15, Basis(Vector3.BACK, PI * 0.25))
	return b.coze(0.4, 0.4)


## Lanterna de ferro de seis lados, 1 m com a argola. A chama é outra peça.
func lanterna() -> ArrayMesh:
	var b := Barro.new()
	b.torno([Vector2(0.0, -0.44), Vector2(0.10, -0.40), Vector2(0.30, -0.30), Vector2(0.30, -0.23), Vector2(0.0, -0.23)], 6, 0.7, false)
	b.espigao(Vector3(0, -0.40, 0), Vector3(0, -0.66, 0), 0.07, 1.0)
	b.torno([Vector2(0.0, 0.24), Vector2(0.36, 0.22), Vector2(0.33, 0.30), Vector2(0.14, 0.50), Vector2(0.06, 0.60), Vector2(0.0, 0.62)], 6, 0.85, false)
	for k in 6:
		var a := TAU * k / 6.0
		b.bloco(Vector3(cos(a) * 0.27, 0.0, sin(a) * 0.27), Vector3(0.024, 0.24, 0.024), 0.6, Basis(Vector3.UP, -a))
		b.espigao(Vector3(cos(a) * 0.32, 0.25, sin(a) * 0.32), Vector3(cos(a) * 0.46, 0.36, sin(a) * 0.46), 0.04, 1.1, 4)
	var argola := []
	for k in 13:
		argola.append(Vector3(sin(TAU * k / 12.0) * 0.12, 0.72 - cos(TAU * k / 12.0) * 0.12, 0))
	var grosso := []
	grosso.resize(13)
	grosso.fill(0.026)
	b.tubo(argola, grosso, 5, 0.95, 1)
	return b.coze(0.25, 0.3)


## Cabeça de carneiro, de testa para -Z, com os cornos enrolados. 2,2 m de largo.
func carneiro() -> ArrayMesh:
	var b := Barro.new()
	b.casco([[Vector3(0, 0.15, 1.10), 0.44, 0.50, 0.50], [Vector3(0, 0.18, 0.35), 0.52, 0.48, 0.52], [Vector3(0, 0.16, -0.25), 0.46, 0.44, 0.44], [Vector3(0, -0.10, -0.85), 0.30, 0.32, 0.30], [Vector3(0, -0.24, -1.12), 0.27, 0.22, 0.24], [Vector3(0, -0.28, -1.24), 0.08, 0.08, 0.08]], 12, 0.85, 4)
	for s: float in [-1.0, 1.0]:
		var p := [Vector3(s * 0.20, 0.30, 0.0)] # nasce dentro da testa, sobe, dá a volta por trás e acaba à frente
		var r := [0.20]
		for k in 15:
			var q := k / 14.0
			var a := 1.15 + q * 6.9
			var d := lerpf(0.66, 0.20, q)
			p.append(Vector3(s * (0.34 + 0.74 * q), 0.12 + sin(a) * d, 0.42 - cos(a) * d))
			r.append(lerpf(0.25, 0.03, pow(q, 1.2)) * (1.0 + 0.10 * (k % 2)))
		b.tubo(p, r, 8, func(_u: float, w: float) -> float: return 1.15 if roundi(w * 30.0) % 2 == 0 else 0.62, 2)
		b.casco([[Vector3(s * 0.40, 0.26, -0.30), 0.01, 0.01, 0.01], [Vector3(s * 0.43, 0.26, -0.42), 0.075, 0.07, 0.07], [Vector3(s * 0.38, 0.25, -0.56), 0.01, 0.01, 0.01]], 7, ACESO, 2)
		b.folha(Vector3(s * 0.46, 0.10, 0.10), Vector3(s * 0.92, -0.18, 0.42), 0.12, Vector3(0, 1, -0.4), 0.7, 0.05)
	for k in 30: # lã do pescoço, varrida para trás pelo vento
		var a := TAU * (k % 10) / 10.0 + 0.3 * (k / 10)
		var z := 0.30 + 0.46 * (k / 10)
		var c := 1.0 + 0.35 * Barro.acaso(Vector3(k, 4, 1))
		b.folha(Vector3(cos(a) * 0.43, 0.15 + sin(a) * 0.42, z), Vector3(cos(a) * 0.50, 0.12 + sin(a) * 0.46, z + 1.25 * c), 0.20, Vector3(cos(a), sin(a), 0), func(_u: float, w: float) -> float: return 0.95 - 0.55 * w, -0.10, 0.2, 3)
	return b.coze(0.7, 0.6)


# ---------- Bichos ----------

## Fotografa o galope de um bicho em QUADROS malhas leves; o cavalo leva cavaleiro.
func _bicho(qual: String, triangulos: int) -> void:
	var d: DadosBicho = load("res://entities/bichos/%s.res" % qual)
	var malha := d.malhas[0]
	var pos := PackedVector3Array()
	var osso := PackedInt32Array()
	var peso := PackedFloat32Array()
	var tri := PackedInt32Array()
	var junto := {}
	for s in (1 if qual == "cavalo" else malha.get_surface_count()): # a crina e o rabo do cavalo são folhas, mais abaixo
		var a := malha.surface_get_arrays(s)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bs := PackedInt32Array(Array(a[Mesh.ARRAY_BONES]))
		var ws := PackedFloat32Array(Array(a[Mesh.ARRAY_WEIGHTS]))
		var lig := PackedInt32Array()
		var por := bs.size() / vs.size()
		for i in vs.size():
			var chave := Vector3i((vs[i] * 4000.0).round())
			if not junto.has(chave):
				junto[chave] = pos.size()
				pos.append(vs[i])
				for q in 4:
					osso.append(bs[i * por + q])
					peso.append(ws[i * por + q])
			lig.append(junto[chave])
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for k in range(0, ix.size(), 3):
			var t := [lig[ix[k]], lig[ix[k + 1]], lig[ix[k + 2]]]
			if t[0] != t[1] and t[1] != t[2] and t[0] != t[2]:
				tri.append_array(t)
	# emagrece uma vez, na pose de origem: todos os quadros ficam com os mesmos vértices
	var leve := _emagrece(pos, tri, triangulos)
	# pernas um pouco mais grossas: a galope, vistas de longe, não se podem perder
	var n := _normais(pos, tri)
	for i in pos.size():
		pos[i] += n[i] * 0.028 * (1.0 - smoothstep(0.45, 0.95, pos[i].y))
	var clipe: Dictionary = d.clipes.galope
	var ossos := d.nomes.size()
	var repouso: Array[Vector3] = []
	for i in ossos:
		repouso.append(d.posicoes[i] + (repouso[d.pais[i]] if d.pais[i] >= 0 else Vector3.ZERO))
	for f in QUADROS:
		var k := int(float(f) / QUADROS * int(clipe.n))
		var g: Array[Transform3D] = []
		for i in ossos:
			var o: Vector3 = clipe.pos[k] if i == 0 else d.posicoes[i]
			var m := Transform3D(Basis(_quat(clipe.rot[k * ossos + i])), o)
			g.append(g[d.pais[i]] * m if d.pais[i] >= 0 else m)
		var feito := PackedVector3Array()
		feito.resize(pos.size())
		for i in pos.size():
			var p := Vector3.ZERO
			for q in 4:
				var w := peso[i * 4 + q]
				if w > 0.0:
					p += (g[osso[i * 4 + q]] * (pos[i] - repouso[osso[i * 4 + q]])) * w
			feito[i] = p
		# só os vértices usados
		var novo := {}
		var vf := PackedVector3Array()
		var tf := PackedFloat32Array()
		var fi := PackedInt32Array()
		for i in leve:
			if not novo.has(i):
				novo[i] = vf.size()
				vf.append(feito[i])
				tf.append(0.72 + 0.30 * smoothstep(0.5, 1.7, pos[i].y))
			fi.append(novo[i])
		var b := Barro.new()
		b.x = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) # a frente passa a -Z
		b.junta(vf, tf, fi)
		if qual == "cavalo":
			var sela := g[0] * (d.assento - repouso[0])
			_crina(b, g)
			_cavaleiro(b, Vector3(sela.x, sela.y - 0.12, sela.z), f / float(QUADROS))
		_grava("%s_%d" % [qual, f], b.coze(0.6, 0.5, 12))


## Menos triângulos sem abrir buracos: a redução que o motor usa para as malhas de longe.
static func _emagrece(p: PackedVector3Array, tri: PackedInt32Array, alvo: int) -> PackedInt32Array:
	var melhor := tri
	for volta in 3: # cada volta parte do que a anterior deixou
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_NORMAL] = _normais(p, melhor)
		a[Mesh.ARRAY_INDEX] = melhor
		var m := ImporterMesh.new()
		m.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		m.generate_lods(180.0, 180.0, [])
		for k in m.get_surface_lod_count(0):
			var l := m.get_surface_lod_indices(0, k)
			if absi(l.size() / 3 - alvo) < absi(melhor.size() / 3 - alvo):
				melhor = l
		if melhor.size() / 3 < alvo * 1.4:
			break
	return melhor


static func _normais(p: PackedVector3Array, tri: PackedInt32Array) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(p.size())
	for k in range(0, tri.size(), 3):
		var c := (p[tri[k + 2]] - p[tri[k]]).cross(p[tri[k + 1]] - p[tri[k]])
		for q in 3:
			n[tri[k + q]] += c
	for i in n.size():
		n[i] = n[i].normalized() if n[i].length_squared() > 0.0 else Vector3.UP
	return n


## Crina e rabo em madeixas largas, presos aos ossos fr0 a fr5 e rabo0 a rabo3.
func _crina(b: RefCounted, g: Array[Transform3D]) -> void:
	for k in 6:
		var o := g[25 + 2 * k].origin
		for s: float in [-1.0, 1.0]:
			b.folha(o + Vector3(s * 0.02, -0.06, 0.03), o + Vector3(s * (0.13 + 0.03 * (k % 2)), 0.10 - 0.02 * k, -0.42 - 0.05 * (k % 3)), 0.075, Vector3(s, 0.6, 0), 0.62 + 0.16 * (k % 2), -0.06, 0.1, 4)
	var r := g[37].origin
	var fim := g[40].origin - r
	for k in 7:
		var a := TAU * k / 6.0
		var d := Vector3(cos(a), sin(a) * 0.8, 0) * (0.13 if k < 6 else 0.0)
		b.folha(r + d * 0.2, r + fim * (1.25 + 0.12 * (k % 3)) + Vector3(0, 0, -0.35) + d * 1.5, 0.085, Vector3(cos(a), sin(a), 0.2) if k < 6 else Vector3.UP, 0.60 + 0.13 * (k % 3), -0.10, 0.12, 4)


static func _quat(r: Variant) -> Quaternion:
	return r if r is Quaternion else Quaternion(r.x, r.y, r.z, r.w).normalized()


## Cavaleiro afogado: inclinado para a frente, elmo, manto rasgado ao vento e lança em riste. Em coordenadas do bicho (frente +Z).
func _cavaleiro(b: RefCounted, s: Vector3, fase: float) -> void:
	var quique := 0.05 * sin(fase * TAU)
	b.x = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * Transform3D(Basis.IDENTITY, s + Vector3(0, quique, 0))
	b.casco([[Vector3(0, 0.0, -0.20), 0.16, 0.10, 0.12], [Vector3(0, 0.12, -0.02), 0.22, 0.16, 0.16], [Vector3(0, 0.14, 0.18), 0.14, 0.14, 0.14]], 8, 0.7, 2) # ancas
	b.tubo([Vector3(0, 0.05, -0.05), Vector3(0, 0.38, 0.06), Vector3(0, 0.66, 0.20), Vector3(0, 0.80, 0.27)], [0.19, 0.21, 0.24, 0.09], 8, 0.9, 2)
	# elmo com viseira acesa e penacho
	b.casco([[Vector3(0, 0.93, 0.12), 0.03, 0.03, 0.03], [Vector3(0, 0.95, 0.24), 0.135, 0.16, 0.16], [Vector3(0, 0.94, 0.38), 0.12, 0.13, 0.15], [Vector3(0, 0.92, 0.48), 0.02, 0.03, 0.05]], 8, 1.0, 2)
	b.bloco(Vector3(0, 0.95, 0.44), Vector3(0.085, 0.018, 0.035), 2.0)
	for k in 4:
		b.folha(Vector3(0, 1.08 - 0.02 * k, 0.26 - 0.05 * k), Vector3(0.05 * sin(fase * TAU + k), 1.30 - 0.12 * k, -0.35 - 0.10 * k), 0.07, Vector3.RIGHT, 0.6, 0.0, 0.3, 3)
	for l: float in [-1.0, 1.0]:
		b.casco([[Vector3(l * 0.25, 0.70, 0.08), 0.05, 0.05, 0.05], [Vector3(l * 0.27, 0.71, 0.20), 0.13, 0.11, 0.12], [Vector3(l * 0.25, 0.69, 0.32), 0.05, 0.05, 0.05]], 7, 1.05, 2)
		b.tubo([Vector3(l * 0.15, 0.08, 0.04), Vector3(l * 0.40, -0.12, 0.30), Vector3(l * 0.42, -0.55, 0.12), Vector3(l * 0.42, -0.62, 0.30)], [0.13, 0.11, 0.08, 0.05], 6, 0.8, 2)
	b.tubo([Vector3(-0.27, 0.68, 0.20), Vector3(-0.36, 0.42, 0.22), Vector3(-0.34, 0.40, 0.52)], [0.08, 0.07, 0.06], 6, 0.85, 2)
	b.tubo([Vector3(0.27, 0.68, 0.20), Vector3(0.32, 0.42, 0.34), Vector3(0.12, 0.38, 0.62)], [0.08, 0.07, 0.05], 6, 0.85, 2)
	# lança e flâmula
	b.tubo([Vector3(-0.36, 0.44, -0.75), Vector3(-0.34, 0.42, 1.2), Vector3(-0.30, 0.38, 2.75)], [0.03, 0.035, 0.022], 5, 0.7, 1)
	b.folha(Vector3(-0.30, 0.38, 2.65), Vector3(-0.29, 0.37, 3.15), 0.085, Vector3.UP, 1.35, 0.0, 0.25, 3)
	b.torno([Vector2(0.03, -0.02), Vector2(0.12, 0.02), Vector2(0.03, 0.06)], 7, 1.0, false, Vector3(-0.35, 0.42, 0.78))
	b.pano(3, 6, func(u: float, w: float) -> Vector3: return Vector3(-0.31 + 0.05 * sin(w * 6.0 - fase * TAU) * w, 0.38 + (u - 0.5) * 0.34 * (1.0 - w * 0.75), 2.45 - w * 1.05), 0.55, true, Callable(), false)
	# manto em tiras
	b.pano(8, 8, func(u: float, w: float) -> Vector3:
		var a := (u - 0.5) * 2.2
		return Vector3(sin(a) * (0.25 + 0.30 * w) + 0.05 * sin(w * 7.0 + u * 5.0 - fase * TAU) * w, 0.72 - 0.30 * w + 0.10 * sin(w * 5.0 - fase * TAU) * w, 0.12 - cos(a) * 0.16 - w * (1.25 + 0.35 * absf(sin(u * 11.0)))), func(_u: float, w: float) -> float: return 0.85 - 0.45 * w, true, func(i: int, j: int) -> bool: return j >= 5 and i in [1, 4, 6], false)
