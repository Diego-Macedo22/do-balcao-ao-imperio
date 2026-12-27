class_name PizzaVisual
extends RefCounted
## Pizza montada com as peças do Duet (assets/modelos/produtos/pizzaria): massa aberta, molho, queijo
## e as coberturas espalhadas, cada uma em três estados (_cru, _pronto, _queimado na massa e no queijo).
## As coberturas de um tipo saem numa MultiMesh só (um draw call por tipo, leve no celular).
##
## pizza = {"coberturas": ["massa", "molho_tomate", "queijo", "calabresa", "calabresa", ...] (cada toque),
##          "ponto": "cru"|"pronto"|"queimado", "fatiada": bool, "cortes": [...], "oregano": bool, "seed": int}
## Os filhos têm nome (Massa, Molho, Queijo, Rodada<i>, Oregano; cortada: Fatias, ver CortePizza) pra bancada animar o que entrou.

const RAMO := "pizzaria"
const ESCALA := 1.12  # 36 cm: na escala dos móveis (0,85) ela sumia na bancada, na mão e na mesa
const NA_MESA := 0.86  # servida no suporte (31 cm: cabe no lugar de cada freguês)
const ALTURA_SUPORTE := 0.092
const RAIO_COBERTURA := 0.112  # o Empty borda_cobertura está a 0,125 do centro; tira meia peça
const ESPACO := 0.036  # distância mínima entre duas peças de cobertura
const ESCALA_COBERTURA := 1.35  # pedaços um pouco maiores que o real: aparecem em primeira pessoa (mundo chibi)
const TOPO_MASSA := 0.006
const TOPO_MOLHO := 0.0019
const TOPO_QUEIJO := 0.0023
const COR_QUEIMADA := Color(0.32, 0.22, 0.16)
const BASE := ["massa", "molho_tomate", "queijo"]

static var _malhas := {}  # id do modelo -> Mesh (já mesclada)
static var _escuros := {}  # id -> material escurecido (cobertura queimada)


## A receita é de pizza? (cardápio com "prato": "pizza")
static func eh_receita(id_receita: String) -> bool:
	return str(Dados.ramo(Jogo.ramo).get("cardapio", {}).get(id_receita, {}).get("prato", "")) == "pizza"


static func eh_lanche_pizza(lanche: Dictionary) -> bool:
	return str(lanche.get("prato", "")) == "pizza"


static func config() -> Dictionary:
	return Dados.ramo(Jogo.ramo).get("pizza", {})


static func eh_cobertura(ing: String) -> bool:
	return not BASE.has(ing)


## Ingredientes sem repetição, na ordem em que entraram (o que vale pro pedido).
static func ingredientes(coberturas: Array) -> Array:
	var lista: Array = []
	for ing in coberturas:
		if not lista.has(ing):
			lista.append(ing)
	return lista


## "cru", "assando" (queijo derretendo, massa ainda crua), "pronto" ou "queimado".
static func criar(pizza: Dictionary, estagio := "") -> Node3D:
	if estagio == "":
		estagio = str(pizza.get("ponto", "cru"))
	var raiz := Node3D.new()
	raiz.name = "Pizza"
	var corpo := Node3D.new()
	corpo.name = "Corpo"
	corpo.scale = forma(pizza)
	raiz.add_child(corpo)
	var cob: Array = pizza.get("coberturas", [])
	if not cob.has("massa"):
		return raiz
	if not CortePizza.cortes(pizza).is_empty():  # cortada: os pedaços de verdade, cada um no seu lugar
		var fatias := CortePizza.junta(pizza, estagio, int(pizza.get("comidos", 0)))
		fatias.name = "Fatias"
		corpo.add_child(fatias)
		return raiz
	var est_massa := "cru" if estagio in ["cru", "assando"] else estagio
	var massa := _camada("massa_aberta_" + est_massa, 0.32, 0.013, Color("#F1DDB0"))
	massa.name = "Massa"
	corpo.add_child(massa)
	var y := TOPO_MASSA
	if cob.has("molho_tomate"):
		var molho := _camada("molho_tomate_" + ("cru" if estagio == "cru" else "pronto"), 0.27, 0.002, Color("#C73A2B"))
		molho.name = "Molho"
		molho.position.y = y
		_desviar(molho, pizza, "molho_tomate")
		corpo.add_child(molho)
		y += TOPO_MOLHO
	if cob.has("queijo"):
		var est_q := "cru" if estagio == "cru" else ("queimado" if estagio == "queimado" else "pronto")
		var queijo := _camada("queijo_" + est_q, 0.26, 0.004, Color("#F6E3A0"))
		queijo.name = "Queijo"
		queijo.position.y = y
		_desviar(queijo, pizza, "queijo")
		corpo.add_child(queijo)
		y += TOPO_QUEIJO
	var rodadas := posicoes(pizza)
	var est_cob := "cru" if estagio == "cru" else "pronto"
	for i in rodadas.size():
		var r: Dictionary = rodadas[i]
		var mm := _cobertura(str(r["ing"]), est_cob, r["xfs"], estagio == "queimado")
		mm.name = "Rodada%d" % i
		mm.position.y = y
		corpo.add_child(mm)
	if pizza.get("oregano", false):
		var ore := _camada("oregano", 0.23, 0.001, Color("#5E7A2E"))
		ore.name = "Oregano"
		ore.position.y = y + 0.004
		corpo.add_child(ore)
	return raiz


