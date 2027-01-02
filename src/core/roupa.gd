class_name Roupa
## O corpo dos personagens: cada peça da roupa com o material dela, feita em cima da malha que o modelo já tem.
## - Separa as peças: o corpo é montado de pedaços soltos que se repetem (mão, manga, punho, tronco, cinto, fivela, perna, barra, sapato,
##   sola). O que cada um é sai da forma e do lugar (_o_que_e), nunca só da cor: cinto marrom e pele morena usam o mesmo quadrado da paleta.
## - Só o pano e o sapato ganham volume: cada triângulo vira quatro, curvados pela normal dos vizinhos (triângulos PN). Cinto, fivela,
##   suspensório, bolsa e pele ficam com a forma do modelo.
## - Mede de cada ponto até a beirada da peça: é de lá que o roupa.gdshader tira barra, pesponto, punho e ruga.
## O desenho é um material só por paleta, e a paleta é a mesma em quase todo mundo. Na qualidade Baixa vale o modelo original.

const SOMBRA := "res://src/core/roupa.gdshader"
const DETALHE := "res://assets/texturas/materiais/detalhe.png"
const GRUPO := "gente_vestida"
enum {PELE, ALGODAO, JEANS, LA, MALHA, COURO, BORRACHA, METAL, LISO}

static var _malhas := {}  # impressão da malha -> malha pronta
static var _por_malha := {}  # malha original -> impressão
static var _prontas := {}  # malha original -> a que veio assada (ModelosProntos) ou null
static var _materiais := {}  # textura -> ShaderMaterial
static var _paletas := {}  # conteúdo da imagem -> a textura que todos usam
static var _da_textura := {}  # textura -> a compartilhada


static var desligar := false  # pra medir quanto custa (tests/prints_gente.gd)


static func ligada() -> bool:
	return Graficos.qualidade != "desempenho" and not desligar


## Veste o corpo recém-montado (ou repintado). Pode chamar de novo à vontade.
static func vestir(no: Node3D) -> void:
	if not Graficos.mudou.is_connected(_mudou):
		Graficos.mudou.connect(_mudou)
	for nome: String in ["head-mesh", "body-mesh"]:
		var mi := no.find_child(nome, true, false) as MeshInstance3D
		if mi != null and mi.mesh != null:
			_dividir_paleta(mi)
	var corpo := no.find_child("body-mesh", true, false) as MeshInstance3D
	var av := no.find_child("Avental", true, false) as MeshInstance3D
	if av != null and av.skin != null:
		av.add_to_group(GRUPO)
		_aplicar(av)
	if corpo == null or corpo.mesh == null or corpo.skin == null:
		return
	corpo.add_to_group(GRUPO)
	if not corpo.has_meta("malha_crua"):
		corpo.set_meta("malha_crua", corpo.mesh)
	_aplicar(corpo)


static func _aplicar(corpo: MeshInstance3D) -> void:
	if not corpo.has_meta("malha_crua"):  # avental: a cor vem nos vértices
		corpo.material_override = material(null) if ligada() else null
		return
	var crua: Mesh = corpo.get_meta("malha_crua")
	var base := corpo.get_surface_override_material(0) as StandardMaterial3D
	if base == null:
		base = crua.surface_get_material(0) as StandardMaterial3D
	if not ligada() or base == null or base.albedo_texture == null:
		corpo.mesh = crua
		corpo.material_override = null
		return
	if corpo.has_meta("vestida"):
		corpo.mesh = corpo.get_meta("vestida")
		if not corpo.has_meta("tecido"):
			var tecido := material(null).duplicate() as ShaderMaterial
			tecido.set_shader_parameter("paleta", base.albedo_texture)
			corpo.set_meta("tecido", tecido)
		corpo.material_override = corpo.get_meta("tecido")
		return
	var m := malha(crua, base.albedo_texture)
	if m == null:
		return
	corpo.mesh = m
	corpo.material_override = material(base.albedo_texture)


const PASSO := {"andando": 0.55, "correndo": 1.0, "feliz": 0.4, "bravo": 0.3}

