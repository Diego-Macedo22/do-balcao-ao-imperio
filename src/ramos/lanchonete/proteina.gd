class_name Proteina
extends RefCounted
## O "recheio" do lanche que vai no fogo: carne (chapa), frango e linguiça (frigideira no fogão),
## peixe empanado (fritadeira). Cores de cru/pronto/queimado e o visual de cada um.
## Com o modelo da Marin (`frango_file`, `linguica_aberta`, `peixe_empanado`, com malhas
## `carne_cima`/`carne_baixo`) usa o dela; sem, monta um placeholder bonitinho em código.

const ONDE := {"carne": "chapa", "ovo": "chapa", "frango": "fogao", "linguica": "fogao", "peixe": "fritadeira", "salsicha": "fogao"}
const MODELO := {"frango": "frango_file", "linguica": "linguica_aberta", "peixe": "peixe_empanado", "salsicha": "salsicha_cru"}
const CORES := {
	"carne": [Color("#D98A80"), Color("#8A4A2A"), Color("#241812")],
	"frango": [Color("#F0C2B2"), Color("#D9A25A"), Color("#2E2016")],
	"linguica": [Color("#C8665E"), Color("#93412A"), Color("#2A1A14")],
	"peixe": [Color("#EFDDB4"), Color("#DB9234"), Color("#33231A")],
	"salsicha": [Color("#E08A7A"), Color("#B4532F"), Color("#3A2416")],
	"ovo": [Color("#E9EDE0"), Color("#FFFDF4"), Color("#3A2A1C")],
}
## Tamanho no fogo (largura, altura, profundidade), em metros.
const TAMANHO := {
	"carne": Vector3(0.2, 0.05, 0.2),
	"frango": Vector3(0.2, 0.04, 0.15),
	"linguica": Vector3(0.2, 0.04, 0.12),
	"peixe": Vector3(0.2, 0.035, 0.12),
	"salsicha": Vector3(0.205, 0.025, 0.03),
	"ovo": Vector3(0.17, 0.03, 0.17),
}


static func eh(ing: String) -> bool:
	return ONDE.has(ing)


## Onde os ingredientes desse prato vão ao fogo ("chapa", "fogao", "fritadeira"). Loja sem um deles não vende o prato.
static func fogos(ingredientes: Array) -> Array:
	var r: Array = []
	for ing in ingredientes:
		if ONDE.has(ing) and not r.has(ONDE[ing]):
			r.append(ONDE[ing])
	return r


static func onde(ing: String) -> String:
	return str(ONDE.get(ing, ""))


static func cor_crua(ing: String) -> Color:
	return CORES.get(ing, CORES["carne"])[0]


static func cor_pronta(ing: String) -> Color:
	return CORES.get(ing, CORES["carne"])[1]


static func cor_queimada(ing: String) -> Color:
	return CORES.get(ing, CORES["carne"])[2]


static func cor_do_ponto(ing: String, ponto: String) -> Color:
	match ponto:
		"cru": return cor_crua(ing)
		"queimado": return cor_queimada(ing)
	return cor_pronta(ing)


## Cor de um lado depois de `s` segundos no fogo (lado = tempo pra ficar pronto).
static func cor_do_lado(ing: String, s: float, lado: float, margem_s: float) -> Color:
	if s < lado:
		return cor_crua(ing).lerp(cor_pronta(ing), s / lado)
	if s <= lado + margem_s:
		return cor_pronta(ing).lerp(cor_pronta(ing).darkened(0.3), (s - lado) / margem_s)
	return cor_queimada(ing)


