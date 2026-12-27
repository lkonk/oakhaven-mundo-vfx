class_name ColisoesMundo
extends RefCounted
## Corpos sólidos das construções, dos troncos e das rochas. Chame depois de o mundo estar pronto.


static func constroi(mundo: MundoTeste) -> void:
	for c: Node3D in mundo.construcoes.get_children():
		for m: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
			if m.get_child_count() == 0 and m.mesh and m.mesh.get_surface_count() > 0:
				m.create_trimesh_collision()
	var corpo := StaticBody3D.new()
	corpo.name = "Obstaculos"
	mundo.add_child(corpo)
	var cil := CylinderShape3D.new()
	cil.radius = 0.32
	cil.height = 5.0
	for t in mundo.vegetacao.troncos:
		_junta(corpo, cil, Transform3D(Basis.IDENTITY, t.origin + Vector3(0, 2.3, 0)))
	for p in mundo.vegetacao.pedras:
		var base: PackedVector3Array = (p.malha as Mesh).create_convex_shape(true, true).points
		for t: Transform3D in p.onde:
			if t.basis.y.length() < 0.45:
				continue # pedrinhas passam-se por cima
			var pontos := PackedVector3Array()
			for v in base:
				pontos.append(t.basis * v)
			var f := ConvexPolygonShape3D.new()
			f.points = pontos
			_junta(corpo, f, Transform3D(Basis.IDENTITY, t.origin))


static func _junta(corpo: StaticBody3D, forma: Shape3D, onde: Transform3D) -> void:
	var s := CollisionShape3D.new()
	s.shape = forma
	s.transform = onde
	corpo.add_child(s)
