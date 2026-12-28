class_name EspecialDaCasa
extends RefCounted
## Especial da casa criado pelo jogador (decisão do Diego): você escolhe o nome e o que vai dentro de um
## lanche de pão e carne, e ele entra no cardápio como "especial_casa". Os clientes pedem, ele aparece no
## livro de receitas e no trilho, e paga um pouco mais que um lanche comum do mesmo tamanho.

const ID := "especial_casa"
const BASE := ["pao", "carne"]


static func cfg() -> Dictionary:
	return Dados.cfg("especial_casa", {})


static func liberado() -> bool:
	return Progressao.nivel_rede() >= int(cfg().get("nivel", 3))


## O que dá pra pôr no especial: o que já vai nos lanches de pão e carne e a loja já usa.
static func opcoes() -> Array:
	var em_uso := Jogo.ingredientes_em_uso()
	var lista: Array = []
	var cardapio: Dictionary = Dados.ramo(Negocio.PADRAO).get("cardapio", {})
	for id in cardapio:
		var r: Dictionary = cardapio[id]
		if id == ID or r.has("prato") or not (r.get("ingredientes", []) as Array).has("pao"):
			continue
		for ing in r["ingredientes"]:
			if not BASE.has(ing) and not lista.has(ing) and em_uso.has(ing) and not PizzaVisual.eh_receita(id):
				lista.append(ing)
	return lista


static func preco(extras: Array) -> float:
	return float(cfg().get("preco_base", 11)) + float(cfg().get("preco_por_ingrediente", 1.5)) * extras.size()


static func criar(nome: String, extras: Array) -> void:
	var limpo := nome.strip_edges().left(int(cfg().get("max_nome", 24)))
	if limpo == "":
		limpo = Dados.t("especial_nome_padrao")
	Jogo.especial = {"nome": limpo, "ingredientes": BASE + extras.slice(0, int(cfg().get("max_extras", 4))), "preco": preco(extras)}
	Progressao.ganhar("especial_da_casa", 1, "criado")
	aplicar()
	Jogo.salvar()


## Põe (ou tira) o especial do cardápio do ramo, conforme o save.
static func aplicar() -> void:
	var cardapio: Dictionary = Dados.ramo(Negocio.PADRAO).get("cardapio", {})
	if Jogo.especial.is_empty():
		cardapio.erase(ID)
		return
	cardapio[ID] = {"ingredientes": (Jogo.especial["ingredientes"] as Array).duplicate(), "preco": float(Jogo.especial["preco"]),
		"peso": float(cfg().get("peso", 3)), "especial": true}


static func nome() -> String:
	return str(Jogo.especial.get("nome", Dados.t("especial_nome_padrao")))
