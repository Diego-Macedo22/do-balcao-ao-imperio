extends Node
## Assa o que a cidade mostra de longe (nada disso é calculado no celular):
## - atlas: a textura de todos os modelos dos pedaços numa imagem só (Cidade.ATLAS);
## - leve: cada célula de 50 m numa malha só, com os modelos reduzidos, e cada pedaço de 200 m noutra,
##   com os modelos ainda mais simples (só aparece de longe);
## - lods: os níveis de detalhe automáticos de cada modelo inteiro (só os índices: os vértices são os do .glb);
## - media: as lojas do rival e a casa do jogador com ~1/4 dos triângulos;
## - chao: o chão de cor lisa numa malha só por área (cor no vértice, 1 material);
## - contato: a sombra no pé de cada parede e tronco, uma malha por pedaço, com o material do chão (a cidade
##   não projeta sombra; sem isto tudo parece solto do chão).
## Rode de novo quando um .glb da cidade ou o JSON dos pedaços mudar, depois do gerar_colisores_cidade
## (o --import é pro atlas):
## godot --headless res://tests/gerar_niveis_cidade.tscn && godot --headless --import
##
## Reduzir = ficar só com os triângulos grandes. As casas são caixas com muita moldurinha, vaso e telha
## solta: só paredes, telhado e vidros dão ~85% da área com ~3% dos triângulos, sem mexer na textura.

const Auditoria := preload("res://tests/auditoria_cidade.gd")
const AREA_CHAO := 300.0
const CONTATO := 0.8  # metros: até onde vai a sombra no pé da parede
const ESCURO := 0.62  # o tom encostado na parede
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
		leves[tipo] = _na_folha(_com_pe(tipo, _reduzida(tipo, cheias[tipo], false), cheias[tipo]), lugar[tipo])
		longes[tipo] = _na_folha(_com_pe(tipo, _reduzida(tipo, cheias[tipo], true), cheias[tipo]), lugar[tipo])
		print("leve %s %d -> %d -> %d" % [tipo, Cidade.triangulos(cheias[tipo]), Cidade.triangulos(leves[tipo]), Cidade.triangulos(longes[tipo])])
	var r := Resource.new()
	r.set_meta("lods", _lods(dados))
	r.set_meta("leve", _celulas(dados["pedacos"], leves, longes))
	r.set_meta("media", _medias())
	r.set_meta("chao", _chao())
	r.set_meta("contato", await _contato(dados))
	var erro := ResourceSaver.save(r, Cidade.NIVEIS, ResourceSaver.FLAG_COMPRESS)
	print("niveis da cidade: ", error_string(erro), " ", FileAccess.get_file_as_bytes(Cidade.NIVEIS).size() / 1024, " KB")
	get_tree().quit(0 if erro == OK else 1)


## {modelo: {vertices, tris, lods: {erro em metros: índices}}} pra Cidade._com_niveis.
func _lods(dados: Dictionary) -> Dictionary:
	var r := {}
	for tipo in dados["modelos"]:
		var c := str(dados["modelos"][tipo])
		var m := Cidade._malha(c) as ArrayMesh
		if m == null or m.get_surface_count() != 1:
			continue
		var a := m.surface_get_arrays(0)
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		im.generate_lods(60.0, 60.0, [])
		var niveis := {}
		var conta := []
		var total: int = a[Mesh.ARRAY_INDEX].size()
		var antes := total
		for l in im.get_surface_lod_count(0):
			var idx := im.get_surface_lod_indices(0, l)
			if idx.size() < 36 or idx.size() > antes * 0.8:
				continue
			antes = idx.size()
			niveis[im.get_surface_lod_size(0, l)] = idx
			conta.append("%d a %.2f m" % [idx.size() / 3, im.get_surface_lod_size(0, l)])
		if im.get_surface_arrays(0)[Mesh.ARRAY_VERTEX].size() != a[Mesh.ARRAY_VERTEX].size():
			push_error("generate_lods mexeu nos vértices de " + str(tipo))
			continue
		print("lods %s %d -> %s" % [tipo, total / 3, conta])
		if not niveis.is_empty():
			r[str(c.get_file().get_basename())] = {"vertices": a[Mesh.ARRAY_VERTEX].size(), "tris": total / 3, "lods": niveis}
	return r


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


