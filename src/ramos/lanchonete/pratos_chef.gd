class_name PratosChef
extends RefCounted
## Pratos da Estação do Chef (sopa, peixe, bacon, prato feito e asinhas com molho). Tudo que muda de um pra outro
## está em data/ramos.json → chef: os passos (cada um é um minijogo), o lugar de cada coisa no prato e os tempos.
## lanche = {"tipo": "lanche", "chef": true, "prato": "sopa"|"peixe"|"bacon"|"pf"|"asinhas_molho", "receita", "ingredientes",
##           "arranjo": {ing: [x, z]}, "pontos_carne": [...], "mira": [nota de cada minijogo], ...}

const ESCALA := 1.3  # comida em escala real num mundo chibi: a mesma dos outros pratos do Duet
const FUNDO_PRATO := 0.010
const MODELO := {"arroz": "arroz_monte", "feijao": "feijao_monte", "farofa": "farofa_monte", "salada": "salada_monte",
	"ovo": "ovo_frito", "limao": "limao_metade", "cenoura": "cenoura_inteira", "batata": "batata_inteira",
	"abobora": "abobora_pedaco", "macarrao": "macarrao_punhado", "bacon": "bacon_tira_pronto", "bife": "bife_pronto",
	"tilapia": "tilapia_pronto", "asinha": "asinha_pronto"}
const TAM := {"arroz": Vector3(0.116, 0.045, 0.1), "feijao": Vector3(0.116, 0.035, 0.1), "tilapia": Vector3(0.24, 0.04, 0.1),
	"bife": Vector3(0.124, 0.022, 0.094), "bacon": Vector3(0.2, 0.012, 0.046)}
const LOUCA := {"sopa": ["tigela_sopa", Vector3(0.2, 0.075, 0.2)], "bacon": ["cesta_papel", Vector3(0.2, 0.05, 0.15)],
	"asinhas_molho": ["tigela_asinhas", Vector3(0.26, 0.1, 0.26)]}
const COR_CALDO := {"sopa_legumes": Color("#D98A35"), "canja": Color("#E8C56A")}
const COR_BBQ := Color("#7A2A17")


static func config() -> Dictionary:
	return Dados.ramo(Jogo.ramo).get("chef", {})


static func cfg(chave: String, padrao: float) -> float:
	return float(config().get("ajustes", {}).get(chave, padrao))


static func tipo_da_receita(id: String) -> String:
	var p := Pratos.prato_da_receita(id)
	return p if (config().get("passos", {}) as Dictionary).has(p) else ""


## Em que móvel esse prato sai (a peça do catálogo).
static func estacao_da_receita(id: String) -> String:
	return str(Dados.ramo(Jogo.ramo).get("cardapio", {}).get(id, {}).get("estacao", PratosMundo.ESTACAO_PADRAO)) if eh_receita(id) else ""


static func eh_receita(id: String) -> bool:
	return tipo_da_receita(id) != ""


static func eh_lanche(lanche: Dictionary) -> bool:
	return bool(lanche.get("chef", false))


static func passos(tipo: String) -> Array:
	return config().get("passos", {}).get(tipo, [])


## Lugar de cada coisa no prato raso (m, a partir do meio).
static func lugares(id_receita: String) -> Dictionary:
	return config().get("lugares", {}).get(id_receita, {})


static func ingredientes(id_receita: String) -> Array:
	return Dados.ramo(Jogo.ramo).get("cardapio", {}).get(id_receita, {}).get("ingredientes", [])


static func modelo(ing: String, estado := "") -> Node3D:
	var mundo := PratosMundo.ingrediente(ing)
	if not mundo.is_empty() and estado == "":
		var t: Array = mundo["tam"]
		var util: bool = str(mundo["modelo"]).begins_with("loja:")
		return Visuais.modelo("loja" if util else "produto", str(mundo["modelo"]).trim_prefix("loja:"), "lanchonete", Vector3(t[0], t[1], t[2]), {"cor": Color(str(mundo["cor"]))})
	var id := str(MODELO.get(ing, ing))
	if estado != "":
		id = id.trim_suffix("_pronto") + "_" + estado
	return Visuais.modelo("produto", id, "lanchonete", TAM.get(ing, Vector3(0.08, 0.035, 0.07)),
		{"cor": Color(str(Dados.produtos.get(ing, {}).get("cor_placeholder", "#999999")))})


