class_name Aparencia
extends RefCounted
## A cara do jogador: corpo (rosto e cabelo), pele, cabelo, camisa, calça, sapato e avental. A escolha fica em Jogo.aparencia
## ({} = o de sempre). Os bonecos usam uma paleta em quadrados: trocar a cor é repintar o quadrado de cada parte.

const CORPOS := {
	"mina": ["funcionario_cozinheiro", "funcionario_garcom_f", "funcionario_atendente"],
	"masculino": ["funcionario_cozinheiro_m", "funcionario_garcom", "funcionario_atendente_m"]}
## Quadrados da paleta (coluna de 8, linha de 4) que pintam cada parte, por malha.
const PARTES := {
	"funcionario_cozinheiro": {"body": {"camisa": [[7, 3]], "calca": [[2, 0]], "sapato": [[1, 0]], "pele": [[2, 2]]}, "head": {"pele": [[2, 2]], "cabelo": [[3, 3]]}},
	"funcionario_garcom_f": {"body": {"camisa": [[1, 3], [7, 3]], "calca": [[2, 0]], "sapato": [[1, 0]], "pele": [[2, 2]]}, "head": {"pele": [[2, 2]], "cabelo": [[0, 2]]}},
	"funcionario_atendente": {"body": {"camisa": [[0, 3]], "calca": [[2, 0]], "sapato": [[1, 0]], "pele": [[2, 2]]}, "head": {"pele": [[2, 2]], "cabelo": [[0, 2]]}},
	"funcionario_cozinheiro_m": {"body": {"camisa": [[7, 2]], "calca": [[2, 0]], "sapato": [[1, 0]], "pele": [[2, 2]]}, "head": {"pele": [[2, 2]], "cabelo": [[0, 2], [1, 2]]}},
	"funcionario_garcom": {"body": {"camisa": [[0, 1]], "calca": [[2, 0]], "sapato": [[1, 0]], "pele": [[2, 2]]}, "head": {"camisa": [[0, 1]], "pele": [[2, 2]], "cabelo": [[0, 2]]}},
	"funcionario_atendente_m": {"body": {"camisa": [[4, 2]], "calca": [[2, 0]], "sapato": [[1, 0]], "pele": [[1, 2]]}, "head": {"pele": [[1, 2]], "cabelo": [[3, 3]]}}}
const CORES := {
	"pele": ["#F7D3B5", "#EEB993", "#D9986C", "#B5714A", "#8A5138", "#5E3626"],
	"cabelo": ["#2B2730", "#5B3A29", "#A3542E", "#E07B3C", "#F0C45A", "#C9C6CF", "#D9698A", "#5B6BD0", "#3E9A78"],
	"camisa": ["#FFFFFF", "#E4572E", "#F2B33D", "#3E9A78", "#2F7FD6", "#6A4BD8", "#D9698A", "#3A3D4A"],
	"calca": ["#3A3D4A", "#4A62B8", "#7A5A40", "#C9B48A", "#6A4BD8", "#8A2F3A"],
	"sapato": ["#FAF5EB", "#352E31", "#975538", "#AF3143", "#305D91", "#43AC81"],
	"avental": ["#FFF1D6", "#FFFFFF", "#D9512F", "#2F7FD6", "#3E8A5E", "#1E1E24", "#D9698A", "#F2B33D"]}
const ORDEM := ["pele", "cabelo", "camisa", "calca", "sapato", "avental"]

# A mesma paleta dos seis GLBs, importada sem compressão de GPU (inclusive no Android).
const PALETA := preload("res://assets/personagens/funcionario_cozinheiro_colormap.png")
static var _bases := {}  # malha original -> [malha simples, malha detalhada, imagem com as peças separadas]
static var _nuas := {}  # malha da cabeça -> a mesma sem o boné
static var _cabecas := {}  # malha da cabeça -> malha com os olhos num quadrado só deles


static func corpo_id(personagem: String, ap: Dictionary) -> String:
	var l: Array = CORPOS.get(personagem, CORPOS["mina"])
	return l[clampi(int(ap.get("corpo", 0)), 0, l.size() - 1)]


## O boneco do jogador, vestido. `personagem` "mina" ou "masculino".
static func boneco(personagem := Jogo.personagem, ap: Dictionary = Jogo.aparencia) -> Node3D:
	var id := corpo_id(personagem, ap)
	var no := Visuais.modelo("personagem", id, "", Vector3(0.5, 1.4, 0.5), {"personalizar": true, "forma": "capsula", "cor": Color("#E4572E")})
	pintar(no, id, GuardaRoupa.cores_da_roupa(ap))
	GuardaRoupa.vestir(no, ap)
	return no


