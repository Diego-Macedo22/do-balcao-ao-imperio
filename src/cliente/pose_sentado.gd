class_name PoseSentado
## Medidas do modelo sentado da Marin na pose da "comendo" (quadro 0), pra apoiar o boneco em cima do assento.
## O modelo é de esqueleto (o quadril é um osso, não um nó), então mede os vértices já posados.
## base: altura do bumbum (vértices do tronco) acima da origem do modelo.
## costas: quanto o tronco vai pra trás da origem (pra não atravessar o encosto).
## Tudo no espaço do pai do modelo (já com a escala e o giro do personagem).

static var _cache: Dictionary = {}


static func medir(m: Node3D, chave: String) -> Dictionary:
	if _cache.has(chave):
		return _cache[chave]
	var res := {"base": 0.1, "costas": 0.3}
	var sks := m.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return res
	var s := sks[0] as Skeleton3D
	var aps := m.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		var ap := aps[0] as AnimationPlayer
		if ap.has_animation("comendo"):
			ap.play("comendo")
			ap.seek(0.0, true)
	var tronco := s.find_bone("torso")
	var base := INF
	var costas := -INF
	var achou := false
	for no in m.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.skin == null or mi.mesh == null:
			continue
		var xf_s := _ate(s, m)  # esqueleto -> pai do modelo
		var poses: Array[Transform3D] = []
		for b in mi.skin.get_bind_count():
			var osso := mi.skin.get_bind_bone(b)
			if osso < 0:
				osso = s.find_bone(mi.skin.get_bind_name(b))
			poses.append(xf_s * s.get_bone_global_pose(maxi(osso, 0)) * mi.skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bs = arr[Mesh.ARRAY_BONES]
			var ws = arr[Mesh.ARRAY_WEIGHTS]
			if bs == null or ws == null or vs.is_empty():
				continue
			var nb: int = bs.size() / vs.size()
			for v in vs.size():
				var p := Vector3.ZERO
				var dom := -1
				var wmax := 0.0
				for k in nb:
					var w: float = ws[v * nb + k]
					if w <= 0.0:
						continue
					var bi: int = bs[v * nb + k]
					p += (poses[bi] * vs[v]) * w
					if w > wmax:
						wmax = w
						dom = bi
				var osso_dom := mi.skin.get_bind_bone(dom) if dom >= 0 else -1
				if osso_dom < 0 and dom >= 0:
					osso_dom = s.find_bone(mi.skin.get_bind_name(dom))
				if osso_dom != tronco:
					continue
				achou = true
				base = minf(base, p.y)
				costas = maxf(costas, p.z)  # o personagem é girado 180°: as costas ficam em +Z
	if achou:
		res = {"base": base - m.position.y, "costas": costas - m.position.z}
	_cache[chave] = res
	return res


static func _ate(no: Node3D, raiz: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var atual: Node = no
	while atual != null and atual is Node3D:
		xf = (atual as Node3D).transform * xf
		if atual == raiz:
			break
		atual = atual.get_parent()
	return xf