static func louca(tipo: String) -> Node3D:
	if PratosMundo.tem(tipo):
		return PratosMundo.louca(tipo)
	var l: Array = LOUCA.get(tipo, ["prato_raso", Vector3(0.3, 0.025, 0.3)])
	return Visuais.modelo("produto", l[0], "lanchonete", l[1], {"forma": "cilindro", "cor": Color("#F4F1EA")})


static func _disco(raio: float, cor: Color, liso := 0.35) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = 0.002
	c.radial_segments = 32
	mi.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = liso
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func cor_caldo(id_receita: String) -> Color:
	var c := str(PratosMundo.receita(id_receita).get("caldo", ""))
	return Color(c) if c != "" else COR_CALDO.get(id_receita, Color("#D98A35"))


## Caldo de `raio` com os legumes boiando; `escala` encolhe os pedaços pra caber na tigela.
const DERRETE := ["leite_coco", "dende", "especiarias"]


static func caldo(id_receita: String, ings: Array, raio: float, escala: float) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Caldo"
	raiz.add_child(_disco(raio, cor_caldo(id_receita)))
	var boia := ings.filter(func(i): return i != "cheiro_verde")
	var n := boia.size()
	for k in n * 2:  # dois pedacinhos de cada
		var ang := k * TAU / (n * 2) + 0.4
		if boia[k % n] in DERRETE:  # líquido e tempero não boiam: viram mancha de cor no caldo
			var cor_ing := Color(str(Dados.produtos[boia[k % n]]["cor_placeholder"]))
			for j in 3:
				var mancha := _disco(raio * (0.15 - 0.035 * j), cor_ing.lerp(cor_caldo(id_receita), 0.35 + 0.15 * j))
				var am := ang + j * 0.22
				mancha.position = Vector3(cos(am), 0, sin(am)) * raio * (0.68 if k % 2 == 0 else 0.34) + Vector3(0, 0.0006 + 0.0003 * (k + j), 0)
				mancha.scale = Vector3(1.0, 1.0, 0.55)
				mancha.rotation.y = -am
				raiz.add_child(mancha)
			continue
		var v := PratosMundo.modelo_do_ingrediente(id_receita, str(boia[k % n]))
		v.position = Vector3(cos(ang), 0, sin(ang)) * raio * (0.62 if k % 2 == 0 else 0.4) + Vector3(0, -0.016 * escala, 0)
		v.rotation = Vector3(0.2, ang * 1.7, 0.15)
		# fatia de lanche (tomate, cebola) é grande demais pra boiar: encolhe até caber
		var maior := Vitrine.caixa_de(v).get_longest_axis_size() * escala
		v.scale = Vector3.ONE * escala * minf(1.0, raio * 0.48 / maxf(maior, 0.001))
		raiz.add_child(v)
	return raiz


## Verdinho picado por cima (ou sal): pontinhos numa MultiMesh.
static func pitadas(pontos: Array, cor: Color, lado := 0.006) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	b.size = Vector3(lado, 0.0015, lado * 0.6)
	b.material = Visuais.material(cor)
	mm.mesh = b
	mm.instance_count = pontos.size()
	for i in pontos.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4), pontos[i]))
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi


static func espalhar(n: int, raio: float, y: float, semente := 3) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var lista: Array = []
	for i in n:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * raio
		lista.append(Vector3(cos(a) * r, y + rng.randf() * 0.002, sin(a) * r))
	return lista


