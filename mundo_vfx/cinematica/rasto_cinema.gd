class_name RastoCinema
extends RastoLamina
## Rasto do trailer: lê a mão direto do esqueleto, para somar vários passos num só quadro.


func a_correr() -> bool:
	return _ligado


func _lamina() -> Transform3D:
	var no: Node = _figura.arma
	var local := Transform3D.IDENTITY
	while no and not no is BoneAttachment3D:
		local = (no as Node3D).transform * local
		no = no.get_parent()
	if no == null:
		return super()
	var osso := no as BoneAttachment3D
	var esq := osso.get_parent() as Skeleton3D
	return esq.global_transform * esq.get_bone_global_pose(esq.find_bone(osso.bone_name)) * local
