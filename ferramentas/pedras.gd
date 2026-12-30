extends SceneTree
## Emagrece rochas livres (CC0, Poly Haven) até caberem num celular e guarda-as em data/malhas/pedra*.res.
##   godot --headless --path . -s ferramentas/pedras.gd -- PASTA_COM_OS_GLTF
## Cada ficheiro tem duas superfícies: 0 = de perto, 1 = de longe. Raio 1 m, pivô na base.

const FONTES: Array[Array] = [
	["rock_moss_set_01", "rock01"], ["rock_moss_set_01", "rock02"], ["rock_moss_set_01", "rock04"],
	["rock_moss_set_01", "rock05"], ["rock_moss_set_01", "rock06"], ["boulder_01", "boulder_01"],
]
const PERTO := 380
const LONGE := 84


func _init() -> void:
	var pasta := OS.get_cmdline_user_args()[0]
	for i in FONTES.size():
		var malha := _acha(pasta, FONTES[i][0], FONTES[i][1])
		var d := malha.get_surface_arrays(0)
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var caixa := AABB(v[0], Vector3.ZERO)
		for p in v:
			caixa = caixa.expand(p)
		var raio := Vector2(caixa.size.x, caixa.size.z).length() * 0.5 * 0.82
		var meio := caixa.get_center()
		var t := Transform3D(Basis.from_scale(Vector3.ONE / raio), Vector3(-meio.x, -(caixa.position.y + caixa.size.y * 0.16), -meio.z) / raio)
		var saida := ArrayMesh.new()
		var perto := _emagrece(d, PERTO, t)
		saida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, perto)
		saida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _emagrece(perto, LONGE, Transform3D.IDENTITY))
		var f := "res://data/malhas/pedra%d.res" % i
		ResourceSaver.save(saida, f, ResourceSaver.FLAG_COMPRESS)
		print(f, "  ", saida.surface_get_array_index_len(0) / 3, " / ", saida.surface_get_array_index_len(1) / 3, " triângulos  ", saida.get_aabb().size.snapped(Vector3.ONE * 0.01))
	quit()


func _acha(pasta: String, ficheiro: String, nome: String) -> ImporterMesh:
	var doc := GLTFDocument.new()
	var e := GLTFState.new()
	doc.append_from_file("%s/%s/%s.gltf" % [pasta, ficheiro, ficheiro], e)
	for n: GLTFNode in e.nodes:
		if n.mesh >= 0 and nome in n.original_name:
			return (e.meshes[n.mesh] as GLTFMesh).mesh
	push_error("não há %s em %s" % [nome, ficheiro])
	return null


func _emagrece(d: Array, alvo: int, t: Transform3D) -> Array:
	var so := []
	so.resize(Mesh.ARRAY_MAX)
	# solda os vértices repetidos pelas costuras da textura, senão a malha não emagrece
	var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = d[Mesh.ARRAY_NORMAL]
	var ind: PackedInt32Array = d[Mesh.ARRAY_INDEX]
	var visto := {}
	var novo := PackedInt32Array()
	novo.resize(v.size())
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	for i in v.size():
		var k := v[i].snapped(Vector3.ONE * 0.0005)
		if not visto.has(k):
			visto[k] = v2.size()
			v2.append(v[i])
			n2.append(Vector3.ZERO)
		novo[i] = visto[k]
		n2[novo[i]] += n[i]
	for i in ind.size():
		ind[i] = novo[ind[i]]
	for i in n2.size():
		n2[i] = n2[i].normalized()
	so[Mesh.ARRAY_VERTEX] = v2
	so[Mesh.ARRAY_NORMAL] = n2
	so[Mesh.ARRAY_INDEX] = ind
	var st := SurfaceTool.new()
	st.create_from_arrays(so)
	var melhor := st.generate_lod(1000.0, alvo * 3)
	# só ficam os vértices usados
	var mapa := {}
	var fv := PackedVector3Array()
	var fn := PackedVector3Array()
	var fi := PackedInt32Array()
	for k in melhor:
		if not mapa.has(k):
			mapa[k] = fv.size()
			fv.append(t * v2[k])
			fn.append(n2[k])
		fi.append(mapa[k])
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	r[Mesh.ARRAY_VERTEX] = fv
	r[Mesh.ARRAY_NORMAL] = fn
	r[Mesh.ARRAY_INDEX] = fi
	return r