## Peça crua pra ir pro fogo (a cor muda com `pintar`). Carne fica com a chapa (Visuais.carne).
static func criar(ing: String) -> Node3D:
	if ing == "ovo":
		return OvoFrito.criar()
	var t: Vector3 = TAMANHO.get(ing, TAMANHO["carne"])
	var id := str(MODELO.get(ing, ""))
	if id != "" and Visuais.existe("produto", id, Jogo.ramo):
		return Visuais.modelo("produto", id, Jogo.ramo, t, {"cru": true})
	var raiz := Node3D.new()
	raiz.name = "Proteina_" + ing
	match ing:
		"linguica":
			# linguiça aberta ao meio: duas metades lado a lado, com a parte cortada pra baixo
			for k in 2:
				var metade := _gomo(Vector3(t.x, t.y, t.z * 0.46))
				metade.position.z = (k - 0.5) * t.z * 0.52
				raiz.add_child(metade)
		"peixe":
			raiz.add_child(_lados(_caixa_redonda(Vector3(t.x, t.y / 2.0, t.z)), t.y))
		_:
			raiz.add_child(_lados(_oval(Vector3(t.x, t.y / 2.0, t.z)), t.y))
	return raiz


## Pinta os lados (carne_cima/carne_baixo); peças de uma malha só pegam a mistura.
static func pintar(no: Node, cima: Color, baixo: Color) -> void:
	var malhas := no.find_children("*", "MeshInstance3D", true, false)
	for mi in malhas:
		var nome := str(mi.name)
		var cor := cima.lerp(baixo, 0.25)
		if nome.begins_with("carne_cima"):
			cor = cima
		elif nome.begins_with("carne_baixo"):
			cor = baixo
		(mi as MeshInstance3D).material_override = Visuais.material(Chapa._arredondar(cor))


## Pronta pra mostrar (mão, lanche): já na cor do ponto.
static func visual(ing: String, ponto: String) -> Node3D:
	if ing == "salsicha":  # modelos do Duet por ponto (cru, pronto, queimado)
		return Pratos.modelo("salsicha_" + Pratos.ponto_do_modelo(ponto))
	if ing == "carne":
		return Visuais.carne(ponto, TAMANHO["carne"], cor_crua(ing), cor_pronta(ing), cor_queimada(ing))
	if ing == "ovo":
		var o := OvoFrito.criar()
		OvoFrito.cozinhar(o, 0.0 if ponto == "cru" else 1.0, ponto)
		return o
	var no := criar(ing)
	var cor := cor_do_ponto(ing, ponto)
	pintar(no, cor, cor.darkened(0.08))
	return no


# --- Placeholders --------------------------------------------------------------------

## Duas metades empilhadas (baixo e cima), pra cada lado ter a sua cor.
static func _lados(molde: Mesh, altura: float) -> Node3D:
	var raiz := Node3D.new()
	for k in 2:
		var mi := MeshInstance3D.new()
		mi.name = "carne_baixo" if k == 0 else "carne_cima"
		mi.mesh = molde
		mi.position.y = altura * (0.25 + 0.5 * k)
		raiz.add_child(mi)
	return raiz


static func _oval(t: Vector3) -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = 14
	c.rings = 1
	return _escalada(c, t)


static func _caixa_redonda(t: Vector3) -> Mesh:
	var c := CapsuleMesh.new()  # deitada: filé comprido com as pontas arredondadas
	c.radius = 0.5
	c.height = t.x / t.z
	c.radial_segments = 12
	c.rings = 2
	var m := _escalada(c, Vector3(t.z, t.y, t.z), Vector3(0, 0, PI / 2.0))
	return m


static func _gomo(t: Vector3) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.name = "carne_cima"
	var c := CapsuleMesh.new()
	c.radius = 0.5
	c.height = t.x / t.z
	c.radial_segments = 10
	c.rings = 2
	mi.mesh = _escalada(c, Vector3(t.z, t.y, t.z), Vector3(0, 0, PI / 2.0))
	mi.position.y = t.y / 2.0
	return mi


## Assa escala/rotação na malha (assim o pai pode girar e pular sem distorcer).
static func _escalada(m: PrimitiveMesh, escala: Vector3, giro := Vector3.ZERO) -> Mesh:
	var st := SurfaceTool.new()
	st.create_from(m, 0)
	var arr := st.commit_to_arrays()
	var b := Basis.from_euler(giro)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var normais: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in verts.size():
		var v := b * verts[i]
		verts[i] = v * escala
		normais[i] = ((b * normais[i]) / escala).normalized()
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normais
	arr[Mesh.ARRAY_TANGENT] = null
	var saida := ArrayMesh.new()
	saida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return saida
