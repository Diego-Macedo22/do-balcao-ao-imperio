extends Node
## Assa o que a cidade mostra de longe (nada disso é calculado no celular):
## - atlas: a textura de todos os modelos dos pedaços numa imagem só (Cidade.ATLAS);
## - leve: cada célula de 50 m numa malha só, com os modelos reduzidos, e cada pedaço de 200 m noutra,
##   com os modelos ainda mais simples (só aparece de longe);
## - media: as lojas do rival e a casa do jogador com ~1/4 dos triângulos;
## - chao: o chão de cor lisa numa malha só por área (cor no vértice, 1 material).
## Rode de novo quando um .glb da cidade ou o JSON dos pedaços mudar (o --import é pro atlas):
## godot --headless res://tests/gerar_niveis_cidade.tscn && godot --headless --import
##
## Reduzir = ficar só com os triângulos grandes. As casas são caixas com muita moldurinha, vaso e telha
## solta: só paredes, telhado e vidros dão ~85% da área com ~3% dos triângulos, sem mexer na textura.

const AREA_CHAO := 300.0
const LADO := 2048  # atlas
const PREDIO := 20.0  # metros de altura
const FRISO := 5.0  # metros
const CHAO_PROPRIO := ["calcadao", "mar", "espuma", "lago"]  # textura ou brilho de água: ficam no .glb
const MIUDOS := ["arvore", "palmeira", "guarda_sol", "quadra_volei", "quadra_poli", "parquinho", "guarita", "posto_salva_vidas", "fonte"]
const SO_PERTO := ["banco_praca"]  # some antes de fazer falta


func _ready() -> void:
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Cidade.DADOS))
	var cheias := {}
	for id in dados["pedacos"]:
		for it in dados["pedacos"][id]["itens"]:
			var tipo := str(it["tipo"])
			if not tipo in SO_PERTO and not cheias.has(tipo):
				cheias[tipo] = Cidade._malha(str(dados["modelos"][tipo]))
	var lugar := _atlas(cheias)
	var leves := {}
	var longes := {}
	for tipo in cheias:
		leves[tipo] = _na_folha(_reduzida(tipo, cheias[tipo], false), lugar[tipo])
		longes[tipo] = _na_folha(_reduzida(tipo, cheias[tipo], true), lugar[tipo])
		print("leve %s %d -> %d -> %d" % [tipo, Cidade.triangulos(cheias[tipo]), Cidade.triangulos(leves[tipo]), Cidade.triangulos(longes[tipo])])
	var r := Resource.new()
	r.set_meta("leve", _celulas(dados["pedacos"], leves, longes))
	r.set_meta("media", _medias())
	r.set_meta("chao", _chao())
	var erro := ResourceSaver.save(r, Cidade.NIVEIS, ResourceSaver.FLAG_COMPRESS)
	print("niveis da cidade: ", error_string(erro), " ", FileAccess.get_file_as_bytes(Cidade.NIVEIS).size() / 1024, " KB")
	get_tree().quit(0 if erro == OK else 1)


# --- Atlas ---------------------------------------------------------------------------------