## A animação trocou: barra, punho e saia do avental balançam conforme o corpo se mexe (o resto é no shader).
static func mexer(no: Node, animacao: String) -> void:
	var quanto: float = PASSO.get(animacao, 0.0)
	for nome: String in ["body-mesh", "Avental"]:
		var mi := no.find_child(nome, true, false) as MeshInstance3D
		if mi != null and mi.material_override is ShaderMaterial:
			mi.set_instance_shader_parameter("andar", quanto)


## O perfil gráfico mudou: todo mundo troca na hora.
static func _mudou(_q: String) -> void:
	for c in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(GRUPO):
		_aplicar(c)


static func material(tex: Texture2D) -> ShaderMaterial:
	if not _materiais.has(tex):
		var m := ShaderMaterial.new()
		m.shader = load(SOMBRA)
		if tex != null:
			m.set_shader_parameter("paleta", tex)
		m.set_shader_parameter("detalhe", load(DETALHE))
		m.set_shader_parameter("tamanho", Visuais.ESCALA_PERSONAGEM)
		_materiais[tex] = m
	return _materiais[tex]


## Cada .glb trouxe a própria cópia da mesma paleta de 512 × 512: aqui todos passam a usar uma só.
static func _dividir_paleta(mi: MeshInstance3D) -> void:
	for s in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
		if m == null or m.albedo_texture == null or m.albedo_texture.get_width() != 512:
			continue
		var t := m.albedo_texture
		if not _da_textura.has(t):
			var k: Variant = ModelosProntos.dado("paleta|" + t.resource_path)  # no aparelho, reler a imagem trava
			if k == null:
				k = str(hash(t.get_image().get_data()))
			_da_textura[t] = _paletas.get_or_add(k, t)
		m.albedo_texture = _da_textura[t]


# --- A malha --------------------------------------------------------------------------------------------

static func malha(crua: Mesh, tex: Texture2D) -> ArrayMesh:
	if not _prontas.has(crua):
		_prontas[crua] = ModelosProntos.ler("roupa|" + crua.resource_path) as ArrayMesh
	if _prontas[crua] != null:
		return _prontas[crua]
	if not _por_malha.has(crua):
		var a := crua.surface_get_arrays(0)
		_por_malha[crua] = hash([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_BONES]])
	var k: int = _por_malha[crua]
	if not _malhas.has(k):
		_malhas[k] = _fazer(crua, tex)
	return _malhas[k]


static func _quad(uv: Vector2) -> int:
	return clampi(int(uv.y * 4.0), 0, 3) * 8 + clampi(int(uv.x * 8.0), 0, 7)


## Separa a malha nas peças soltas: [peça de cada vértice, [{"q", "caixa", "tri"}]].
static func pecas(arr: Array) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var no := PackedInt32Array()
	var pai := PackedInt32Array()
	var nos := {}
	for i in v.size():
		var k := [Vector3i((v[i] * 2000.0).round()), _quad(uv[i])]
		if not nos.has(k):
			nos[k] = pai.size()
			pai.append(pai.size())
		no.append(nos[k])
	for t in range(0, idx.size(), 3):
		for e in 2:
			var a := no[idx[t + e]]
			var b := no[idx[t + e + 1]]
			while pai[a] != a:
				a = pai[a]
			while pai[b] != b:
				b = pai[b]
			pai[a] = b
	var num := {}
	var lista := []
	var de := PackedInt32Array()
	for i in v.size():
		var r := no[i]
		while pai[r] != r:
			r = pai[r]
		if not num.has(r):
			num[r] = lista.size()
			lista.append({"q": _quad(uv[i]), "caixa": AABB(v[i], Vector3.ZERO), "tri": 0})
		var p: int = num[r]
		de.append(p)
		lista[p]["caixa"] = (lista[p]["caixa"] as AABB).expand(v[i])
	for t in range(0, idx.size(), 3):
		lista[de[idx[t]]]["tri"] += 1
	return [de, lista]


