class_name Aparencia
extends RefCounted
## A cara do jogador: corpo (rosto e cabelo), pele, cabelo, camisa, calça, sapato e avental. A escolha fica em Jogo.aparencia
## ({} = o de sempre). Os bonecos usam uma paleta em quadrados: trocar a cor é repintar o quadrado de cada parte.

const CORPOS := {
	"mina": ["funcionario_cozinheiro", "funcionario_garcom_f", "funcionario_atendente"],
	"masculino": ["funcionario_cozinheiro_m", "funcionario_garcom", "funcionario_atendente_m"]}
## Quadrados da paleta (coluna de 8, linha de 4) que pintam cada parte, por malha.
const PARTES := {
	"funcionario_cozinheiro": {"body": {"camisa": [[7, 3]], "calca": [[3, 3]], "sapato": [[2, 3]], "pele": [[2, 2]]}, "head": {"pele": [[2, 2]], "cabelo": [[3, 3]]}},
	"funcionario_garcom_f": {"body": {"camisa": [[1, 3], [7, 3]], "sapato": [[3, 3]], "pele": [[2, 2]]}, "head": {"pele": [[2, 2]], "cabelo": [[0, 2]]}},
	"funcionario_atendente": {"body": {"camisa": [[0, 3]], "calca": [[2, 1]], "sapato": [[3, 3]], "pele": [[2, 2]]}, "head": {"pele": [[2, 2]], "cabelo": [[0, 2]]}},
	"funcionario_cozinheiro_m": {"body": {"camisa": [[7, 2]], "calca": [[0, 1]], "sapato": [[0, 2]], "pele": [[2, 2]]}, "head": {"pele": [[2, 2]], "cabelo": [[0, 2], [1, 2]]}},
	"funcionario_garcom": {"body": {"camisa": [[0, 1]], "calca": [[3, 3]], "sapato": [[1, 3]], "pele": [[2, 2]]}, "head": {"camisa": [[0, 1]], "pele": [[2, 2]], "cabelo": [[0, 2]]}},
	"funcionario_atendente_m": {"body": {"camisa": [[4, 2]], "calca": [[0, 1]], "sapato": [[0, 3]], "pele": [[1, 2]]}, "head": {"pele": [[1, 2]], "cabelo": [[3, 3]]}}}
const CORES := {
	"pele": ["#F7D3B5", "#EEB993", "#D9986C", "#B5714A", "#8A5138", "#5E3626"],
	"cabelo": ["#2B2730", "#5B3A29", "#A3542E", "#E07B3C", "#F0C45A", "#C9C6CF", "#D9698A", "#5B6BD0", "#3E9A78"],
	"camisa": ["#FFFFFF", "#E4572E", "#F2B33D", "#3E9A78", "#2F7FD6", "#6A4BD8", "#D9698A", "#3A3D4A"],
	"calca": ["#3A3D4A", "#4A62B8", "#7A5A40", "#C9B48A", "#6A4BD8", "#8A2F3A"],
	"avental": ["#FFF1D6", "#FFFFFF", "#D9512F", "#2F7FD6", "#3E8A5E", "#1E1E24", "#D9698A", "#F2B33D"]}
const ORDEM := ["pele", "cabelo", "camisa", "calca", "avental"]

static var _prontos := {}  # chave -> [material do corpo, material da cabeça]
static var _nuas := {}  # malha da cabeça -> a mesma sem o boné
static var _cabecas := {}  # malha da cabeça -> malha com os olhos num quadrado só deles


static func corpo_id(personagem: String, ap: Dictionary) -> String:
	var l: Array = CORPOS.get(personagem, CORPOS["mina"])
	return l[clampi(int(ap.get("corpo", 0)), 0, l.size() - 1)]


## O boneco do jogador, vestido. `personagem` "mina" ou "masculino".
static func boneco(personagem := Jogo.personagem, ap: Dictionary = Jogo.aparencia) -> Node3D:
	var id := corpo_id(personagem, ap)
	var no := Visuais.modelo("personagem", id, "", Vector3(0.5, 1.4, 0.5), {"forma": "capsula", "cor": Color("#E4572E")})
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
	if av != null and ap.get("avental_fora", false):
		av.visible = false
	elif ap.has("avental"):
		Avental.trocar_cor(corpo, id.trim_prefix("funcionario_").get_slice("_", 0), Color(str(ap["avental"])))
	if not PARTES.has(id):
		return
	for malha: String in ["body", "head"]:
		var mi := corpo.find_child(malha + "-mesh", true, false) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		if malha == "head":
			mi.mesh = _sem_bone(_olhos_a_parte(mi.mesh)) if id == "funcionario_garcom" else _olhos_a_parte(mi.mesh)
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if m != null and m.albedo_texture != null and m.albedo_texture.get_width() == 512:
				mi.set_surface_override_material(s, _material(id, malha, ap, m))
	Roupa.vestir(corpo)


static func _material(id: String, malha: String, ap: Dictionary, base: StandardMaterial3D) -> StandardMaterial3D:
	var partes: Dictionary = PARTES[id][malha]
	var chave := id + malha
	for p: String in partes:
		chave += "|" + str(ap.get(p, ""))
	if _prontos.has(chave):
		return _prontos[chave]
	var img := base.albedo_texture.get_image().duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGB8)
	var lx := img.get_width() / 8
	var ly := img.get_height() / 4
	img.fill_rect(Rect2i(0, 0, lx, ly), Color("#2E2A33"))  # os olhos
	for p: String in partes:
		if not ap.has(p):
			continue
		for q: Array in partes[p]:
			_repintar(img, Rect2i(int(q[0]) * lx, int(q[1]) * ly, lx, ly), Color(str(ap[p])))
	var m := base.duplicate() as StandardMaterial3D
	m.albedo_texture = ImageTexture.create_from_image(img)
	_prontos[chave] = m
	return m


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