## Do maior pro menor em ordem Z (quadradinhos de 128): potências de 2 encaixam sem sobra.
func _atlas(cheias: Dictionary) -> Dictionary:
	var folha := Image.create_empty(LADO, LADO, false, Image.FORMAT_RGB8)
	var lugar := {}
	var n := 0
	for lado in [512, 256, 128]:
		for tipo in cheias:
			if _lado(tipo, cheias[tipo]) != lado:
				continue
			var x := 0
			var y := 0
			for bit in 8:
				x |= ((n >> (bit * 2)) & 1) << bit
				y |= ((n >> (bit * 2 + 1)) & 1) << bit
			var canto := Vector2i(x, y) * 128
			if canto.x + lado > LADO or canto.y + lado > LADO:
				push_error("atlas cheio: " + str(tipo))
			var mat := (cheias[tipo] as Mesh).surface_get_material(0) as StandardMaterial3D
			var im := Image.load_from_file(ProjectSettings.globalize_path(mat.albedo_texture.resource_path))
			im.convert(Image.FORMAT_RGB8)
			im.resize(lado, lado, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(im, Rect2i(0, 0, lado, lado), canto)
			lugar[tipo] = Rect2(canto, Vector2(lado, lado))
			n += (lado / 128) * (lado / 128)
	folha.save_jpg(Cidade.ATLAS, 0.92)
	return lugar


static func _alto(m: Mesh) -> bool:
	return m.get_aabb().size.y > PREDIO


## Pixels de cada modelo no atlas: prédio 512, casa 256, miudeza (e o que só tem um) 128.
static func _lado(tipo: String, m: Mesh) -> int:
	if tipo in MIUDOS:
		return 128
	return 512 if _alto(m) and not tipo in ["estadio", "igreja_barroca"] else 256


static func _na_folha(m: ArrayMesh, r: Rect2) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for i in uv.size():
		if uv[i] != uv[i].clamp(Vector2.ONE * -0.01, Vector2.ONE * 1.01):
			push_warning("UV fora da textura: vai sair errado no atlas")
		uv[i] = (r.position + (uv[i] * r.size).clamp(Vector2.ONE, r.size - Vector2.ONE)) / LADO
	a[Mesh.ARRAY_TEX_UV] = uv
	return _malha_de(a)


# --- Modelos reduzidos ---------------------------------------------------------------------

func _reduzida(tipo: String, cheia: ArrayMesh, longe: bool) -> ArrayMesh:
	var a := cheia.surface_get_arrays(0)
	if tipo == "arvore":
		return _arvore_longe(a) if longe else _arvore(a)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var minimo := (3.0 if longe else 1.5) if _alto(cheia) else (1.2 if longe else 0.6)  # m²
	var fica := PackedInt32Array()
	var area := 0.0
	var total := 0.0
	for t in range(0, idx.size(), 3):
		var ab := v[idx[t + 1]] - v[idx[t]]
		var ac := v[idx[t + 2]] - v[idx[t]]
		var s := ab.cross(ac).length() / 2.0
		total += s
		# faixa comprida e fina (friso entre andares, beiral) também conta: é ela que dá a cor do prédio de longe
		var friso := maxf(ab.length(), maxf(ac.length(), (ab - ac).length())) >= FRISO and s >= (0.9 if longe else 0.25)
		if s >= minimo or friso:
			area += s
			fica.append_array(idx.slice(t, t + 3))
	if area > total * 0.65:
		return _compacta(a, fica)
	# feito de pecinhas (palmeira, guarda-sol...): simplifica
	return _compacta(a, _simplifica(a, 20 if longe else 90))


## O nível de detalhe mais leve com pelo menos `minimo` triângulos.
static func _simplifica(a: Array, minimo: int) -> PackedInt32Array:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(180.0, 60.0, [])
	var r: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		var n := im.get_surface_lod_indices(0, l)
		if n.size() >= minimo * 3:
			r = n
	return r


## Árvore: cada bola da copa vira um icosaedro do mesmo tamanho (as maiores), mais o tronco.
func _arvore(a: Array) -> ArrayMesh:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bolas := []
	var tronco := PackedInt32Array()
	for grupo: PackedInt32Array in _ilhas(a):
		var caixa := AABB(v[grupo[0]], Vector3.ZERO)
		for i in grupo:
			caixa = caixa.expand(v[i])
		if caixa.position.y < 0.3:
			tronco.append_array(grupo)
		else:
			bolas.append([caixa, grupo[0]])
	bolas.sort_custom(func(x, y): return x[0].get_volume() > y[0].get_volume())
	print("arvore: %d bolas, tronco %d tris" % [bolas.size(), tronco.size() / 3])
	var b := _compacta(a, tronco).surface_get_arrays(0)
	b = _compacta(b, _simplifica(b, 8)).surface_get_arrays(0)
	var pos: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = b[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = b[Mesh.ARRAY_TEX_UV]
	var ind: PackedInt32Array = b[Mesh.ARRAY_INDEX]
	b[Mesh.ARRAY_VERTEX] = pos
	b[Mesh.ARRAY_NORMAL] = nor
	b[Mesh.ARRAY_TEX_UV] = uv
	b[Mesh.ARRAY_INDEX] = ind
	for bola in bolas.slice(0, 4):
		_bola(b, (bola[0] as AABB).get_center(), (bola[0] as AABB).size * 0.53, (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[bola[1]])
	return _malha_de(b)


## De bem longe: a copa toda numa bola só e o tronco em dois triângulos cruzados.
func _arvore_longe(a: Array) -> ArrayMesh:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var copa := AABB()
	var tronco := AABB()
	var uv_copa := Vector2()
	var uv_tronco := Vector2()
	for grupo: PackedInt32Array in _ilhas(a):
		var caixa := AABB(v[grupo[0]], Vector3.ZERO)
		for i in grupo:
			caixa = caixa.expand(v[i])
		if caixa.position.y < 0.3:
			tronco = caixa
			uv_tronco = uvs[grupo[0]]
		else:
			copa = caixa if copa.size == Vector3.ZERO else copa.merge(caixa)
			uv_copa = uvs[grupo[0]]
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	var c := tronco.get_center()
	var m := tronco.size / 2.0
	b[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(c.x - m.x, 0, c.z), Vector3(c.x + m.x, 0, c.z), Vector3(c.x, copa.get_center().y, c.z),
		Vector3(c.x, 0, c.z - m.z), Vector3(c.x, 0, c.z + m.z), Vector3(c.x, copa.get_center().y, c.z)])
	b[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT])
	var uv := PackedVector2Array()
	uv.resize(6)
	uv.fill(uv_tronco)
	b[Mesh.ARRAY_TEX_UV] = uv
	b[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 3, 4, 5])
	_bola(b, copa.get_center(), copa.size * 0.5, uv_copa)
	return _malha_de(b)


