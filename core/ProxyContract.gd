class_name ProxyContract
extends RefCounted
## Contrato de pivôs: troca-se um modelo provisório por um .glb sem tocar em colisões nem animações.
##   origin_ground       em (0, 0, 0), na base de contacto: corpos, armas e peças
##   socket_hand_r / _l  nas palmas; socket_back  entre as omoplatas
##   socket_vfx_muzzle   na ponta da arma, de onde saem os feitiços e o rasto
## Para trocar: pôr `res://proxies/<nome>.glb`, com o mesmo nome da peça, da arma ou do personagem.
## Um personagem precisa dos mesmos ossos (hand_r, hand_l, spine_03, pelvis, foot_l, foot_r).

const CHAO := "origin_ground"
const MAO_D := "socket_hand_r"
const MAO_E := "socket_hand_l"
const COSTAS := "socket_back"
const BOCA := "socket_vfx_muzzle"
const PASTA := "res://proxies/"
const OSSOS := {MAO_D: "hand_r", MAO_E: "hand_l", COSTAS: "spine_03"}


## O corpo que substitui `nome`, ou null.
static func corpo(nome: String) -> PackedScene:
	var c := PASTA + nome + ".glb"
	return load(c) if ResourceLoader.exists(c) else null


## A malha que substitui a peça `nome`, ou null. Junta tudo o que o .glb traz, já no sítio.
static func malha(nome: String) -> ArrayMesh:
	var c := corpo(nome)
	if c == null:
		return null
	var raiz := c.instantiate()
	var m := ArrayMesh.new()
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != raiz and n is Node3D:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		for s in mi.mesh.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(mi.mesh, s, t)
			st.set_material(mi.mesh.surface_get_material(s))
			st.commit(m)
	raiz.free()
	return m


static func marca(pai: Node3D, nome: String, onde := Vector3.ZERO) -> Marker3D:
	var m := Marker3D.new()
	m.name = nome
	m.position = onde
	m.gizmo_extents = 0.12
	pai.add_child(m)
	return m


## Põe os três encaixes do corpo nos ossos.
static func veste_corpo(corpo_vivo: Node3D, esqueleto: Skeleton3D) -> void:
	marca(corpo_vivo, CHAO)
	for s: String in OSSOS:
		var b := BoneAttachment3D.new()
		b.name = "osso_" + String(OSSOS[s])
		esqueleto.add_child(b)
		b.bone_name = OSSOS[s]
		marca(b, s)


static func acha(raiz: Node, nome: String) -> Marker3D:
	return raiz.find_child(nome, true, false) as Marker3D


## O que falta ou está fora do sítio. Lista vazia = cumpre.
static func confere(raiz: Node3D, encaixes: Array[String] = []) -> Array[String]:
	var l: Array[String] = []
	var o := raiz.get_node_or_null(CHAO) as Marker3D
	if o == null:
		l.append("falta " + CHAO)
	elif not o.position.is_zero_approx():
		l.append("%s em %s" % [CHAO, o.position])
	for s in encaixes:
		if acha(raiz, s) == null:
			l.append("falta " + s)
	return l
