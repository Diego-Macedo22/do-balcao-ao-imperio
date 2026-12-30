class_name EspecialDaCasa
extends RefCounted
## Especial do Dia: o prato que o jogador inventa e publica pra hoje. Escolhe a base (pão com carne, frango, linguiça ou
## peixe; ou uma pizza), empilha os ingredientes na ordem que quiser (dá pra repetir), dá o nome e o preço. Entra no cardápio
## como "especial_casa", é feito nas mesmas bancadas de sempre e fica no quadro do balcão (QuadroEspecial).
##
## Jogo.especial = o publicado: {nome, base, ingredientes, preco, dia}. Vale só no `dia`; faltou ingrediente, ninguém pede.
## Jogo.extra("especiais") = {"livro": [receitas guardadas], "vendidos": n, "dia": d}. Regras em config.json → especial_casa.

const ID := "especial_casa"
const BASE := ["pao", "carne"]
## Cada base: o que já vem nela e de que receitas saem os ingredientes que combinam.
const BASES := {"carne": ["pao", "carne"], "frango": ["pao", "frango"], "linguica": ["pao", "linguica"], "peixe": ["pao", "peixe"],
	"pizza": ["massa", "molho_tomate", "queijo"]}


static func cfg() -> Dictionary:
	return Dados.cfg("especial_casa", {})


static func liberado() -> bool:
	return Progressao.nivel_rede() >= int(cfg().get("nivel", 3))


static func _cardapio() -> Dictionary:
	return Dados.ramo(Negocio.PADRAO).get("cardapio", {})


# --- O que dá pra pôr ------------------------------------------------------------------------------------

## As bases que esta loja consegue fazer (sem fogão não tem frango; sem forno, pizza não).
static func bases(loja: Loja = null) -> Array:
	var em_uso := Jogo.ingredientes_em_uso()
	return BASES.keys().filter(func(b):
		if b == "pizza":
			return loja != null and loja.tem_pizzaria() and BASES[b].all(func(i): return em_uso.has(i))
		if not BASES[b].all(func(i): return em_uso.has(i)):
			return false
		return loja == null or not PostosTrabalho.com_papel(loja, Proteina.onde(b)).is_empty())


## O que combina com a base: o que já vai nos lanches de pão (ou nas pizzas) e a loja usa.
static func opcoes(base := "carne") -> Array:
	var em_uso := Jogo.ingredientes_em_uso()
	var lista: Array = []
	if base != "pizza" and em_uso.has("carne") and base != "carne":
		lista.append("carne")
	var cardapio := _cardapio()
	for id in cardapio:
		var r: Dictionary = cardapio[id]
		if id == ID or (str(r.get("prato", "")) != "pizza" if base == "pizza" else r.has("prato") or not (r.get("ingredientes", []) as Array).has("pao")):
			continue
		for ing in r["ingredientes"]:
			if BASES[base].has(ing) or lista.has(ing) or not em_uso.has(ing) or (Proteina.eh(ing) and not ing in ["carne", "ovo"]):
				continue
			lista.append(ing)
	return lista


## Quantas vezes o ingrediente cabe (contando o da base): a pizza leva um de cada; molho não se repete.
static func maximo(ing: String, base := "carne") -> int:
	if base == "pizza" or ing in Dados.progressao.get("molhos", []):
		return 1
	return int(cfg().get("max_iguais", {}).get(ing, 2))


static func pode_por(ing: String, base: String, extras: Array) -> bool:
	return extras.size() < max_extras(base) and opcoes_com_base(base).has(ing) \
		and extras.count(ing) + (BASES[base] as Array).count(ing) < maximo(ing, base)


## As opções mais o que a base já traz e pode dobrar (a segunda carne).
static func opcoes_com_base(base: String) -> Array:
	return (BASES[base] as Array).filter(func(i): return not i in ["pao", "massa", "molho_tomate"] and maximo(i, base) > 1) + opcoes(base)


static func max_extras(base := "carne") -> int:
	return int(cfg().get("max_extras_pizza" if base == "pizza" else "max_extras", 6))


# --- Preço -----------------------------------------------------------------------------------------------

## O preço justo: a base mais cada ingrediente (carne e bacon valem mais que alface).
static func preco(extras: Array, base := "carne") -> float:
	var total := float(cfg().get("preco_base_pizza" if base == "pizza" else "preco_base", 11))
	var valores: Dictionary = cfg().get("valor", {})
	for ing in extras:
		total += float(valores.get(ing, cfg().get("preco_por_ingrediente", 1.5)))
	return snappedf(total, 0.5)


## Até onde dá pra puxar pra baixo e pra cima.
static func faixa(extras: Array, base := "carne") -> Vector2:
	var p := preco(extras, base)
	return Vector2(snappedf(p * float(cfg().get("preco_min", 0.8)), 0.5), snappedf(p * float(cfg().get("preco_max", 1.35)), 0.5))


