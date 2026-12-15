class_name Extras
extends RefCounted
## Extras do pedido (salgados, doces e sorvete): o cliente pede junto do lanche, o jogador (ou o garçom) pega
## pronto na estação certa e põe junto do lanche, igual à bebida. Dados em ramos.json ("extras").
## As cozinhas (data/cozinhas.json) somam os itens delas: extras e pratos. Prato é o pedido principal:
## o cliente pede só ele (Pedido com receita vazia) e o jogador entrega direto ou pela bancada.


static func dados() -> Dictionary:
	return Dados.ramo(Jogo.ramo).get("extras", {})


## Os da lanchonete mais os das cozinhas liberadas (é o que as estações expõem).
static func itens() -> Dictionary:
	var saida: Dictionary = dados().get("itens", {}).duplicate()
	saida.merge(Cozinhas.itens_liberados(Jogo.cozinhas))
	return saida


## Dados de qualquer item, liberado ou não.
static func item(id: String) -> Dictionary:
	var d: Dictionary = dados().get("itens", {}).get(id, {})
	return d if not d.is_empty() else Cozinhas.todos_itens().get(id, {})


## Como o prato foi preparado (ponto do forno, capricho da montagem, erros), tirado do item na mão.
static func info(item_mao: Dictionary) -> Dictionary:
	var saida := {}
	for k in ["ponto", "capricho", "erros"]:
		if item_mao.has(k):
			saida[k] = item_mao[k]
	return saida


## Prato principal de uma cozinha (o pedido é só ele).
static func eh_prato(id: String) -> bool:
	return id != "" and str(item(id).get("tipo", "extra")) == "prato"


static func nome(id: String) -> String:
	return Dados.t("extra_" + id)


## "uma coxinha", "um pastel": pra fala do cliente.
static func com_artigo(id: String) -> String:
	return Dados.t("extra_com_" + id)


static func preco(id: String) -> float:
	return float(item(id).get("preco", 0.0))


static func estacao(id: String) -> String:
	return str(item(id).get("estacao", ""))


## Itens que a estação (id da peça) serve.
static func da_estacao(id_estacao: String) -> Array:
	var lista: Array = []
	var est := str(Dados.peca(id_estacao).get("estacao", id_estacao))
	var todos := itens()
	for id in todos:
		if str(todos[id].get("estacao", "")) == est:
			lista.append(id)
	return lista


## Modelo pronto pra mostrar, com a maior medida = "medida" do item (pivô na base).
static func visual(id: String) -> Node3D:
	var d: Dictionary = item(id)
	var medida := float(d.get("medida", 0.12))
	var raiz := Node3D.new()
	raiz.name = "Extra_" + id
	var m := Visuais.modelo("produto", str(d.get("modelo", id)), Jogo.ramo, Vector3.ONE * medida,
		{"cru": true, "forma": "caixa", "cor": Color(str(d.get("cor", "#E0A050")))})
	if m.name == "Placeholder" and d.has("forma"):
		m.free()  # sem o modelo da Marin: um prato montado em código, pela forma (tigela, pizza...)
		m = PratoVisual.criar(d)
	raiz.add_child(m)
	if m.name != "Placeholder":
		var caixa := AABB()
		var primeiro := true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
			caixa = a if primeiro else caixa.merge(a)
			primeiro = false
		var maior := maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z))
		if maior > 0.0001:
			m.scale = Vector3.ONE * (medida / maior)
			m.position.y = -caixa.position.y * m.scale.y
	for g in raiz.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return raiz
