class_name ModeloMercadoria
extends RefCounted
## O desenho de um produto nas cores dele e a arrumação das unidades numa vaga do móvel.
## O modelo é um por tipo, com `pintura` (cor principal) e `detalhe` (segunda cor) em branco: aqui a cor vira cor de
## vértice, e o móvel inteiro com a mercadoria dá um desenho só (Expositor), seja qual for a mistura de produtos.

const VAZIO := Vector3(0.2, 0.2, 0.2)
const ERRO_ATRAS := 0.008  # m: a unidade de trás do cabide vai na malha simples, ninguém vê a diferença

static var _malhas: Dictionary = {}  # "tipo|cor|cor" -> ArrayMesh


## Malha do produto na cor `c` (com os níveis de detalhe). `dobrado`: a peça de roupa dobrada em cima da mesa.
static func malha(id: String, c: int, dobrado := false) -> Mesh:
	var cores := Mercadoria.cor(id, c)
	return malha_tipo("dobrada" if dobrado else str(Mercadoria.produto(id).get("tipo", "")), cores[0], cores[1])


## Já foi montada? (a primeira vez lê o modelo do disco)
static func tem_malha(id: String, c: int, dobrado := false) -> bool:
	var cores := Mercadoria.cor(id, c)
	return _malhas.has(_chave("dobrada" if dobrado else str(Mercadoria.produto(id).get("tipo", "")), cores[0], cores[1]))


static func _chave(tipo: String, c1: Color, c2: Color) -> String:
	return "%s|%s|%s" % [tipo, c1.to_html(false), c2.to_html(false)]


## O ramo que vende esse tipo: o de agora ou, no computador de outra loja da rede, o dono dele.
static func _ramo_do_tipo(tipo: String) -> String:
	if not Dados.varejo.get(Jogo.ramo, {}).get("tipos", {}).has(tipo):
		for r: String in Dados.varejo:
			if (Dados.varejo[r]["tipos"] as Dictionary).has(tipo):
				return r
	return Jogo.ramo if Dados.varejo.has(Jogo.ramo) else Campeonato.RAMO


static func malha_tipo(tipo: String, c1: Color, c2: Color) -> Mesh:
	var chave := _chave(tipo, c1, c2)
	if _malhas.has(chave):
		return _malhas[chave]
	var base := Visuais.modelo("produto", tipo, _ramo_do_tipo(tipo), VAZIO, {"cor": c1})
	var mi := base.get_node_or_null("Mesh") as MeshInstance3D
	if mi == null:
		for x in base.find_children("*", "MeshInstance3D", true, false):
			mi = x
			break
	_malhas[chave] = _tingir(mi.mesh, c1, c2) if mi != null else BoxMesh.new()
	base.free()
	return _malhas[chave]


## `malha` com as superfícies de pintura e detalhe nas cores pedidas (cor de vértice).
static func _tingir(m: Mesh, c1: Color, c2: Color) -> Mesh:
	var nova := ArrayMesh.new()
	var lods: Array = m.get_meta("lods", [])
	var guardados: Array = []
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s)
		var comp := Visuais.componente_do_material(mat)
		var arr := m.surface_get_arrays(s)
		if comp in ["pintura", "detalhe"]:
			var cor := (c1 if comp == "pintura" else c2).srgb_to_linear()
			var n := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var tinha: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var cores := PackedColorArray()
			cores.resize(n)
			for i in n:
				cores[i] = (cor * tinha[i].srgb_to_linear()).linear_to_srgb() if tinha.size() == n else cor.linear_to_srgb()
			arr[Mesh.ARRAY_COLOR] = cores
			arr[Mesh.ARRAY_TEX_UV] = null
			mat = Visuais._material_paleta_unico()
		elif comp == "madeira":  # o cabide
			arr[Mesh.ARRAY_TEX_UV] = null
		var ld: Dictionary = lods[s] if s < lods.size() else {}
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], ld)
		nova.surface_set_material(nova.get_surface_count() - 1, mat)
		guardados.append(ld)
	nova.set_meta("lods", guardados)
	return nova


## Um produto solto, pra mão, pra foto do catálogo e pra vitrine da tela.
static func criar(id: String, c := 0, dobrado := false) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Produto"
	var mi := MeshInstance3D.new()
	mi.mesh = malha(id, c, dobrado)
	raiz.add_child(mi)
	return raiz


## Foto pro catálogo: "prod:<id>:<cor>".
static func da_foto(chave: String) -> Node3D:
	var a := chave.split(":")
	return criar(a[1], int(a[2]) if a.size() > 2 else 0)


static func foto(id: String, c := 0) -> String:
	return "prod:%s:%d" % [id, c]


# --- Na vaga --------------------------------------------------------------------------------------

## As posições (no espaço do móvel) das `n` unidades de um tipo numa vaga. `v`: [x, y, z, giro].
static func lugares(v: Array, arruma: String, n: int, m: Mesh, largura: float) -> Array[Transform3D]:
	var r: Array[Transform3D] = []
	var base := Transform3D(Basis(Vector3.UP, deg_to_rad(float(v[3]))), Vector3(v[0], v[1], v[2]))
	var t := m.get_aabb().size
	match arruma:
		"fila":  # lado a lado; o que não cabe vai atrás
			var cabem := maxi(int((largura + 0.02) / maxf(t.x + 0.015, 0.05)), 1)
			for i in n:
				var col := i % cabem
				var fileira := i / cabem
				var na_fila := mini(n - fileira * cabem, cabem)
				r.append(base * Transform3D(Basis.IDENTITY, Vector3((col - (na_fila - 1) / 2.0) * minf(t.x + 0.02, largura / cabem), 0, -fileira * (t.z + 0.01))))
		"fundo":  # uma atrás da outra, a da frente é a que se vê
			var passo := clampf(t.z * 0.45, 0.022, 0.05)
			for i in n:
				r.append(base * Transform3D(Basis.IDENTITY, Vector3(0, 0, (n - 1) * passo / 2.0 - i * passo)))
		"arara":  # de lado no cano: vê a manga, e a primeira vira um pouco pra frente
			for i in n:
				var gira := deg_to_rad(78.0 if i > 0 else 58.0)
				r.append(base * Transform3D(Basis(Vector3.UP, gira), Vector3((i - (n - 1) / 2.0) * minf(largura / maxf(n, 1.0), 0.062), 0, 0)))
		"pilha":
			for i in n:
				r.append(base * Transform3D(Basis(Vector3.UP, 0.05 * sin(i * 2.4)), Vector3(0, i * maxf(t.y * 0.9, 0.02), 0)))
		"monte":  # banca de ofertas: jogado, mas sempre do mesmo jeito
			for i in n:
				var a := i * 2.4
				var raio := 0.03 + 0.045 * (i % 4)
				r.append(base * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.25 * sin(i * 1.7)), Vector3(cos(a) * raio, 0.035 * (i / 3), sin(a) * raio)))
		_:
			if n > 0:
				r.append(base)
	return r