## Junta um icosaedro (20 triângulos) nos arrays da malha.
static func _bola(b: Array, centro: Vector3, raio: Vector3, cor: Vector2) -> void:
	var pos: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = b[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = b[Mesh.ARRAY_TEX_UV]
	var ind: PackedInt32Array = b[Mesh.ARRAY_INDEX]
	var f := (1.0 + sqrt(5.0)) / 2.0
	var ico := [Vector3(-1, f, 0), Vector3(1, f, 0), Vector3(-1, -f, 0), Vector3(1, -f, 0), Vector3(0, -1, f), Vector3(0, 1, f),
		Vector3(0, -1, -f), Vector3(0, 1, -f), Vector3(f, 0, -1), Vector3(f, 0, 1), Vector3(-f, 0, -1), Vector3(-f, 0, 1)]
	var faces := [0, 5, 11, 0, 1, 5, 0, 7, 1, 0, 10, 7, 0, 11, 10, 1, 9, 5, 5, 4, 11, 11, 2, 10, 10, 6, 7, 7, 8, 1,
		3, 4, 9, 3, 2, 4, 3, 6, 2, 3, 8, 6, 3, 9, 8, 4, 5, 9, 2, 11, 4, 6, 10, 2, 8, 7, 6, 9, 1, 8]
	var base := pos.size()
	for p: Vector3 in ico:
		pos.append(centro + p.normalized() * raio)
		nor.append(p.normalized())
		uv.append(cor)
	for i in faces:
		ind.append(base + i)
	b[Mesh.ARRAY_VERTEX] = pos
	b[Mesh.ARRAY_NORMAL] = nor
	b[Mesh.ARRAY_TEX_UV] = uv
	b[Mesh.ARRAY_INDEX] = ind


## Lojas do rival e casa do jogador (nome do nó -> malha): ficam sozinhas, com o material delas.
func _medias() -> Dictionary:
	var r := {}
	var lojas: Node = (load(Cidade.LOJAS) as PackedScene).instantiate()
	for mi: MeshInstance3D in lojas.find_children("*", "MeshInstance3D", true, false):
		if str(mi.name).begins_with("predio_da_loja") or mi.mesh.get_surface_count() != 1:
			continue
		var a := mi.mesh.surface_get_arrays(0)
		var m := _compacta(a, _simplifica(a, Cidade.triangulos(mi.mesh) / 5))
		m.set_meta("tris_cheia", Cidade.triangulos(mi.mesh))  # modelo trocado depois: a Cidade ignora esta
		r[str(mi.name)] = m
	lojas.free()
	return r


# --- Junta por célula e por pedaço ---------------------------------------------------------

## pedaço -> {"tudo": malha do pedaço, Vector2i célula: malha}
func _celulas(pedacos: Dictionary, leves: Dictionary, longes: Dictionary) -> Dictionary:
	var r := {}
	var chao: Node3D = (load(Cidade.CHAO) as PackedScene).instantiate()
	var xf_cidade := Cidade._encaixe(chao)
	chao.free()
	var total := 0
	for id in pedacos:
		var centro := Cidade.centro_do_pedaco(pedacos[id])
		var juntas := {}
		for it in pedacos[id]["itens"]:
			var xf := Cidade.lugar_do_item(it)
			if not leves.has(str(it["tipo"])) or Cidade.no_lote(xf_cidade * xf.origin):
				continue
			for k in ["tudo", Cidade.celula(xf.origin, centro)]:
				if not juntas.has(k):
					juntas[k] = _nova()
				(juntas[k] as SurfaceTool).append_from((longes if k is String else leves)[str(it["tipo"])], 0, xf)
		r[id] = {}
		for k in juntas:
			r[id][k] = _malha_de((juntas[k] as SurfaceTool).commit_to_arrays(), Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		if juntas.has("tudo"):
			total += Cidade.triangulos(r[id]["tudo"])
	print("cidade leve inteira: %d triângulos" % total)
	return r


static func _nova() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Malha só com posição, normal, UV e índices (as juntas vão comprimidas: 16 bits por eixo, 3 mm).
static func _malha_de(a: Array, formato := 0) -> ArrayMesh:
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		b[k] = a[k]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, formato)
	return m


## Só os vértices que os índices usam.
static func _compacta(a: Array, idx: PackedInt32Array) -> ArrayMesh:
	var novo := {}
	var saida := PackedInt32Array()
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in idx:
		if not novo.has(i):
			novo[i] = novo.size()
			pos.append(a[Mesh.ARRAY_VERTEX][i])
			nor.append(a[Mesh.ARRAY_NORMAL][i])
			uv.append(a[Mesh.ARRAY_TEX_UV][i])
		saida.append(novo[i])
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = pos
	b[Mesh.ARRAY_NORMAL] = nor
	b[Mesh.ARRAY_TEX_UV] = uv
	b[Mesh.ARRAY_INDEX] = saida
	return _malha_de(b)


## Grupos de triângulos ligados por vértice na mesma posição.
static func _ilhas(a: Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var pai := PackedInt32Array()
	pai.resize(v.size())
	var por_pos := {}
	for i in v.size():
		pai[i] = por_pos.get_or_add(v[i].snappedf(0.01), i)
	for t in range(0, idx.size(), 3):
		for k in [1, 2]:
			var x := _raiz(pai, idx[t])
			var y := _raiz(pai, idx[t + k])
			if x != y:
				pai[y] = x
	var g := {}
	for t in range(0, idx.size(), 3):
		var x := _raiz(pai, idx[t])
		var grupo: PackedInt32Array = g.get(x, PackedInt32Array())
		grupo.append_array(idx.slice(t, t + 3))
		g[x] = grupo
	return g.values()


static func _raiz(pai: PackedInt32Array, i: int) -> int:
	while pai[i] != i:
		i = pai[i]
	return i


# --- Chão ----------------------------------------------------------------------------------

func _chao() -> Array:
	var raiz: Node = (load(Cidade.CHAO) as PackedScene).instantiate()
	var areas := {}
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh.get_surface_count() != 1:
			continue
		var mat := mi.mesh.surface_get_material(0) as StandardMaterial3D
		if mat.resource_name in CHAO_PROPRIO:
			continue
		var a := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var caixa := AABB(mi.transform * v[idx[t]], Vector3.ZERO)
			caixa = caixa.expand(mi.transform * v[idx[t + 1]]).expand(mi.transform * v[idx[t + 2]])
			var c := caixa.get_center()
			var k := Vector2i(floori((c.x + AREA_CHAO / 2.0) / AREA_CHAO), floori(c.z / AREA_CHAO))
			if maxf(caixa.size.x, caixa.size.z) > 120.0:
				k = Vector2i(999, 999)  # triângulo comprido (rua reta, areia): numa malha só dele, sempre junto
			if not areas.has(k):
				areas[k] = _nova()
			var st: SurfaceTool = areas[k]
			for j in 3:
				st.set_normal((mi.transform.basis * a[Mesh.ARRAY_NORMAL][idx[t + j]]).normalized())
				st.set_color(mat.albedo_color)
				st.add_vertex(mi.transform * v[idx[t + j]])
	raiz.free()
	var r := []
	for k in areas:
		(areas[k] as SurfaceTool).index()
		r.append((areas[k] as SurfaceTool).commit())
	return r
