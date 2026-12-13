class_name Cara
extends RefCounted
## Cara de zangado no rostinho original dos chibis, sem trocar o design (pedido do Diego):
## a boquinha vira de cabeça pra baixo e aparecem duas sobrancelhas de bravo, na mesma cor dos olhos.
## O rosto do modelo é geometria (olhos e boca são pedacinhos escuros na frente da cabeça);
## aqui é feita uma cópia da malha da cabeça com a boca espelhada e as sobrancelhas, trocada na hora.

## Medidas do rosto da cabeça base dos chibis (Kenney/Marin), no espaço da malha.
const BOCA_Y := Vector2(0.69, 0.775)  # faixa de altura da boca
const BOCA_X := 0.1
const SOBRANCELHA_INTERNA := Vector2(0.105, 0.88)  # (x, y) da ponta perto do nariz: mais baixa
const SOBRANCELHA_EXTERNA := Vector2(0.195, 0.912)  # ponta de fora: mais alta
const SOBRANCELHA_ESPESSURA := 0.022

static var _zangadas: Dictionary = {}  # malha original -> malha zangada


## Deixa o personagem zangado (true) ou com a cara normal (false).
static func zangar(modelo: Node3D, zangado: bool) -> void:
	var cabeca := _cabeca(modelo)
	if cabeca == null:
		return
	if not cabeca.has_meta("malha_normal"):
		cabeca.set_meta("malha_normal", cabeca.mesh)
	var normal: Mesh = cabeca.get_meta("malha_normal")
	if not zangado:
		cabeca.mesh = normal
		return
	if not _zangadas.has(normal):
		_zangadas[normal] = _montar_zangada(normal, cabeca.get_active_material(0))
	if _zangadas[normal] != null:
		cabeca.mesh = _zangadas[normal]


static func esta_zangado(modelo: Node3D) -> bool:
	var cabeca := _cabeca(modelo)
	return cabeca != null and cabeca.has_meta("malha_normal") and cabeca.mesh != cabeca.get_meta("malha_normal")


static func _cabeca(modelo: Node3D) -> MeshInstance3D:
	if modelo == null:
		return null
	for m in modelo.find_children("*", "MeshInstance3D", true, false):
		if str(m.name).begins_with("head"):
			return m
	return null


static func _montar_zangada(malha: Mesh, material: Material) -> ArrayMesh:
	var arr := malha.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var n := v.size()
	if n == 0 or idx.is_empty():
		return null
	var img: Image = null
	if material is BaseMaterial3D and (material as BaseMaterial3D).albedo_texture != null:
		img = (material as BaseMaterial3D).albedo_texture.get_image()
		if img != null and img.is_compressed():
			img.decompress()
	if img == null:
		return null
	# os pedacinhos escuros da frente: olhos e boca
	var z_frente := -INF
	var escuros: Array[int] = []
	for i in n:
		var c := img.get_pixel(clampi(int(uv[i].x * img.get_width()), 0, img.get_width() - 1),
			clampi(int(uv[i].y * img.get_height()), 0, img.get_height() - 1))
		if c.v < 0.3 and v[i].z > 0.1 and v[i].y > BOCA_Y.x - 0.05 and v[i].y < 0.95:
			escuros.append(i)
			z_frente = maxf(z_frente, v[i].z)
	var boca := {}
	var y_min := INF
	var y_max := -INF
	for i in escuros:
		if v[i].y > BOCA_Y.x and v[i].y < BOCA_Y.y and absf(v[i].x) < BOCA_X:
			boca[i] = true
			y_min = minf(y_min, v[i].y)
			y_max = maxf(y_max, v[i].y)
	if boca.is_empty() or escuros.is_empty():
		return null
	# 1) boca de cabeça pra baixo: espelha em volta do meio dela (e desvira os triângulos)
	var meio := (y_min + y_max) / 2.0
	for i in boca:
		v[i].y = 2.0 * meio - v[i].y
	for t in range(0, idx.size(), 3):
		if boca.has(idx[t]) and boca.has(idx[t + 1]) and boca.has(idx[t + 2]):
			var tmp := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = tmp
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	# 2) sobrancelhas: dois tracinhos inclinados (ponta de dentro mais baixa), copiando cor/osso de um olho
	var modelo_v := escuros[0]
	for i in escuros:
		if not boca.has(i):
			modelo_v = i
	var z := z_frente + 0.0015
	for lado in [-1.0, 1.0]:
		var a := Vector3(SOBRANCELHA_INTERNA.x * lado, SOBRANCELHA_INTERNA.y, z)
		var b := Vector3(SOBRANCELHA_EXTERNA.x * lado, SOBRANCELHA_EXTERNA.y, z)
		var e := Vector3(0, SOBRANCELHA_ESPESSURA, 0)
		_quad(arr, [a, a + e, b + e, b], modelo_v)
	var nova := ArrayMesh.new()
	nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, _flags(malha))
	nova.surface_set_material(0, material)
	return nova


## Acrescenta um quadrilátero (dos dois lados, pra não depender do sentido dos triângulos),
## com normal, UV, ossos e pesos iguais aos do vértice `copia`.
static func _quad(arr: Array, cantos: Array, copia: int) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n0 := v.size()
	for c in cantos:
		v.append(c)
	arr[Mesh.ARRAY_VERTEX] = v
	for tipo in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR,
			Mesh.ARRAY_TANGENT, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		if arr[tipo] == null:
			continue
		var dados = arr[tipo]
		var passo: int = dados.size() / n0
		for _k in cantos.size():
			for j in passo:
				dados.append(dados[copia * passo + j])
		arr[tipo] = dados
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for tri in [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]]:
		for k in tri:
			idx.append(n0 + k)
	arr[Mesh.ARRAY_INDEX] = idx


static func _flags(malha: Mesh) -> int:
	var formato: int = malha.surface_get_format(0) if malha is ArrayMesh else 0
	return formato & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