## A massa aberta na mão nunca é um círculo de compasso: "oval" [x, z] vem de como o jogador esticou.
static func forma(pizza: Dictionary) -> Vector3:
	var o: Array = pizza.get("oval", [1.0, 1.0])
	var e := escala(pizza)
	return Vector3(e * float(o[0]), ESCALA, e * float(o[1]))


## Escala em volta: a de sempre vezes o tamanho da pizza (P, M ou G).
static func escala(pizza: Dictionary) -> float:
	return ESCALA * Embalagens.fator(pizza)


## Como a pizza chega no freguês (na mão e na mesa): em cima do suporte de madeira. Origem na base do suporte.
static func servida(lanche: Dictionary) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "PizzaServida"
	raiz.add_child(suporte())
	var p := criar(lanche)
	p.position.y = ALTURA_SUPORTE
	raiz.add_child(p)
	return raiz


static func suporte() -> Node3D:
	return Visuais.modelo("loja", "suporte_pizza", RAMO, Vector3(0.4, ALTURA_SUPORTE, 0.4), {"forma": "cilindro", "cor": Color("#C98F52")})


## Minigame de mira: molho/queijo que caiu fora do meio fica fora do meio (desvio em metros da bancada).
static func _desviar(camada: Node3D, pizza: Dictionary, ing: String) -> void:
	var d = pizza.get("desvios", {}).get(ing)
	if d is Array and d.size() == 2:
		camada.position.x += float(d[0]) / ESCALA
		camada.position.z += float(d[1]) / ESCALA


## Onde cada peça de cada toque de cobertura fica (no espaço do Corpo, sem a altura).
## Sorteio fixo pela seed: a mesma pizza aparece igual na bancada, no forno, na mão e na mesa.
static func posicoes(pizza: Dictionary) -> Array:
	var cob: Array = pizza.get("coberturas", [])
	var pedacos: Dictionary = config().get("pedacos", {})
	var seed := int(pizza.get("seed", 1))
	var ocupados: Array[Vector2] = []
	var lista: Array = []
	var rodada := 0
	for ing in cob:
		if not eh_cobertura(str(ing)):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed, ing, rodada])
		rodada += 1
		var xfs: Array[Transform3D] = []
		for n in int(pedacos.get(ing, 6)):
			var melhor := Vector2.ZERO
			var folga := -1.0
			for tentativa in 24:
				var ang := rng.randf() * TAU
				var raio := sqrt(rng.randf()) * RAIO_COBERTURA
				var p := Vector2(cos(ang), sin(ang)) * raio
				var perto := INF
				for o in ocupados:
					perto = minf(perto, p.distance_to(o))
				if perto >= ESPACO:
					melhor = p
					folga = perto
					break
				if perto > folga:
					folga = perto
					melhor = p
			ocupados.append(melhor)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * ESCALA_COBERTURA)
			xfs.append(Transform3D(b, Vector3(melhor.x, 0.0, melhor.y)))
		lista.append({"ing": ing, "xfs": xfs})
	return lista


## Modelo da peça de cobertura (calabresa -> calabresa_rodela_pronto).
static func modelo_cobertura(ing: String, estado: String) -> String:
	var base := str(config().get("modelo", {}).get(ing, ing))
	return base + "_" + estado


static func malha(id_modelo: String) -> Mesh:
	if _malhas.has(id_modelo):
		return _malhas[id_modelo]
	var m: Mesh = null
	if ResourceLoader.exists(Visuais.caminho("produto", id_modelo, RAMO)):
		var no := Visuais.modelo("produto", id_modelo, RAMO, Vector3.ONE * 0.03)
		for mi in no.find_children("*", "MeshInstance3D", true, false):
			m = (mi as MeshInstance3D).mesh
			break
		no.free()
	_malhas[id_modelo] = m
	return m


static func _cobertura(ing: String, estado: String, xfs: Array, queimada: bool) -> Node3D:
	var mesh := malha(modelo_cobertura(ing, estado))
	var mmi := MultiMeshInstance3D.new()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if mesh == null:  # sem o modelo: rodelinhas da cor do ingrediente
		var c := CylinderMesh.new()
		c.top_radius = 0.012
		c.bottom_radius = 0.012
		c.height = 0.004
		c.radial_segments = 10
		c.rings = 1
		mesh = c
		mmi.material_override = Visuais.material(Color(str(Dados.produtos.get(ing, {}).get("cor_placeholder", "#999999"))))
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	mmi.multimesh = mm
	if queimada and mmi.material_override == null:
		mmi.material_override = _escurecido(mesh)
	return mmi


static func _escurecido(mesh: Mesh) -> Material:
	var chave := mesh.resource_path if mesh.resource_path != "" else str(mesh.get_instance_id())
	if not _escuros.has(chave):
		var base := mesh.surface_get_material(0) if mesh.get_surface_count() > 0 else null
		var mat: StandardMaterial3D = base.duplicate() if base is StandardMaterial3D else StandardMaterial3D.new()
		mat.albedo_color = mat.albedo_color * COR_QUEIMADA
		_escuros[chave] = mat
	return _escuros[chave]


static func _camada(id_modelo: String, diametro: float, altura: float, cor: Color) -> Node3D:
	var v := Visuais.modelo("produto", id_modelo, RAMO, Vector3(diametro, altura, diametro), {"forma": "cilindro", "cor": cor})
	for g in v.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if v.name == "Placeholder":  # o placeholder nasce com o pivô no centro: desce pra base ficar no zero
		v.position.y = 0.0
	return v
