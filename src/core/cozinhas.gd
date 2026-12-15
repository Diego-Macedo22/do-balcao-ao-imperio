class_name Cozinhas
extends RefCounted
## Cozinhas do restaurante (data/cozinhas.json): brasileira, italiana... O jogador escolhe a inicial no novo
## jogo e libera as outras quando quiser no computador, pagando (não depende de nível). Cada cozinha traz
## itens: pratos (o pedido principal, sem lanche) e extras (vão junto do lanche), servidos prontos nas
## estações (VitrineExtras). Quais cozinhas estão liberadas fica em Jogo.cozinhas.


static func ids() -> Array:
	return Dados.cozinhas.get("ordem", Dados.cozinhas.get("cozinhas", {}).keys())


static func info(id: String) -> Dictionary:
	return Dados.cozinhas.get("cozinhas", {}).get(id, {})


static func existe(id: String) -> bool:
	return not info(id).is_empty()


## Ainda sem pratos: aparece com cadeado.
static func em_breve(id: String) -> bool:
	return bool(info(id).get("em_breve", false)) or itens_de(id).is_empty()


## As que já dá pra escolher ou liberar.
static func disponiveis() -> Array:
	return ids().filter(func(id): return existe(id) and not em_breve(id))


static func padrao() -> String:
	var p := str(Dados.cozinhas.get("padrao", ""))
	if existe(p) and not em_breve(p):
		return p
	var d := disponiveis()
	return str(d[0]) if not d.is_empty() else ""


static func preco(id: String) -> float:
	return float(info(id).get("preco_liberar", 0))


static func cor(id: String) -> Color:
	return Color(str(info(id).get("cor", "#E0A050")))


static func nome(id: String) -> String:
	return Dados.t("cozinha_" + id)


static func descricao(id: String) -> String:
	return Dados.t("cozinha_desc_" + id)


## Estação que vem de graça quando escolhe ou libera a cozinha.
static func estacao_principal(id: String) -> String:
	return str(info(id).get("estacao_principal", ""))


static func itens_de(id: String) -> Dictionary:
	return info(id).get("itens", {})


## Pratos (tipo prato) da cozinha, na ordem do arquivo.
static func pratos_de(id: String) -> Array:
	var d := itens_de(id)
	return d.keys().filter(func(i): return str(d[i].get("tipo", "extra")) == "prato")


## Itens de todas as cozinhas (liberadas ou não): pra achar medida, cor e preço de qualquer um.
static func todos_itens() -> Dictionary:
	var saida := {}
	for id in Dados.cozinhas.get("cozinhas", {}):
		var d := itens_de(str(id))
		for item in d:
			saida[item] = d[item]
	return saida


## Itens das cozinhas liberadas: são esses que as estações expõem.
static func itens_liberados(liberadas: Array) -> Dictionary:
	var saida := {}
	for id in liberadas:
		var d := itens_de(str(id))
		for item in d:
			saida[item] = d[item]
	return saida


## De qual cozinha é o item ("" = da lanchonete, sempre liberado).
static func do_item(item: String) -> String:
	for id in Dados.cozinhas.get("cozinhas", {}):
		if itens_de(str(id)).has(item):
			return str(id)
	return ""
