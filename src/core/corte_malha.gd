class_name CorteMalha
extends RefCounted
## Corta um desenho numa altura e tampa o corte, como numa maquete: o que fica continua no tamanho de verdade (encolher a
## parede achatava o papel de parede e a porta junto). A malha inteira fica guardada e volta com `INTEIRA`.
## Malhas iguais dividem o mesmo corte.

const INTEIRA := INF
const META := "corte"  # no nó da malha: [inteira, cortada]
const PASSO := 0.1  # m: a altura anda de degrau em degrau, pra animação reaproveitar os cortes
const LEVE := 300  # triângulos: acima disto não vale cortar a cada degrau da animação
const ATRIBUTOS := [Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]

static var _prontas := {}  # "malha|plano" -> Mesh


## Corta tudo que está em `raiz` na altura `h`, medida no espaço do pai dela. Pode chamar a cada quadro.
static func aplicar(raiz: Node3D, h: float) -> void:
	for no: GeometryInstance3D in malhas(raiz):
		var agora := _malha(no)
		var g: Array = no.get_meta(META, [])
		var inteira: Mesh = g[0] if not g.is_empty() and g[1] == agora else agora  # trocaram a malha no meio: a nova é a inteira
		var nova := inteira if h == INTEIRA else _cortada(inteira, _ate(no, raiz), h)
		if nova == inteira:
			no.remove_meta(META)
		else:
			no.set_meta(META, [inteira, nova])
		if nova != agora:
			_por(no, nova)


## Deixa o corte pronto sem mostrar.
static func adiantar(raiz: Node3D, h: float) -> void:
	for no: GeometryInstance3D in malhas(raiz):
		if not no.has_meta(META):
			_cortada(_malha(no), _ate(no, raiz), h)


## Tem alguma malha pesada? Essas pulam direto pro corte final.
static func pesada(raiz: Node3D) -> bool:
	for no in malhas(raiz):
		var m: Mesh = no.get_meta(META)[0] if no.has_meta(META) else _malha(no)
		var n := 0
		for s in m.get_surface_count():
			n += (m.surface_get_array_index_len(s) if m is ArrayMesh else 0) / 3
		if n > LEVE:
			return true
	return false


static func malhas(raiz: Node3D) -> Array:
	var r := raiz.find_children("*", "MeshInstance3D", true, false) + raiz.find_children("*", "MultiMeshInstance3D", true, false)
	if raiz is MeshInstance3D:
		r.append(raiz)
	return r.filter(func(n): return _malha(n) != null)


static func _malha(no: Node) -> Mesh:
	if no is MultiMeshInstance3D:
		return (no as MultiMeshInstance3D).multimesh.mesh if (no as MultiMeshInstance3D).multimesh != null else null
	return (no as MeshInstance3D).mesh


static func _por(no: Node, m: Mesh) -> void:
	if no is MultiMeshInstance3D:
		(no as MultiMeshInstance3D).multimesh.mesh = m
	else:
		(no as MeshInstance3D).mesh = m


## Do espaço da malha pro do pai de `raiz`. Nos módulos repetidos a altura é a mesma em todos: vale o primeiro.
static func _ate(no: Node3D, raiz: Node3D) -> Transform3D:
	var xf := Transform3D()
	if no is MultiMeshInstance3D and (no as MultiMeshInstance3D).multimesh.instance_count > 0:
		xf = (no as MultiMeshInstance3D).multimesh.get_instance_transform(0)
	var n := no
	while n != null:
		xf = n.transform * xf
		if n == raiz:
			break
		n = n.get_parent() as Node3D
	return xf


static func _cortada(m: Mesh, xf: Transform3D, h: float) -> Mesh:
	# altura de um ponto da malha: dot(sobe, p) + base
	var sobe := Vector3(xf.basis.x.y, xf.basis.y.y, xf.basis.z.y)
	var caixa := xf * m.get_aabb()
	if caixa.end.y <= h + 0.001:
		return m
	var plano := Vector4(sobe.x, sobe.y, sobe.z, h - xf.origin.y).snappedf(0.0001) + Vector4.ZERO  # folha girando: o mesmo plano, sem -0
	var chave := "%d|%.3f %.3f %.3f %.3f" % [m.get_instance_id(), plano.x, plano.y, plano.z, plano.w]
	if not _prontas.has(chave):
		var nova := ArrayMesh.new()
		if caixa.position.y < h:
			for s in m.get_surface_count():
				_superficie(nova, m, s, sobe, plano.w)
			var perto := AABB(caixa.position, Vector3(caixa.size.x, h - caixa.position.y, caixa.size.z))
			nova.custom_aabb = xf.affine_inverse() * perto
		nova.set_meta("inteira", m)  # segura a original: o número dela não pode ser reaproveitado por outra
		_prontas[chave] = nova
	return _prontas[chave]