## Tirar os triângulos pequenos leva junto o rodapé (e os pilares da casa em palafita): de longe a casa
## ficava até 50 cm no ar. Põe de volta uma saia lisa em volta das formas de colisão, da cor do pé da parede.
func _com_pe(tipo: String, m: ArrayMesh, cheia: Mesh) -> ArrayMesh:
	if tipo in MIUDOS and tipo not in ["guarita", "posto_salva_vidas"]:
		return m
	var formas := []
	for f: Array in Cidade.medidas(tipo):
		if str(f[0]) == "p" or (f[0] == "b" and (f[3] - f[1]) * (f[4] - f[2]) > 3.0):
			formas.append(f)
	var a := cheia.surface_get_arrays(0)
	var base := float((Cidade.medidas(tipo)[0] as Array)[-2])
	var b := m.surface_get_arrays(0)
	var antes := _vaos_do_pe(a, cheia.get_aabb(), base)
	var agora := _vaos_do_pe(b, cheia.get_aabb(), base)
	var altura: float = agora[agora.size() * 9 / 10] + 0.08 if not agora.is_empty() else 0.0
	if agora.size() * 2 < antes.size() or formas.is_empty():  # ficou sem parede embaixo: os pilares inteiros
		formas = Cidade.medidas(tipo)
		altura = INF
	elif altura < 0.12:
		return m
	for f: Array in formas:
		var pts := PackedVector2Array()
		if str(f[0]) == "p":
			for p: Array in f[1]:
				pts.append(Vector2(p[0], p[1]))
		elif str(f[0]) == "b":
			pts = PackedVector2Array([Vector2(f[1], f[2]), Vector2(f[3], f[2]), Vector2(f[3], f[4]), Vector2(f[1], f[4])])
		else:
			continue
		_saia(b, pts, base, minf(base + altura, f[-1]), _cor_do_pe(a, pts, base))
	print("  pé de %s: +%d triângulos, %.2f m" % [tipo, (b[Mesh.ARRAY_INDEX].size() - m.surface_get_array_index_len(0)) / 3, altura])
	return _malha_de(b)


## A que altura começa cada parede, em ordem (0 = no chão).
static func _vaos_do_pe(a: Array, caixa: AABB, base: float) -> Array:
	var r := []
	for c in Auditoria.colunas(a, caixa)[2]:
		if c[4] < INF:
			r.append(maxf(0.0, c[3] - base))
	r.sort()
	return r


static func _saia(b: Array, pts: PackedVector2Array, y0: float, y1: float, cor: Vector2) -> void:
	var pos: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = b[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = b[Mesh.ARRAY_TEX_UV]
	var ind: PackedInt32Array = b[Mesh.ARRAY_INDEX]
	var meio := Vector2.ZERO
	for p in pts:
		meio += p / pts.size()
	for i in pts.size():
		var p := pts[i]
		var q := pts[(i + 1) % pts.size()]
		var n := (q - p).orthogonal().normalized()
		if n.dot(p - meio) < 0.0:
			n = -n
		var k := pos.size()
		for c in [Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y)]:
			pos.append(c)
			nor.append(Vector3(n.x, 0, n.y))
			uv.append(cor)
		ind.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	b[Mesh.ARRAY_VERTEX] = pos
	b[Mesh.ARRAY_NORMAL] = nor
	b[Mesh.ARRAY_TEX_UV] = uv
	b[Mesh.ARRAY_INDEX] = ind


## UV do ponto mais baixo da parede do modelo inteiro perto deste contorno: a cor do rodapé.
static func _cor_do_pe(a: Array, pts: PackedVector2Array, base: float) -> Vector2:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var melhor := INF
	var qual := 0
	for i in v.size():
		if v[i].y < base - 0.01 or v[i].y > base + 0.6 or absf(n[i].y) > 0.5:
			continue
		var perto := INF
		for k in pts.size():
			var p := Vector2(v[i].x, v[i].z)
			perto = minf(perto, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[k], pts[(k + 1) % pts.size()])))
		if perto + (v[i].y - base) < melhor:
			melhor = perto + (v[i].y - base)
			qual = i
	return a[Mesh.ARRAY_TEX_UV][qual]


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
			r[id][k] = _malha_de((juntas[k] as SurfaceTool).commit_to_arrays(), Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES, true)
		if juntas.has("tudo"):
			total += Cidade.triangulos(r[id]["tudo"])
	print("cidade leve inteira: %d triângulos" % total)
	return r