## O prato pronto: raiz com "Louca" e "Comida" (o cliente come a comida, a louça fica).
static func visual(lanche: Dictionary) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "PratoChef"
	var tudo := Node3D.new()
	tudo.scale = Vector3.ONE * ESCALA
	tudo.name = "Tudo"
	raiz.add_child(tudo)
	var tipo := str(lanche.get("prato", ""))
	var lou := louca(tipo)
	lou.name = "Louca"
	tudo.add_child(lou)
	var com := Node3D.new()
	com.name = "Comida"
	tudo.add_child(com)
	var ings: Array = lanche.get("ingredientes", [])
	var pontos: Array = lanche.get("pontos_carne", [])
	if PratosMundo.tem(tipo):
		com.add_child(PratosMundo.comida(lanche))
		if lanche.get("descartavel", false):
			lou.add_child(ModelosPraia.peca("luva_papel"))
		return raiz
	match tipo:
		"sopa":
			var c := caldo(str(lanche.get("receita", "")), ings, 0.0845, 0.55)
			c.position.y = 0.055
			com.add_child(c)
			if ings.has("cheiro_verde"):
				com.add_child(pitadas(espalhar(26, 0.07, 0.057), Color("#5E9A3A")))
		"bacon":
			var k := 0
			for ing in ings:
				if ing == "bacon":
					var b := modelo("bacon", Pratos.ponto_do_modelo(str(pontos[k]) if k < pontos.size() else "ponto"))
					b.position = Vector3(-0.005 + 0.004 * k, 0.012 + 0.007 * k, -0.03 + 0.02 * k)
					b.rotation.y = -0.2 + 0.13 * k
					b.scale = Vector3(0.86, 1, 1)
					com.add_child(b)
					k += 1
		"asinhas_molho":
			com.add_child(asinhas(ings.count("asinha"), 1.0 if ings.has("molho_bbq_asinha") else 0.0, str(pontos[0]) if not pontos.is_empty() else "ponto"))
		_:
			var arr: Dictionary = lanche.get("arranjo", {})
			var padrao := lugares(str(lanche.get("receita", "")))
			for ing in ings:
				var p: Array = arr.get(ing, padrao.get(ing, [0, 0]))
				var v := modelo(ing, Pratos.ponto_do_modelo(str(pontos[0])) if ing in ["bife", "tilapia"] and not pontos.is_empty() else "")
				v.position = Vector3(float(p[0]), altura_no_prato(str(ing), ings), float(p[1]))
				com.add_child(v)
	return raiz


## Bife a cavalo: o ovo vai por cima dele.
static func altura_no_prato(ing: String, ings: Array) -> float:
	return FUNDO_PRATO + (0.019 if ing == "ovo" and ings.has("bife") else 0.0)


## Asinhas na tigela: `molho` 0 (secas) a 1 (cobertas).
static func asinhas(n: int, molho: float, ponto := "ponto") -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Asinhas"
	for k in n:
		var a: float = k * TAU / maxf(n, 1.0) + [0.2, 0.5, -0.1, 0.35][k % 4]
		var v := modelo("asinha", Pratos.ponto_do_modelo(ponto))
		v.position = Vector3(cos(a) * 0.04, 0.010 + 0.016 * (k % 2), sin(a) * 0.036)  # amontoadas, cada uma pra um lado
		v.rotation = Vector3(0.15, a * 2.3 + k, 0.12 * (k % 2))
		v.scale = Vector3.ONE * 1.25
		raiz.add_child(v)
	molhar(raiz, molho)
	return raiz


## Pinta as asinhas com o molho, do tanto que já pegou.
static func molhar(raiz: Node3D, quanto: float) -> void:
	for g in raiz.find_children("*", "GeometryInstance3D", true, false):
		var m := (g as GeometryInstance3D).material_overlay as StandardMaterial3D
		if m == null:
			m = StandardMaterial3D.new()
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.2
			(g as GeometryInstance3D).material_overlay = m
		m.albedo_color = Color(COR_BBQ, clampf(quanto, 0.0, 1.0) * 0.82)


## O que o cliente leva à boca: a colher com caldo, o garfo com um pedaço, ou a peça na mão.
static func garfada(lanche: Dictionary) -> Node3D:
	var tipo := str(lanche.get("prato", ""))
	if PratosMundo.tem(tipo):
		return PratosMundo.garfada(lanche)
	if tipo in ["bacon", "asinhas_molho"]:
		var raiz := Node3D.new()
		var v := modelo("bacon" if tipo == "bacon" else "asinha", "pronto")
		v.scale = Vector3.ONE * 0.8
		raiz.add_child(v)
		if tipo == "asinhas_molho":
			molhar(raiz, 1.0)
		return raiz
	var raiz := talher()
	if tipo == "sopa":
		var cal := _disco(0.017, cor_caldo(str(lanche.get("receita", ""))))
		cal.position.y = 0.009
		raiz.add_child(cal)
	else:
		var ings: Array = lanche.get("ingredientes", ["arroz"])
		var v := modelo(str(ings[0]) if not ings.is_empty() else "arroz")
		v.scale = Vector3.ONE * 0.3
		v.position.y = 0.006
		raiz.add_child(v)
	return raiz


## Colher ou garfo, visto de longe: cabo e concha.
static func talher() -> Node3D:
	var raiz := Node3D.new()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#C9CED3")
	metal.metallic = 0.6
	metal.roughness = 0.35
	var cabo := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.012, 0.005, 0.12)
	cabo.mesh = b
	cabo.material_override = metal
	cabo.position.z = 0.07
	raiz.add_child(cabo)
	var concha := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.021
	s.height = 0.02
	concha.mesh = s
	concha.material_override = metal
	raiz.add_child(concha)
	return raiz