static func pintar(corpo: Node3D, id: String, ap: Dictionary) -> void:
	# boné, chapéu e bandeja são da função, não da pessoa: o chapéu do jogador é o do vestiário
	for n in ["bone", "bandeja", "chapeu_base", "chapeu_topo", "cracha"]:
		var no := corpo.find_child(n, true, false) as Node3D
		if no != null:
			no.visible = false
	var av := corpo.find_child("Avental", true, false) as Node3D
	if av != null:
		av.visible = not ap.get("avental_fora", false)
		var cor := str(ap.get("avental", ""))
		if cor != av.get_meta("tinta", ""):
			av.set_meta("tinta", cor)
			Avental.trocar_cor(corpo, id.trim_prefix("funcionario_").get_slice("_", 0), Color(cor) if cor != "" else Color.TRANSPARENT)
	if not PARTES.has(id):
		return
	for malha: String in ["body", "head"]:
		var mi := corpo.find_child(malha + "-mesh", true, false) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var cores := {}
		for parte: String in PARTES[id][malha]:
			if ap.has(parte):
				cores[parte] = ap[parte]
		if not mi.has_meta("cores") or mi.get_meta("cores") != cores:
			pintar_malha(mi, id, malha, cores, mi.get_meta("original", mi.mesh))
			mi.set_meta("cores", cores)
	Roupa.vestir(corpo)


static func pintar_malha(mi: MeshInstance3D, id: String, malha: String, ap: Dictionary, original: Mesh) -> void:
	# O modelo assado perde o material de propósito. A referência é sempre a malha original.
	mi.set_meta("original", original)
	var base := original.surface_get_material(0) as StandardMaterial3D
	if base == null:
		return
	var img: Image
	if malha == "head":
		mi.mesh = _sem_bone(_olhos_a_parte(original)) if id == "funcionario_garcom" else _olhos_a_parte(original)
		img = _imagem()
	else:
		if not _bases.has(original):
			_bases[original] = _preparar(original)
		var dados: Array = _bases[original]
		mi.set_meta("malha_crua", dados[0])
		mi.set_meta("vestida", dados[1])
		img = dados[2].duplicate()
	var m: StandardMaterial3D
	if not mi.has_meta("pintura"):
		m = base.duplicate()
		mi.set_meta("pintura", m)
	else:
		m = mi.get_meta("pintura")
	mi.set_surface_override_material(0, m)
	_pintar_imagem(img, PARTES[id][malha], ap)
	if m.albedo_texture is ImageTexture and m.albedo_texture != base.albedo_texture:
		(m.albedo_texture as ImageTexture).update(img)
	else:
		m.albedo_texture = ImageTexture.create_from_image(img)


static var _fonte: Image


static func _imagem() -> Image:
	if _fonte == null:
		_fonte = PALETA.get_image()
		_fonte.clear_mipmaps()
		_fonte.convert(Image.FORMAT_RGB8)
	return _fonte.duplicate()


# Calçado e calça dividem quadrados com camisa, pele e cinto. Copiar o degradê para
# casas livres e deslocar os UVs da peça inteira, antes da subdivisão e dos LODs.
static func _preparar(original: Mesh) -> Array:
	var arr := original.surface_get_arrays(0)
	var sep := Roupa.pecas(arr)
	var img := _imagem()
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var deslocamentos := {}
	for i in sep[1].size():
		var p: Dictionary = sep[1][i]
		var c: AABB = p.caixa
		if c.end.y > 0.36 or (c.position.x <= 0 and c.end.x >= 0):
			continue
		var destino := 0
		if p.tri == 25:
			destino = 3  # a sola também pode compartilhar a cor da pele
		elif p.tri in [29, 54]:
			destino = 1
		elif p.tri in [28, 38]:
			destino = 2
		else:
			continue
		var origem := Vector2i(int(p.q) % 8, int(p.q) / 8)
		var alvo := Vector2i(destino, 0)
		var tamanho := Vector2i(64, 128)
		img.blit_rect(img, Rect2i(origem * tamanho, tamanho), alvo * tamanho)
		deslocamentos[i] = Vector2(alvo - origem) / Vector2(8, 4)
	for i in uv.size():
		uv[i] += deslocamentos.get(sep[0][i], Vector2.ZERO)
	arr[Mesh.ARRAY_TEX_UV] = uv
	var simples := ArrayMesh.new()
	simples.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	simples.surface_set_material(0, original.surface_get_material(0))
	var detalhada := ModelosProntos.ler("jogador|" + original.resource_path) as ArrayMesh
	if detalhada == null:
		detalhada = Roupa._fazer(original, PALETA, uv)
	return [simples, detalhada, img]