static func _nova() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Malha só com posição, normal, UV e índices (as juntas vão comprimidas: 16 bits por eixo, 3 mm).
static func _malha_de(a: Array, formato := 0, com_lods := false) -> ArrayMesh:
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		b[k] = a[k]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], _automaticos(b) if com_lods else {}, formato)
	return m


## Níveis automáticos de uma malha junta: a célula e o pedaço também vão ficando mais simples com a distância.
static func _automaticos(b: Array) -> Dictionary:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, b)
	im.generate_lods(60.0, 60.0, [])
	var r := {}
	if im.get_surface_arrays(0)[Mesh.ARRAY_VERTEX].size() != b[Mesh.ARRAY_VERTEX].size():
		return r
	for l in im.get_surface_lod_count(0):
		if im.get_surface_lod_indices(0, l).size() >= b[Mesh.ARRAY_INDEX].size() / 8:
			r[im.get_surface_lod_size(0, l) * Cidade.RIGOR] = im.get_surface_lod_indices(0, l)
	return r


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


# --- Sombra de contato ----------------------------------------------------------------------

## pedaço -> malha: uma faixa em volta de cada parede e tronco, da cor do chão ali, escura encostada e sumindo
## pra fora. As lojas do rival entram em "lojas".
func _contato(dados: Dictionary) -> Dictionary:
	var raiz: Node3D = (load(Cidade.CHAO) as PackedScene).instantiate()
	add_child(raiz)
	var xf_cidade := Cidade._encaixe(raiz)
	var cores := {}  # corpo -> cor do chão dele
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh.get_surface_count() != 1 or str(mi.name).begins_with("faixas"):
			continue
		var corpo := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		corpo.add_child(cs)
		corpo.transform = mi.transform
		raiz.add_child(corpo)
		cores[corpo] = (mi.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color
	await get_tree().physics_frame
	await get_tree().physics_frame
	var espaco := raiz.get_world_3d().direct_space_state
	var r := {}
	var tris := 0
	var grupos := {"lojas": dados["lojas"]}
	for id in dados["pedacos"]:
		grupos[id] = dados["pedacos"][id]["itens"]
	for id in grupos:
		var st := _nova()
		for it: Dictionary in grupos[id]:
			var tipo := str(it["nome"] if id == "lojas" else it["tipo"])
			var xf := Cidade.lugar_do_item(it)
			if Cidade.no_lote(xf_cidade * xf.origin) or tipo == "predio_da_loja" or (tipo in MIUDOS and tipo not in ["arvore", "palmeira", "guarita", "fonte"]):
				continue
			for pts: PackedVector2Array in _contornos(Cidade.medidas(tipo)):
				_faixa_escura(st, espaco, cores, xf, pts)
		st.index()
		r[id] = st.commit()
		if (r[id] as ArrayMesh).get_surface_count() == 0:
			r.erase(id)
			continue
		tris += Cidade.triangulos(r[id])
	raiz.queue_free()
	print("sombra de contato: %d triângulos" % tris)
	return r


## Contornos das formas de um modelo, já juntas (caixas encostadas viram um contorno só).
static func _contornos(formas: Array) -> Array:
	var juntos := []
	for f: Array in formas:
		var pts := PackedVector2Array()
		match str(f[0]):
			"c":
				for i in 6:
					pts.append(Vector2(f[1], f[2]) + Vector2.from_angle(TAU * i / 6.0) * float(f[3]))
			"p":
				for p: Array in f[1]:
					pts.append(Vector2(p[0], p[1]))
			"b":
				if (f[3] - f[1]) * (f[4] - f[2]) < 0.6:
					continue
				pts = PackedVector2Array([Vector2(f[1], f[2]), Vector2(f[3], f[2]), Vector2(f[3], f[4]), Vector2(f[1], f[4])])
		if Geometry2D.is_polygon_clockwise(pts):  # o merge devolve buraco como horário
			pts.reverse()
		var i := 0
		while i < juntos.size():
			var u := Geometry2D.merge_polygons(juntos[i], pts).filter(func(p): return not Geometry2D.is_polygon_clockwise(p))
			if u.size() == 1:
				pts = u[0]
				juntos.remove_at(i)
				i = 0
			else:
				i += 1
		juntos.append(pts)
	# fecha os cantinhos (vão entre arbusto e varanda, degraus da quina curva) e recua um pouco pra dentro:
	# o arbusto é redondo e a caixa dele não
	var r := []
	for pts: PackedVector2Array in juntos:
		if pts.size() == 6 and formas.size() == 1:  # tronco
			r.append(pts)
			continue
		for g in Geometry2D.offset_polygon(pts, 0.6, Geometry2D.JOIN_ROUND):
			for d in Geometry2D.offset_polygon(g, -0.72, Geometry2D.JOIN_MITER):
				if not Geometry2D.is_polygon_clockwise(d) and d.size() > 2:
					r.append(_sem_miudeza(d))
	return r


## Tira os vértices que quase não mudam o contorno.
static func _sem_miudeza(p: PackedVector2Array) -> PackedVector2Array:
	while p.size() > 4:
		var menor := 0.06  # m²
		var qual := -1
		for i in p.size():
			var a := p[(i + p.size() - 1) % p.size()]
			var s := absf((p[i] - a).cross(p[(i + 1) % p.size()] - a)) / 2.0
			if s < menor:
				menor = s
				qual = i
		if qual < 0:
			break
		p.remove_at(qual)
	return p


func _faixa_escura(st: SurfaceTool, espaco: PhysicsDirectSpaceState3D, cores: Dictionary, xf: Transform3D, pts: PackedVector2Array) -> void:
	var n := pts.size()
	var perto := []
	var longe := []
	var area := 0.0
	for i in n:
		area += pts[i].cross(pts[(i + 1) % n])
	for i in n:
		var a := (pts[i] - pts[(i + n - 1) % n]).normalized()
		var b := (pts[(i + 1) % n] - pts[i]).normalized()
		var fora := (a.orthogonal() + b.orthogonal()) * signf(area)
		fora = fora.normalized() / clampf(cos(a.angle_to(b) / 2.0), 0.6, 1.0) if fora.length() > 0.1 else b
		var dentro := _no_chao(espaco, cores, xf, pts[i] + fora * 0.02)
		if dentro.is_empty():
			return
		var vai := CONTATO
		var borda := {}
		for vez in 4:  # não pula o meio-fio: a faixa encolhe até caber na mesma altura
			borda = _no_chao(espaco, cores, xf, pts[i] + fora * vai)
			if not borda.is_empty() and absf(borda.y - dentro.y) < 0.03:
				break
			vai *= 0.5
			borda = {}
		if borda.is_empty():
			borda = _no_chao(espaco, cores, xf, pts[i] + fora * 0.03)
		perto.append([xf * Vector3(pts[i].x, 0, pts[i].y), dentro.y, (dentro.cor as Color) * ESCURO])
		var p := pts[i] + fora * vai
		longe.append([xf * Vector3(p.x, 0, p.y), dentro.y if borda.is_empty() else borda.y, dentro.cor if borda.is_empty() else borda.cor])
	if n > 6:  # o miolo também: aparece na quina da caixa de um arbusto redondo
		var tri := Geometry2D.triangulate_polygon(pts)
		for t in range(0, tri.size(), 3):
			var ordem := [tri[t], tri[t + 1], tri[t + 2]]
			if Vector3(perto[ordem[2]][0] - perto[ordem[0]][0]).cross(Vector3(perto[ordem[1]][0] - perto[ordem[0]][0])).y < 0.0:
				ordem.reverse()
			for k in ordem:
				st.set_normal(Vector3.UP)
				st.set_color(Color(perto[k][2], 1.0))
				st.add_vertex(Vector3(perto[k][0].x, perto[k][1] + 0.02, perto[k][0].z))
	for i in n:
		var j := (i + 1) % n
		var quad := [perto[i], perto[j], longe[j], perto[i], longe[j], longe[i]]
		var lado := Vector3(longe[j][0] - perto[i][0]).cross(Vector3(perto[j][0] - perto[i][0])).y
		if lado < 0.0:  # de costas a luz bate por baixo e a faixa toda escurece
			quad.reverse()
		for c in quad:
			st.set_normal(Vector3.UP)
			st.set_color(Color(c[2], 1.0))
			st.add_vertex(Vector3(c[0].x, c[1] + 0.02, c[0].z))


func _no_chao(espaco: PhysicsDirectSpaceState3D, cores: Dictionary, xf: Transform3D, p: Vector2) -> Dictionary:
	var q := xf * Vector3(p.x, 0, p.y)
	var raio := PhysicsRayQueryParameters3D.create(Vector3(q.x, 3, q.z), Vector3(q.x, -2, q.z))
	raio.hit_back_faces = true
	var hit := espaco.intersect_ray(raio)
	return {} if hit.is_empty() else {"y": (hit["position"] as Vector3).y, "cor": cores[hit["collider"]]}