## Diz o que é cada peça e põe nela "mat" e "volume" (arredonda ou fica firme). As peças se repetem em todos os modelos, então o número de
## triângulos é uma boa pista: mão 30, sola 25, sapato 29 (ou 54 inteiro), perna 38, barra da calça e punho 28, meia ou canela 16, alça 12.
static func _o_que_e(lista: Array, img: Image) -> void:
	var pele := -1
	var tronco := -1
	var calca := {}  # cores da calça
	var praia := false  # modelos de praia: paleta própria (usa a linha de cima, vazia nos outros) e estampa em pedaços
	var maos := []  # neles a pele é tudo que tem a cor da mão
	var descalco := false
	var fivela := false
	var maior := 0.0
	for p: Dictionary in lista:
		var c: AABB = p["caixa"]
		p["lado"] = c.position.x > 0.0 or c.end.x < 0.0
		p["fora"] = maxf(absf(c.position.x), absf(c.end.x))
		if p["lado"] and p["tri"] == 30 and _clara_de_pele(_cor(img, p["q"])):
			pele = p["q"]
		if not p["lado"] and c.position.z > 0.10 and c.size.x < 0.16 and c.size.y > 0.05 and c.size.z > 0.03 and c.position.y < 0.34 and c.end.y < 0.46:
			fivela = true
		praia = praia or p["q"] < 8
		if p["fora"] > 0.60:
			maos.append(_cor(img, p["q"]))
	var de_luva := pele < 0
	for p: Dictionary in lista:
		var c: AABB = p["caixa"]
		if de_luva and p["tri"] <= 3 and c.size.z < 0.01 and c.end.y > 0.54 and c.size.x < 0.25 and _clara_de_pele(_cor(img, p["q"])):
			pele = p["q"]
		if not p["lado"] and c.size.x > 0.3 and c.size.y > 0.14 and c.size.y * c.size.x > maior:
			maior = c.size.y * c.size.x
			tronco = p["q"]
		if p["lado"] and p["fora"] < 0.30 and p["tri"] == 28 and c.end.y < 0.27:
			calca[p["q"]] = true
		if p["tri"] == 25 and p["q"] == pele:
			descalco = true
	for p: Dictionary in lista:
		if p["lado"] and p["fora"] < 0.30 and p["tri"] == 38 and (p["q"] != pele or calca.has(pele)):
			calca[p["q"]] = true
	for p: Dictionary in lista:
		var c: AABB = p["caixa"]
		var q: int = p["q"]
		var t: int = p["tri"]
		var de_pele := q == pele
		if praia:
			var x := _cor(img, q)
			de_pele = maos.any(func(m: Color): return absf(x.h - m.h) < 0.035 and absf(x.s - m.s) < 0.22 and absf(x.v - m.v) < 0.30)
		var perna: bool = p["lado"] and p["fora"] < 0.30 and c.end.y < 0.37
		var mat := LISO
		var volume := false
		if p["lado"] and (t == 30 or (praia and p["fora"] > 0.58)):  # mão ou luva
			var x := _cor(img, q)
			mat = PELE if de_pele or t != 30 else ALGODAO if x.s < 0.2 and x.v > 0.7 else COURO
		elif praia and (de_pele or c.position.y < 0.05):
			mat = PELE
		elif praia:
			mat = _pano_de(_cor(img, q), false)
		elif de_pele and t == 8 and not p["lado"]:  # barriga de fora
			mat = PELE
		elif perna and t == 25:
			mat = PELE if descalco else BORRACHA
			volume = not descalco
		elif perna and t == 29:
			mat = PELE if descalco else COURO
			volume = not descalco
		elif perna and t == 54:
			mat = COURO
			volume = true
		elif perna and t == 16:  # canela de fora, ou meia
			mat = PELE if de_pele else ALGODAO
			volume = not de_pele
		elif p["lado"] and t == 12 and c.size.x < 0.10:
			if c.size.y > 0.15 and p["fora"] < 0.19:  # alça: do macacão é pano, suspensório é couro
				mat = _pano_de(_cor(img, q), true) if calca.has(q) else COURO
			else:  # coldre, bolsinha
				mat = COURO
		elif perna:
			mat = PELE if de_pele and not calca.has(q) else _pano_de(_cor(img, q), q != tronco)
			volume = mat != PELE
		elif not p["lado"] and c.size.y < 0.14 and c.size.x > 0.34 and c.position.y > 0.17 and c.position.y < 0.40:  # em volta da cintura
			if t == 28 and q == tronco and not fivela:  # barra da própria blusa
				mat = _pano_de(_cor(img, q), false)
				volume = true
			elif t == 28 and calca.has(q) and not de_pele and not fivela:  # cós da calça
				mat = _pano_de(_cor(img, q), true)
			elif t >= 10:
				mat = COURO  # cinto
			else:
				mat = _pano_de(_cor(img, q), false)
		elif c.size.z < 0.01 and c.position.z > 0.05:  # desenho chapado no peito: decote, camisa de baixo, gravata
			mat = PELE if de_pele else _pano_de(_cor(img, q), false)
		elif not p["lado"] and c.size.x > 0.30 and c.position.y > 0.17:  # tronco
			mat = PELE if de_pele else _pano_de(_cor(img, q), false)
			volume = not de_pele and t >= 13
		elif c.position.z > 0.10 and c.size.x < 0.14 and c.size.y < 0.14:  # fivela, botão, distintivo
			mat = METAL
		elif c.position.z > 0.10 and not p["lado"]:  # laço, lenço, gravata com volume
			mat = ALGODAO
		elif p["lado"] and p["fora"] < 0.62 and c.position.y > 0.24 and t >= 18 and t <= 38:  # manga e punho
			mat = PELE if de_pele else _pano_de(_cor(img, q), false)
			volume = not de_pele
		elif p["fora"] < 0.33 and c.position.y > 0.05:  # pedaço de estampa do tronco ou da perna
			mat = PELE if de_pele else _pano_de(_cor(img, q), false)
		p["mat"] = mat
		p["volume"] = volume


