class_name Cara
extends RefCounted
## Expressões no rostinho original dos chibis, sem trocar o design (pedido do Diego). Zangado:
## a boquinha vira de cabeça pra baixo e aparecem duas sobrancelhas de bravo, na mesma cor dos olhos.
## O rosto do modelo é geometria (olhos e boca são pedacinhos escuros na frente da cabeça);
## aqui é feita uma cópia da malha da cabeça com a boca espelhada e as sobrancelhas, trocada na hora.

## Medidas do rosto da cabeça base dos chibis (Kenney/Marin), no espaço da malha.
const BOCA_Y := Vector2(0.69, 0.785)  # faixa de altura da boca
const BOCA_X := 0.1
const BOCHECHA_Y := 0.71
const Z_ROSTO := 0.279  # frente do rosto nessas medidas
const SOBRANCELHA_INTERNA := Vector2(0.105, 0.88)  # (x, y) da ponta perto do nariz: mais baixa
const SOBRANCELHA_EXTERNA := Vector2(0.195, 0.912)  # ponta de fora: mais alta
const SOBRANCELHA_ESPESSURA := 0.022

const OLHO_FECHADO := 0.12  # altura que sobra do olho piscando

static var _lidas: Dictionary = {}  # malha original -> onde ficam boca e olhos (lido da textura uma vez só)
static var _feitas: Dictionary = {}  # malha original -> {"humor|olhos": malha pronta}


## Deixa o personagem zangado (true) ou com a cara normal (false).
static func zangar(modelo: Node3D, zangado: bool) -> void:
	_mostrar(_cabeca(modelo), "zangado" if zangado else "normal", null)


static func esta_zangado(modelo: Node3D) -> bool:
	return _humor(_cabeca(modelo)) == "zangado"


## Sem sorriso: a boquinha vira um traço reto (esperando demais, estranhando a comida). Não desfaz a zanga.
static func ficar_serio(modelo: Node3D, serio: bool) -> void:
	var cabeca := _cabeca(modelo)
	if _humor(cabeca) != "zangado":
		_mostrar(cabeca, "serio" if serio else "normal", null)


## Olhos fechados (piscada, ou o "hmmm" de quem gostou) ou abertos.
static func fechar_olhos(modelo: Node3D, fechados: bool) -> void:
	var cabeca := _cabeca(modelo)
	_mostrar(cabeca, _humor(cabeca), fechados)


## A cabeça de cara normal, mesmo que agora ele esteja piscando ou zangado.
static func malha_normal(cabeca: MeshInstance3D) -> Mesh:
	return cabeca.get_meta("malha_normal", cabeca.mesh)


## O salão trocou a cabeça (penteado, tinta): ela vira a normal, e a expressão de agora é refeita em cima dela. Os vértices do rosto
## têm que continuar na mesma ordem.
static func trocar_cabeca(cabeca: MeshInstance3D, nova: Mesh) -> void:
	var velha := malha_normal(cabeca)
	if velha != nova:
		_lidas[nova] = ler(velha, cabeca.get_active_material(0))
	cabeca.set_meta("malha_normal", nova)
	cabeca.mesh = nova
	_mostrar(cabeca, _humor(cabeca), null)


static func _humor(cabeca: MeshInstance3D) -> String:
	return str(cabeca.get_meta("humor", "normal")) if cabeca != null else "normal"


static func _mostrar(cabeca: MeshInstance3D, humor: String, fechados) -> void:
	if cabeca == null or cabeca.mesh == null:
		return
	if not cabeca.has_meta("malha_normal"):
		cabeca.set_meta("malha_normal", cabeca.mesh)
	var normal: Mesh = cabeca.get_meta("malha_normal")
	var olhos: bool = cabeca.get_meta("olhos_fechados", false) if fechados == null else fechados
	cabeca.set_meta("humor", humor)
	cabeca.set_meta("olhos_fechados", olhos)
	if humor == "normal" and not olhos:
		cabeca.mesh = normal
		return
	var feitas: Dictionary = _feitas.get_or_add(normal, {})
	var chave := "%s|%s" % [humor, olhos]
	if not feitas.has(chave) and _assada(normal) != null:
		var g := _assada(normal).get_meta("caras") as Dictionary
		if g.has(chave):
			feitas[chave] = g[chave]
			if g[chave] != null:
				(g[chave] as Mesh).surface_set_material(0, cabeca.get_active_material(0))
	if not feitas.has(chave):
		feitas[chave] = _montar(normal, cabeca.get_active_material(0), humor, olhos)
	cabeca.mesh = feitas[chave] if feitas[chave] != null else normal


