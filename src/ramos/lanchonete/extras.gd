class_name Extras
extends RefCounted
## Extras do pedido (salgados, doces e sorvete): o cliente pede junto do lanche, o jogador (ou o garçom) pega
## pronto na estação certa e põe junto do lanche, igual à bebida. Dados em ramos.json ("extras").


static func dados() -> Dictionary:
	return Dados.ramo(Jogo.ramo).get("extras", {})


static func itens() -> Dictionary:
	return dados().get("itens", {})


static func nome(id: String) -> String:
	return Dados.t("extra_" + id)


## "uma coxinha", "um pastel": pra fala do cliente.
static func com_artigo(id: String) -> String:
	return Dados.t("extra_com_" + id)


static func preco(id: String) -> float:
	return float(itens().get(id, {}).get("preco", 0.0))


static func estacao(id: String) -> String:
	return str(itens().get(id, {}).get("estacao", ""))


## Itens que a estação (id da peça) serve.
static func da_estacao(id_estacao: String) -> Array:
	var lista: Array = []
	var est := str(Dados.peca(id_estacao).get("estacao", id_estacao))
	for id in itens():
		if estacao(id) == est:
			lista.append(id)
	return lista


## Modelo pronto pra mostrar, com a maior medida = "medida" do item (pivô na base).
static func visual(id: String) -> Node3D:
	var d: Dictionary = itens().get(id, {})
	var medida := float(d.get("medida", 0.12))
	var raiz := Node3D.new()
	raiz.name = "Extra_" + id
	var m := Visuais.modelo("produto", str(d.get("modelo", id)), Jogo.ramo, Vector3.ONE * medida,
		{"cru": true, "forma": "caixa", "cor": Color(str(d.get("cor", "#E0A050")))})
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