static func _cor(img: Image, q: int) -> Color:
	return img.get_pixel(int((q % 8 + 0.25) * img.get_width() / 8.0), int((q / 8 + 0.3) * img.get_height() / 4.0))


static func _clara_de_pele(c: Color) -> bool:
	return c.h < 0.11 and c.s > 0.10 and c.s < 0.72 and c.v > 0.4


## De que pano: brim azul embaixo, lã nos tons fechados, malha nas cores vivas, algodão no resto.
static func _pano_de(c: Color, embaixo: bool) -> int:
	if embaixo:
		return JEANS if c.h > 0.55 and c.h < 0.72 and c.s > 0.25 else ALGODAO
	if (c.s < 0.25 and c.v < 0.5) or (c.h > 0.6 and c.h < 0.76 and c.s < 0.45 and c.v < 0.75):
		return LA
	return MALHA if c.s > 0.45 else ALGODAO


static func _fazer(crua: Mesh, tex: Texture2D, uv_jogador := PackedVector2Array()) -> ArrayMesh:
	var arr := crua.surface_get_arrays(0)
	var ov: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var on: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ouv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var oi: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var ob: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var ow: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var nb := ob.size() / ov.size()
	var img := tex.get_image()
	if img.is_compressed():
		img = img.duplicate()
		img.decompress()
	var sep := pecas(arr)
	var de_peca: PackedInt32Array = sep[0]
	var lista: Array = sep[1]
	_o_que_e(lista, img)
	if not uv_jogador.is_empty():
		ouv = uv_jogador
	# 1. solda: no que arredonda, um vértice por lugar; no que é firme, a quina do modelo continua
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var lugar := PackedInt32Array()  # vértice -> ponto no espaço
	var peca := PackedInt32Array()
	var pesos := []  # vértice -> {osso: peso}
	var pontos := {}
	var chaves := {}
	var de := PackedInt32Array()
	for i in ov.size():
		var ponto := Vector3i((ov[i] * 2000.0).round())
		var p: int = pontos.get_or_add(ponto, pontos.size())
		var w := {}
		for b in nb:
			if ow[i * nb + b] > 0.001:
				w[ob[i * nb + b]] = ow[i * nb + b]
		var mole: bool = lista[de_peca[i]]["volume"]
		var c := [p, de_peca[i], Vector2i((ouv[i] * 512.0).round()), w.keys(), Vector3i.ZERO if mole else Vector3i((on[i] * 50.0).round())]
		if not chaves.has(c):
			chaves[c] = v.size()
			v.append(ov[i])
			n.append(on[i])
			uv.append(ouv[i])
			lugar.append(p)
			peca.append(de_peca[i])
			pesos.append(w)
		de.append(chaves[c])
	var idx := PackedInt32Array()
	for t in range(0, oi.size(), 3):
		var a := de[oi[t]]
		var b := de[oi[t + 1]]
		var c := de[oi[t + 2]]
		if lugar[a] != lugar[b] and lugar[b] != lugar[c] and lugar[a] != lugar[c]:
			idx.append_array([a, b, c])
	# 2. normal macia: média dos triângulos moles em volta, pelo ângulo
	var macia := _normais(v, lugar, peca, lista, idx, pontos.size())
	# 3. beirada de cada peça: aresta que só tem um triângulo dela
	var arestas := {}
	var firme := {}  # arestas de peça firme: o vizinho mole não pode curvar ali, senão abre fresta
	for t in range(0, idx.size(), 3):
		for e in 3:
			var i := idx[t + e]
			var j := idx[t + (e + 1) % 3]
			var par := Vector2i(mini(lugar[i], lugar[j]), maxi(lugar[i], lugar[j]))
			var k := Vector3i(par.x, par.y, peca[i])
			if arestas.has(k):
				arestas[k] = null
			else:
				arestas[k] = [v[i], v[j]]
			if not lista[peca[i]]["volume"]:
				firme[par] = true
	var beiradas := {}  # peça -> [[a, b]]
	for k: Vector3i in arestas:
		if arestas[k] != null:
			(beiradas.get_or_add(k.z, []) as Array).append(arestas[k])
	# 4. cada triângulo mole vira quatro, curvado
	var meio := {}
	var novo := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var da: Dictionary = lista[peca[idx[t]]]
		if not da["volume"]:
			novo.append_array([idx[t], idx[t + 1], idx[t + 2]])
			continue
		var m := PackedInt32Array()
		for e in 3:
			var a := idx[t + e]
			var b := idx[t + (e + 1) % 3]
			var k := mini(a, b) * 65536 + maxi(a, b)
			if not meio.has(k):
				var curva := (v[a] + v[b]) * 0.5
				if not firme.has(Vector2i(mini(lugar[a], lugar[b]), maxi(lugar[a], lugar[b]))):
					var na := macia[lugar[a]]
					var nn := macia[lugar[b]]
					var d := v[b] - v[a]
					curva -= (na * d.dot(na) - nn * d.dot(nn)) * 0.125  # ponto do meio do triângulo PN
					var c: AABB = da["caixa"]
					curva.z = minf(curva.z, c.end.z)  # não engole o que está colado na frente (decote, botão)
					if da["mat"] == BORRACHA or da["mat"] == COURO:
						curva.y = maxf(curva.y, c.position.y)  # a sola continua no chão
				meio[k] = v.size()
				v.append(curva)
				n.append(Vector3.ZERO)
				uv.append((uv[a] + uv[b]) * 0.5)
				lugar.append(pontos.get_or_add([mini(lugar[a], lugar[b]), maxi(lugar[a], lugar[b])], pontos.size()))
				peca.append(peca[a])
				var w := {}
				for o: Dictionary in [pesos[a], pesos[b]]:
					for osso: int in o:
						w[osso] = float(w.get(osso, 0.0)) + float(o[osso]) * 0.5
				pesos.append(w)
			m.append(meio[k])
		novo.append_array([idx[t], m[0], m[2], m[0], idx[t + 1], m[1], m[2], m[1], idx[t + 2], m[0], m[1], m[2]])
	macia = _normais(v, lugar, peca, lista, novo, pontos.size())
	# 5. o que o shader precisa saber de cada ponto
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var bones := PackedInt32Array()
	var w4 := PackedFloat32Array()
	for i in v.size():
		var p: Dictionary = lista[peca[i]]
		var caixa: AABB = p["caixa"]
		var d := 1.0
		for s: Array in beiradas.get(peca[i], []):
			var ab: Vector3 = s[1] - s[0]
			var f := clampf((v[i] - s[0]).dot(ab) / maxf(ab.length_squared(), 0.0000001), 0.0, 1.0)
			d = minf(d, v[i].distance_squared_to(s[0] + ab * f))
		d = sqrt(d)
		var solto := 0.0
		if p["volume"]:
			n[i] = macia[lugar[i]]
			if p["mat"] < COURO and p["tri"] == 28:  # só a barra e o punho são soltos
				if p["lado"] and p["fora"] > 0.30:
					solto = smoothstep(0.3, 1.0, (absf(v[i].x) - (p["fora"] - caixa.size.x)) / caixa.size.x) * 0.6
				else:
					solto = smoothstep(0.8, 0.0, (v[i].y - caixa.position.y) / caixa.size.y) * (0.5 if p["lado"] else 1.0)
		c0.append_array([v[i].x, v[i].y, v[i].z, p["mat"]])
		c1.append_array([d, solto, fposmod(int(p["q"]) * 0.37 + ov.size() * 0.113, 1.0), 1.0 if p["volume"] else 0.0])
		var l := []
		for o: int in pesos[i]:
			l.append([pesos[i][o], o])
		l.sort_custom(func(x, y): return x[0] > y[0])
		var soma := 0.0
		for k in mini(4, l.size()):
			soma += l[k][0]
		for k in 4:
			bones.append(l[k][1] if k < l.size() else 0)
			w4.append(l[k][0] / soma if k < l.size() else 0.0)
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	r[Mesh.ARRAY_VERTEX] = v
	r[Mesh.ARRAY_NORMAL] = n
	r[Mesh.ARRAY_TEX_UV] = uv
	r[Mesh.ARRAY_CUSTOM0] = c0
	r[Mesh.ARRAY_CUSTOM1] = c1
	r[Mesh.ARRAY_BONES] = bones
	r[Mesh.ARRAY_WEIGHTS] = w4
	r[Mesh.ARRAY_INDEX] = novo
	var out := ArrayMesh.new()
	# de longe volta pros triângulos do modelo (os mesmos vértices, só que menos)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r, [], {0.012: idx} if idx.size() < novo.size() else {}, FORMATO)
	out.surface_set_material(0, crua.surface_get_material(0))
	return out