static func _pintar_imagem(img: Image, partes: Dictionary, ap: Dictionary) -> void:
	var lx := img.get_width() / 8
	var ly := img.get_height() / 4
	img.fill_rect(Rect2i(0, 0, lx, ly), Color("#2E2A33"))  # os olhos
	for p: String in partes:
		if not ap.has(p):
			continue
		for q: Array in partes[p]:
			_repintar(img, Rect2i(int(q[0]) * lx, int(q[1]) * ly, lx, ly), Color(str(ap[p])))


## Troca a cor do quadrado guardando o degradê dele (a coluna da direita escurece pra baixo).
static func _repintar(img: Image, r: Rect2i, cor: Color) -> void:
	var topo := 0.01
	for y in 8:
		topo = maxf(topo, img.get_pixel(r.position.x + r.size.x - 4, r.position.y + 1 + y * (r.size.y - 2) / 8).get_luminance())
	for y in r.size.y:
		for lado in 2:
			var x := r.position.x + lado * r.size.x / 2
			var l := img.get_pixel(x + 3, r.position.y + y).get_luminance() / topo
			var c := cor.darkened(clampf((1.0 - l) * 0.55, 0.0, 0.45))
			img.fill_rect(Rect2i(x, r.position.y + y, r.size.x / 2, 1), c)


## Olhos e boca dividem o quadrado com o cabelo escuro: passam pro primeiro quadrado, que ninguém usa.
static func _olhos_a_parte(malha: Mesh) -> Mesh:
	if _cabecas.has(malha):
		return _cabecas[malha]
	var nova := ArrayMesh.new()
	for s in malha.get_surface_count():
		var arr := malha.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		if uv.size() == v.size():
			for i in v.size():
				if int(uv[i].x * 8.0) == 3 and int(uv[i].y * 4.0) == 3 and absf(v[i].z - 0.28) < 0.012 and v[i].y > 0.66 and v[i].y < 0.92 and absf(v[i].x) < 0.23:
					uv[i] = Vector2(0.06, 0.12)
			arr[Mesh.ARRAY_TEX_UV] = uv
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		nova.surface_set_material(s, malha.surface_get_material(s))
	_cabecas[malha] = nova
	_cabecas[nova] = nova
	return nova


## O garçom veio com o boné modelado na própria cabeça (o cabelo está inteiro por baixo). No jogador o chapéu é o do vestiário:
## saem a copa (quadrado 0,1), o emblema (0,3) e a aba preta (3,3, na altura do boné: os olhos ficam mais embaixo).
static func _sem_bone(malha: Mesh) -> Mesh:
	if _nuas.has(malha):
		return _nuas[malha]
	var nova := ArrayMesh.new()
	for s in malha.get_surface_count():
		var arr := malha.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var quadrado := func(i: int) -> Vector2i: return Vector2i(int(uv[i].x * 8.0), int(uv[i].y * 4.0))
		var pe := INF  # onde o boné começa
		for i in uv.size():
			if quadrado.call(i) == Vector2i(0, 1):
				pe = minf(pe, v[i].y)
		var fica := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var q: Vector2i = quadrado.call(idx[t])
			var alto := minf(v[idx[t]].y, minf(v[idx[t + 1]].y, v[idx[t + 2]].y))
			if q == Vector2i(0, 1) or q == Vector2i(0, 3) or (q == Vector2i(3, 3) and alto > pe - 0.2):
				continue
			fica.append_array([idx[t], idx[t + 1], idx[t + 2]])
		arr[Mesh.ARRAY_INDEX] = fica
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		nova.surface_set_material(s, malha.surface_get_material(s))
	_nuas[malha] = nova
	_nuas[nova] = nova
	return nova


static func sortear() -> Dictionary:
	var r := {"corpo": randi() % 3}
	for p in ORDEM:
		r[p] = (CORES[p] as Array).pick_random()
	return r