## O rosto que já veio pronto (ModelosProntos): a leitura da textura e as caras que ele sabe fazer.
static func _assada(malha: Mesh) -> Resource:
	if not _assadas.has(malha):
		_assadas[malha] = ModelosProntos.ler("cara|" + malha.resource_path) if malha.resource_path.contains("::") else null
	return _assadas[malha]


static var _assadas := {}


static func _cabeca(modelo: Node3D) -> MeshInstance3D:
	if modelo == null:
		return null
	for m in modelo.find_children("*", "MeshInstance3D", true, false):
		if str(m.name).begins_with("head"):
			return m
	return null


## Acha os pedacinhos do rosto pela cor: {"boca": {vértice: true}, "olhos": [vértices], "z": frente, "e": escala, "pele": cor}.
static func ler(malha: Mesh, material: Material) -> Dictionary:
	if _lidas.has(malha):
		return _lidas[malha]
	var pronto := _assada(malha)
	if pronto != null:
		_lidas[malha] = pronto.get_meta("rosto")
		return _lidas[malha]
	var r := {"boca": {}, "olhos": [], "z": 0.0, "e": 1.0, "pele": Color("#D49A74")}
	_lidas[malha] = r
	var img: Image = null
	if material is BaseMaterial3D and (material as BaseMaterial3D).albedo_texture != null:
		img = (material as BaseMaterial3D).albedo_texture.get_image()
		if img != null and img.is_compressed():
			img.decompress()
	if img == null or malha.get_surface_count() == 0:
		return r
	var arr := malha.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	# os pedacinhos escuros da frente (olhos e boca) ficam todos no mesmo plano: é o z que tem uma boca
	# no lugar (franja escura também tem muitos vértices, mas não ali)
	var escuros := {}  # z -> [vértices]
	var peles: Array = []  # [vértice, cor] claros da frente
	for i in v.size():
		if v[i].z < 0.1:
			continue
		var c := img.get_pixel(clampi(int(uv[i].x * img.get_width()), 0, img.get_width() - 1),
			clampi(int(uv[i].y * img.get_height()), 0, img.get_height() - 1))
		if c.v < 0.3 and absf(v[i].x) < 0.24:
			(escuros.get_or_add(snappedf(v[i].z, 0.001), []) as Array).append(i)
		elif c.v > 0.35 and c.h < 0.09 and absf(v[i].x) < 0.3 and absf(v[i].x) > 0.12:  # (o meio pode ser bigode)
			peles.append([v[i], c])
	var plano := 0.0
	var mais := 0
	for z in escuros:
		var n := 0
		for i in escuros[z]:
			n += int(_na_boca(v[i], z / Z_ROSTO))
		if n > mais:
			mais = n
			plano = z
	if plano == 0.0:
		return r
	var e := plano / Z_ROSTO  # tem família de modelo com a cabeça menor
	r["z"] = plano
	r["e"] = e
	for z in escuros:
		if absf(z - plano) > 0.012 * e:
			continue
		for i in escuros[z]:
			var y: float = v[i].y / e
			if z == plano and _na_boca(v[i], e):
				r["boca"][i] = true
			elif y >= BOCA_Y.y and y < 0.95:
				r["olhos"].append(i)  # com os cílios, que ficam um tiquinho na frente
	# pele na altura da bochecha: o rosto é um degradê, então mistura a cor de baixo com a de cima
	var baixo := [-INF, r["pele"]]
	var cima := [INF, r["pele"]]
	for p in peles:
		if absf((p[0] as Vector3).z - plano) > 0.02 * e:
			continue  # orelha, cabelo e barba ficam fora do plano do rosto
		var y: float = (p[0] as Vector3).y / e
		if y <= BOCHECHA_Y and y > baixo[0]:
			baixo = [y, p[1]]
		elif y > BOCHECHA_Y and y < cima[0]:
			cima = [y, p[1]]
	if baixo[0] == -INF:
		baixo = cima
	if cima[0] == INF:
		cima = baixo
	r["pele"] = (baixo[1] as Color).lerp(cima[1], clampf(inverse_lerp(baixo[0], cima[0], BOCHECHA_Y), 0.0, 1.0) if cima[0] > baixo[0] else 0.0)
	return r