## Acrescenta nos dados de uma malha já colorida (avental e o que vai costurado nele) o que o shader precisa saber.
## `partes`: [[primeiro vértice, matéria, se a barra balança]], em ordem.
static func completar(dados: Array, partes: Array) -> void:
	var v: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var p := 0
	for i in v.size():
		while p + 1 < partes.size() and i >= partes[p + 1][0]:
			p += 1
		c0.append_array([v[i].x, v[i].y, v[i].z, partes[p][1]])
		c1.append_array([1.0, clampf((0.32 - v[i].y) / 0.16, 0.0, 1.0) * 0.7 if partes[p][2] else 0.0, 0.3, 0.7 if partes[p][2] else 0.0])
	dados[Mesh.ARRAY_CUSTOM0] = c0
	dados[Mesh.ARRAY_CUSTOM1] = c1


const FORMATO := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)


static func _normais(v: PackedVector3Array, lugar: PackedInt32Array, peca: PackedInt32Array, lista: Array, idx: PackedInt32Array, total: int) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(total)
	for t in range(0, idx.size(), 3):
		if not lista[peca[idx[t]]]["volume"]:
			continue
		var a := v[idx[t]]
		var b := v[idx[t + 1]]
		var c := v[idx[t + 2]]
		var f := (c - a).cross(b - a)
		if f.length_squared() < 0.00000000001:
			continue
		f = f.normalized()
		n[lugar[idx[t]]] += f * (b - a).angle_to(c - a)
		n[lugar[idx[t + 1]]] += f * (a - b).angle_to(c - b)
		n[lugar[idx[t + 2]]] += f * (a - c).angle_to(b - c)
	for i in total:
		n[i] = n[i].normalized() if n[i].length_squared() > 0.0000001 else Vector3.UP
	return n