static func _superficie(nova: ArrayMesh, m: Mesh, s: int, sobe: Vector3, w: float) -> void:
	var arr := m.surface_get_arrays(s)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	if arr[Mesh.ARRAY_NORMAL] == null or (m is ArrayMesh and (m as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES):
		return
	var usa := ATRIBUTOS.filter(func(a): return arr[a] != null and arr[a].size() == v.size())
	var idx := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		idx = arr[Mesh.ARRAY_INDEX]
	if idx.is_empty():
		idx = PackedInt32Array(range(v.size()))
	# os vértices ficam; o triângulo inteiro abaixo do corte só repete os índices. Só quem é cortado ganha vértice novo
	var pos := v.duplicate()
	var novos := []  # por vértice novo: [a, b, t]
	var ind := PackedInt32Array()
	var alt := PackedFloat32Array()
	alt.resize(v.size())
	for i in v.size():
		alt[i] = v[i].dot(sobe) - w
	var riscos := []  # [ponto, ponto]: onde o corte passou
	var tampa := -1  # vértice da face de cima: a cor da tampa
	var alto := -INF
	var nor: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var normal := sobe.normalized()
	for k in range(0, idx.size(), 3):
		var i0 := idx[k]
		var i1 := idx[k + 1]
		var i2 := idx[k + 2]
		if alt[i0] > alto and nor[i0].dot(normal) > 0.9:
			alto = alt[i0]
			tampa = i0
		var acima := int(alt[i0] > 0.0) + int(alt[i1] > 0.0) + int(alt[i2] > 0.0)
		if acima == 3:
			continue
		if acima == 0:
			ind.append(i0)
			ind.append(i1)
			ind.append(i2)
			continue
		var tri := [i0, i1, i2]
		var pol := []
		var corte := []
		for q in 3:
			var i: int = tri[q]
			var j: int = tri[(q + 1) % 3]
			if alt[i] <= 0.0:
				pol.append(i)
				if alt[i] == 0.0:
					corte.append(v[i])
			if (alt[i] > 0.0 and alt[j] < 0.0) or (alt[i] < 0.0 and alt[j] > 0.0):
				var t := alt[i] / (alt[i] - alt[j])
				pol.append(pos.size())
				pos.append(v[i].lerp(v[j], t))
				corte.append(pos[-1])
				novos.append([i, j, t])
		if corte.size() == 2:
			riscos.append(corte)
		for q in range(1, pol.size() - 1):
			ind.append(pol[0])
			ind.append(pol[q])
			ind.append(pol[q + 1])
	if ind.is_empty():
		return
	var n_corte := pos.size()
	for volta in _voltas(riscos):
		_tampar(volta, normal, pos, ind)
	var dados := []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = pos
	dados[Mesh.ARRAY_INDEX] = ind
	for a in usa:
		var x = arr[a].duplicate()
		for n in novos:
			x.append(lerp(arr[a][n[0]], arr[a][n[1]], n[2]))
		var da_tampa = normal if a == Mesh.ARRAY_NORMAL else (arr[a][tampa] if tampa >= 0 else arr[a][novos[0][0] if not novos.is_empty() else 0])
		for i in pos.size() - n_corte:
			x.append(da_tampa)
		dados[a] = x
	nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	nova.surface_set_material(nova.get_surface_count() - 1, m.surface_get_material(s))


## Emenda os riscos do corte em contornos. O que não fecha (parede vazada do vão da porta) fecha em linha reta.
static func _voltas(riscos: Array) -> Array:
	var em := {}  # ponto arredondado -> [riscos]
	var chave := func(p: Vector3) -> Vector3i: return Vector3i((p * 2000.0).round())
	for i in riscos.size():
		for p in riscos[i]:
			em.get_or_add(chave.call(p), []).append(i)
	var usado := {}
	var r := []
	# começa pelas pontas soltas: senão um contorno aberto sairia partido em dois
	var ordem := range(riscos.size())
	ordem.sort_custom(func(a, b): return _soltas(riscos[a], em, chave) > _soltas(riscos[b], em, chave))
	for i in ordem:
		if usado.has(i):
			continue
		usado[i] = true
		var solta_na_b: bool = em[chave.call(riscos[i][1])].size() == 1
		var volta := [riscos[i][1], riscos[i][0]] if solta_na_b else [riscos[i][0], riscos[i][1]]
		while true:
			var fim: Vector3i = chave.call(volta[-1])
			var seguinte := -1
			for k in em[fim]:
				if not usado.has(k):
					seguinte = k
					break
			if seguinte < 0:
				break
			usado[seguinte] = true
			var a: Array = riscos[seguinte]
			volta.append(a[1] if chave.call(a[0]) == fim else a[0])
		if chave.call(volta[0]) == chave.call(volta[-1]):
			volta.pop_back()
		if volta.size() >= 3:
			r.append(volta)
	return r


static func _soltas(risco: Array, em: Dictionary, chave: Callable) -> int:
	return risco.filter(func(p): return em[chave.call(p)].size() == 1).size()


static func _tampar(volta: Array, normal: Vector3, pos: PackedVector3Array, ind: PackedInt32Array) -> void:
	var u := normal.cross(Vector3.RIGHT if absf(normal.x) < 0.9 else Vector3.UP).normalized()
	var w := normal.cross(u)
	# em centímetros: o triangulador descarta área muito pequena
	var tri := Geometry2D.triangulate_polygon(PackedVector2Array(volta.map(func(p): return Vector2((p as Vector3).dot(u), (p as Vector3).dot(w)) * 100.0)))
	var base := pos.size()
	for p in volta:
		pos.append(p)
	for k in range(0, tri.size(), 3):
		var a := tri[k]
		var b := tri[k + 1]
		var c := tri[k + 2]
		if ((volta[b] - volta[a]) as Vector3).cross(volta[c] - volta[a]).dot(normal) > 0.0:  # no Godot a frente é no sentido do relógio
			b = tri[k + 2]
			c = tri[k + 1]
		ind.append(base + a)
		ind.append(base + b)
		ind.append(base + c)