## Quanto a casa gasta de ingrediente em um.
static func custo(ings: Array) -> float:
	var t := 0.0
	for ing in ings:
		var p: Dictionary = Dados.produtos.get(ing, {})
		t += float(p.get("custo_caixa", 0.0)) / maxf(float(p.get("unidades_caixa", 1)), 1.0)
	return t


## Barato, todo mundo quer; caro, só os curiosos. O dia publicado já dá a novidade.
static func peso(valor: float, justo: float) -> float:
	var f := clampf(valor / maxf(justo, 1.0), 0.5, 2.0)
	return float(cfg().get("peso", 3)) * clampf(2.6 - 1.6 * f, 0.35, 1.6)


# --- Criar, guardar, publicar ------------------------------------------------------------------------------

static func montar(nome_: String, base: String, extras: Array, valor := -1.0) -> Dictionary:
	var limpo := nome_.strip_edges().left(int(cfg().get("max_nome", 24)))
	if limpo == "":
		limpo = Dados.t("especial_nome_padrao")
	var certos: Array = []
	for ing in extras:
		if certos.size() < max_extras(base):
			certos.append(ing)
	var f := faixa(certos, base)
	return {"nome": limpo, "base": base, "ingredientes": (BASES[base] as Array) + certos,
		"preco": preco(certos, base) if valor < 0.0 else clampf(valor, f.x, f.y)}


## Cria e já publica pra hoje.
static func criar(nome_: String, extras: Array, base := "carne", valor := -1.0) -> void:
	var r := montar(nome_, base, extras, valor)
	guardar(r)
	publicar(r)


static func livro() -> Array:
	var e := Jogo.extra("especiais")
	if not e.has("livro"):
		e["livro"] = []
	return e["livro"]


## O livro guarda os últimos; o de mesmo nome é trocado.
static func guardar(r: Dictionary) -> void:
	var l := livro()
	for k in range(l.size() - 1, -1, -1):
		if str(l[k]["nome"]) == str(r["nome"]):
			l.remove_at(k)
	l.push_front({"nome": r["nome"], "base": r.get("base", "carne"), "ingredientes": (r["ingredientes"] as Array).duplicate(), "preco": r["preco"]})
	while l.size() > int(cfg().get("guarda", 6)):
		l.pop_back()


static func publicar(r: Dictionary) -> void:
	Jogo.especial = r.duplicate(true)
	Jogo.especial["dia"] = Jogo.dia
	Jogo.extra("especiais").merge({"vendidos": 0, "dia": Jogo.dia}, true)
	Progressao.ganhar("especial_da_casa", 1, "criado")
	aplicar()
	Eventos.estoque_mudou.emit()  # o quadro do balcão se redesenha
	Jogo.salvar()


static func tirar() -> void:
	Jogo.especial = {}
	aplicar()
	Eventos.estoque_mudou.emit()


## Tem especial valendo hoje?
static func vale_hoje() -> bool:
	return not Jogo.especial.is_empty() and int(Jogo.especial.get("dia", Jogo.dia)) == Jogo.dia


## O dia virou: o especial de ontem sai do quadro (e fica no livro pra publicar de novo com um toque).
static func virou_o_dia() -> void:
	if not Jogo.especial.is_empty() and not vale_hoje():
		if not livro().any(func(r): return str(r["nome"]) == str(Jogo.especial["nome"])):
			guardar(Jogo.especial)
		Jogo.especial = {}
	aplicar()


## Põe (ou tira) o especial do cardápio do ramo, conforme o save.
static func aplicar() -> void:
	var cardapio := _cardapio()
	if not vale_hoje():
		cardapio.erase(ID)
		return
	var base := str(Jogo.especial.get("base", "carne"))
	var ings: Array = (Jogo.especial["ingredientes"] as Array).duplicate()
	cardapio[ID] = {"ingredientes": ings, "preco": float(Jogo.especial["preco"]),
		"peso": peso(float(Jogo.especial["preco"]), preco(ings.slice((BASES.get(base, BASE) as Array).size()), base)), "especial": true}
	if base == "pizza":
		cardapio[ID]["prato"] = "pizza"


## O ingrediente que acabou (nem na estação, nem em caixa): "" = dá pra fazer.
static func falta() -> String:
	var quer := Pedido.contar(Jogo.especial.get("ingredientes", []))
	for ing in quer:
		if Imperio._porcoes(ing) < int(quer[ing]):
			return ing
	return ""


static func a_venda() -> bool:
	return vale_hoje() and falta() == ""


static func vendeu() -> void:
	var e := Jogo.extra("especiais")
	e["vendidos"] = int(e.get("vendidos", 0)) + 1


static func vendidos() -> int:
	return int(Jogo.extra("especiais").get("vendidos", 0)) if vale_hoje() else 0


static func nome() -> String:
	return str(Jogo.especial.get("nome", Dados.t("especial_nome_padrao")))
