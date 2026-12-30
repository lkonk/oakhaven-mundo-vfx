class_name AlvenariaCalcada
extends RefCounted
## Junta peças de matérias diferentes numa malha só, para o material `data/alvenaria.tres`.
## A matéria vai na cor do vértice (tom e camada), por isso uma casa inteira é um único desenho.

const MAT := preload("res://data/alvenaria.tres")
enum { PEDRA, PEDRA_ESCURA, LAJE, ENTULHO, REBOCO, VIGA, TABUAS, TELHA, ARDOSIA, CASCA, FERRO, TECIDO, VIDRO, BRASA, AGUA }
## Repetições da textura por metro.
const MEDIDA: Array[float] = [0.47, 0.38, 0.42, 0.42, 0.33, 0.90, 0.71, 0.31, 0.33, 0.83, 0.67, 1.6, 1.0, 1.0, 1.0]
## Camadas com veio: a textura corre ao comprido da peça.
const VEIO: Array[int] = [VIGA, TABUAS, CASCA]


class Materia:
	extends RefCounted
	var camada: int
	var tom: Color ## 0.5 = a cor da fotografia
	var duas_faces := false

	func _init(c: int, t := Color(0.5, 0.5, 0.5), dobra := false) -> void:
		camada = c
		tom = t
		duas_faces = dobra

	func cor() -> Color:
		return Color(tom.r, tom.g, tom.b, camada * 16.0 / 255.0)


## Triângulos soltos à espera de virar malha.
class Obra:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var c := PackedColorArray()

	func fecha() -> ArrayMesh:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, listas())
		m.surface_set_material(0, MAT)
		return m

	## As listas prontas para uma malha: com tangentes e sem vértices repetidos.
	func listas() -> Array:
		var d := []
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX] = v
		d[Mesh.ARRAY_NORMAL] = n
		d[Mesh.ARRAY_TEX_UV] = u
		d[Mesh.ARRAY_TEX_UV2] = u2
		d[Mesh.ARRAY_COLOR] = c
		var st := SurfaceTool.new()
		st.create_from_arrays(d)
		st.generate_tangents()
		st.index()
		return st.commit_to_arrays()


## Acrescenta triângulos (três a três) de uma matéria, com a textura à medida certa.
static func junta(o: Obra, v: PackedVector3Array, n: PackedVector3Array, m: Materia) -> void:
	var eixo := PackedVector3Array()
	if m.camada in VEIO:
		eixo = _eixos(v)
	var mede := MEDIDA[m.camada]
	var cor := m.cor()
	for t in range(0, v.size(), 3):
		var plana := (v[t + 2] - v[t]).cross(v[t + 1] - v[t]).normalized()
		if plana == Vector3.ZERO:
			continue
		var meio := (v[t] + v[t + 1] + v[t + 2]) / 3.0
		var s: Vector3
		var w: Vector3
		var solta := Vector2.ZERO
		if not eixo.is_empty():
			var l := eixo[t / 3]
			s = plana.cross(l)
			if s.length() < 0.3: # topo da viga
				s = l.cross(Vector3.UP if absf(l.y) < 0.9 else Vector3.RIGHT)
			s = s.normalized()
			w = s.cross(plana).normalized() if absf(plana.dot(l)) < 0.7 else l.cross(s)
			var h := absf(sin(roundf((l * 7.0).dot(Vector3(3.1, 1.7, 2.3)) * 10.0) + floorf(meio.dot(s.abs()) * 2.0) * 5.3))
			solta = Vector2(h * 3.7, h * 7.9)
		elif absf(plana.y) > 0.75:
			s = Vector3.RIGHT
			w = Vector3.BACK
		else:
			s = Vector3.UP.cross(plana).normalized()
			w = plana.cross(s).normalized() * -1.0
			if w.y > 0.0:
				w = -w
			# à volta de uma torre a textura segue o arco
			solta.x = atan2(plana.x, plana.z) * meio.dot(Vector3(plana.x, 0, plana.z).normalized()) * mede
		var voltas := 2 if m.duas_faces else 1
		for face in voltas:
			for i: int in ([0, 1, 2] if face == 0 else [0, 2, 1]):
				var p := v[t + i]
				o.v.append(p)
				o.n.append(n[t + i] if face == 0 else -n[t + i])
				o.u.append(Vector2(p.dot(s), p.dot(w)) * mede + solta)
				o.u2.append(Vector2(0, 1))
				o.c.append(cor)


## O comprimento de cada pedaço de madeira: a maior aresta direita da ilha a que o triângulo pertence.
static func _eixos(v: PackedVector3Array) -> PackedVector3Array:
	var dono := ilhas(v)
	var maior := {}
	for t in range(0, v.size(), 3):
		var e: Array[Vector3] = [v[t + 1] - v[t], v[t + 2] - v[t + 1], v[t] - v[t + 2]]
		e.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.length_squared() < b.length_squared())
		var k := dono[t / 3]
		if e[1].length_squared() > (maior.get(k, Vector3.ZERO) as Vector3).length_squared():
			maior[k] = e[1]
	var r := PackedVector3Array()
	for t in dono.size():
		var d: Vector3 = maior.get(dono[t], Vector3.UP)
		r.append(d.normalized() if d != Vector3.ZERO else Vector3.UP)
	return r


## Número da ilha de cada triângulo: triângulos que se tocam num canto são da mesma peça.
static func ilhas(v: PackedVector3Array) -> PackedInt32Array:
	var pai := PackedInt32Array()
	pai.resize(v.size() / 3)
	for i in pai.size():
		pai[i] = i
	var visto := {}
	for i in v.size():
		var k := v[i].snapped(Vector3.ONE * 0.002)
		if visto.has(k):
			var a := i / 3
			var b: int = visto[k]
			while pai[a] != a:
				pai[a] = pai[pai[a]]
				a = pai[a]
			while pai[b] != b:
				pai[b] = pai[pai[b]]
				b = pai[b]
			pai[maxi(a, b)] = mini(a, b)
		else:
			visto[k] = i / 3
	for i in pai.size():
		var a := i
		while pai[a] != a:
			a = pai[a]
		pai[i] = a
	return pai