static func _na_boca(p: Vector3, escala: float) -> bool:
	return p.y > BOCA_Y.x * escala and p.y < BOCA_Y.y * escala and absf(p.x) < BOCA_X * escala


static func _montar(malha: Mesh, material: Material, humor: String, fechados: bool) -> ArrayMesh:
	var rosto := ler(malha, material)
	var boca: Dictionary = rosto["boca"]
	var olhos: Array = rosto["olhos"]
	if boca.is_empty():
		return null
	var arr := malha.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	if idx.is_empty():
		return null
	var y_min := INF
	var y_max := -INF
	var x_max := 0.001
	for i in boca:
		y_min = minf(y_min, v[i].y)
		y_max = maxf(y_max, v[i].y)
		x_max = maxf(x_max, absf(v[i].x))
	if humor == "zangado":
		# boca de cabeça pra baixo: espelha em volta do meio dela (e desvira os triângulos)
		for i in boca:
			v[i].y = y_min + y_max - v[i].y
		for t in range(0, idx.size(), 3):
			if boca.has(idx[t]) and boca.has(idx[t + 1]) and boca.has(idx[t + 2]):
				var tmp := idx[t + 1]
				idx[t + 1] = idx[t + 2]
				idx[t + 2] = tmp
	elif humor == "serio":
		for i in boca:  # tira a curva do sorriso
			v[i].y = lerpf((y_min + y_max) / 2.0, v[i].y - (y_max - y_min) * 0.55 * pow(absf(v[i].x) / x_max, 2.0), 0.45)
	if fechados:
		for lado in [-1.0, 1.0]:
			var a := INF
			var b := -INF
			for i in olhos:
				if v[i].x * lado > 0.0:
					a = minf(a, v[i].y)
					b = maxf(b, v[i].y)
			for i in olhos:
				if v[i].x * lado > 0.0:
					v[i].y = lerpf((a + b) / 2.0 - (b - a) * 0.12, v[i].y, OLHO_FECHADO)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	if humor == "zangado":
		# sobrancelhas: dois tracinhos inclinados (ponta de dentro mais baixa), copiando cor/osso de um olho
		var copia: int = olhos[-1] if not olhos.is_empty() else boca.keys()[0]
		var z: float = float(rosto["z"]) + 0.0015
		var esc: float = rosto["e"]
		for lado in [-1.0, 1.0]:
			var a := Vector3(SOBRANCELHA_INTERNA.x * lado * esc, SOBRANCELHA_INTERNA.y * esc, z)
			var b := Vector3(SOBRANCELHA_EXTERNA.x * lado * esc, SOBRANCELHA_EXTERNA.y * esc, z)
			var e := Vector3(0, SOBRANCELHA_ESPESSURA * esc, 0)
			_quad(arr, [a, a + e, b + e, b], copia)
	var nova := ArrayMesh.new()
	nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, _flags(malha))
	nova.surface_set_material(0, material)
	for s in range(1, malha.get_surface_count()):  # o cabelo do salão vem numa superfície só dele
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, malha.surface_get_arrays(s), [], {}, malha.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		nova.surface_set_material(s, malha.surface_get_material(s))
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
