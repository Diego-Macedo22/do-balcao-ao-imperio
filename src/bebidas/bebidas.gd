class_name Bebidas
extends RefCounted
## As bebidas da casa (data/bebidas.json): o que cada uma gasta, quanto custa e se dá pra servir agora. Vale pra qualquer
## ramo que sirva bebida: a máquina de refrigerante, a refresqueira, o café, o liquidificador e o bar do quiosque.
## Os insumos (copo, xarope, galão, polpa) são ingredientes como os outros: caixa na Feira Express, geladeira, estação.

const COPO := "copo"


static func todas() -> Dictionary:
	return Dados.bebidas.get("bebidas", {})


static func dados(sabor: String) -> Dictionary:
	return todas().get(sabor, {})


static func existe(sabor: String) -> bool:
	return todas().has(sabor)


# --- Bebida com álcool ------------------------------------------------------------------------------------
# Uma pergunta só: alcool_liberado(). Esta versão traz (o dado e o recurso de exportação) E o jogador quer (Opções).
# Quem responde "não" nunca vê: Bebidas.aplicar() tira do cardápio, da Feira e da cozinha, e o par sem álcool fica no lugar.

static func alcool_liberado() -> bool:
	return versao_com_alcool() and Acesso.alcool


## A versão do jogo traz os drinks com álcool? Pra uma loja que não aceite, exporta-se com o recurso "sem_alcool" (FUTURO.md).
static func versao_com_alcool() -> bool:
	return bool(Dados.bebidas.get("alcool_liberado", false)) and not OS.has_feature("sem_alcool")


static var _cardapio_todo := {}
static var _ingredientes_todos: Array = []


## Refaz o cardápio do quiosque pro que vale agora. Chamado quando o jogo abre e quando a opção muda (Acesso).
static func aplicar() -> void:
	var r := Dados.ramo("quiosque")
	if r.is_empty():
		return
	if _cardapio_todo.is_empty():
		_cardapio_todo = (r["cardapio"] as Dictionary).duplicate()
		_ingredientes_todos = (r["ingredientes"] as Array).duplicate()
	var com := alcool_liberado()
	var c: Dictionary = r["cardapio"]
	c.clear()
	for id: String in _cardapio_todo:
		var item: Dictionary = _cardapio_todo[id]
		if com or not item["alcool"]:
			c[id] = item
			if item.has("par_de"):  # sem o par alcoólico no cardápio, o sem álcool ganha a freguesia dele
				item["peso"] = item["peso_com"] if com else item["peso_so"]
	r["ingredientes"] = _ingredientes_todos.filter(func(i): return com or not tem_alcool_no_estoque(i))


static func tem_alcool_no_estoque(ing: String) -> bool:
	return bool(PratosMundo.ingrediente(ing).get("alcool", false))


static func receita_com_alcool(id: String) -> bool:
	return bool(PratosMundo.receita(id).get("alcool", false))


## A mesma bebida sem álcool (ou ela mesma, se já é).
static func par_sem(id: String) -> String:
	return str(PratosMundo.receita(id).get("par", id)) if receita_com_alcool(id) else id


## O pedido passa a ser do par sem álcool: criança no balcão, entrega na casa ou a opção desligada no meio do dia.
static func tirar_alcool(p: Pedido, rng: RandomNumberGenerator = null) -> bool:
	if p == null or not receita_com_alcool(p.receita):
		return false
	var antes := Dados.nome_receita(p.receita)
	p.receita = par_sem(p.receita)
	p.sem = p.sem.filter(func(i): return PratosChef.ingredientes(p.receita).has(i))
	if rng != null:
		p.fala = p._montar_fala(rng, Dados.clientes)
	else:
		p.fala = p.fala.replace(antes, Dados.nome_receita(p.receita))
	return true


## Drink com álcool fica fora do jogo enquanto alcool_liberado() for falso (BEBIDAS.md).
static func liberada(sabor: String) -> bool:
	return existe(sabor) and (str(dados(sabor).get("alcool", "sem")) == "sem" or alcool_liberado())


static func insumos() -> Dictionary:
	return Dados.bebidas.get("insumos", {})


static func eh_insumo(ing: String) -> bool:
	return insumos().has(ing)


## Só isso é da bebida (não entra em prato nenhum): fica fora da bancada de montagem.
static func so_bebida(ing: String) -> bool:
	return eh_insumo(ing) and not bool(insumos()[ing].get("tambem_no_prato", false))


## O que sai do estoque pra servir uma: os insumos dela e o copo.
static func gasta(sabor: String) -> Array:
	var d := dados(sabor)
	var r: Array = (d.get("usa", []) as Array).duplicate()
	if bool(d.get("copo", false)):
		r.append(COPO)
	return r


static func preco(sabor: String, padrao := 6.0) -> float:
	return float(dados(sabor).get("preco", padrao))


static func cor(sabor: String) -> Color:
	return Color(str(dados(sabor).get("cor", "#FFFFFF")))


static func icone(sabor: String) -> String:
	return str(dados(sabor).get("icone", sabor))


static func modelo(sabor: String) -> String:
	return str(dados(sabor).get("modelo", "copo_refrigerante"))


# --- Estoque ------------------------------------------------------------------------------------------

## O insumo que falta na estação pra servir essa agora ("" = tem tudo). com_copo: falso quando o copo já está no bico.
static func falta(sabor: String, com_copo := true) -> String:
	var quer := Pedido.contar(gasta(sabor))
	if not com_copo:
		quer.erase(COPO)
	for ing in quer:
		if not Jogo.tem_na_estacao(ing, int(quer[ing])):
			return ing
	return ""


## Dá pra oferecer: tem na estação ou em caixa guardada (o cliente não pede o que acabou de vez).
static func tem_guardado(sabor: String) -> bool:
	var quer := Pedido.contar(gasta(sabor))
	return quer.keys().all(func(i): return Imperio._porcoes(i) >= int(quer[i]))


static func gastar(sabor: String, com_copo := true) -> bool:
	if falta(sabor, com_copo) != "":
		return false
	for ing in gasta(sabor):
		if ing != COPO or com_copo:
			Jogo.usar_da_estacao(ing)
	return true


## Quem é da equipe não trava por uma caixa: se acabou na estação e tem guardada, abre a caixa.
static func gastar_da_equipe(sabor: String, com_copo := true) -> bool:
	abastecer(sabor)
	return gastar(sabor, com_copo)


static func abastecer(sabor: String) -> bool:
	var abriu := false
	for ing in gasta(sabor):
		if not Jogo.tem_na_estacao(ing) and Jogo.tirar_caixa_da_reserva(ing):
			Jogo.repor_estacao(ing)
			abriu = true
	return abriu


## A máquina chegou: o que ela usa passa a ser vendido na Feira Express, e a primeira carga vem junto.
static func liberar(sabores: Array) -> void:
	var novos: Array = []
	for s in sabores:
		for ing in gasta(str(s)):
			if Jogo.liberados.has(ing):
				continue
			Jogo.liberados.append(ing)
			Jogo.estoque_estacao[ing] = int(Jogo.estoque_estacao.get(ing, 0)) + mini(Jogo.capacidade_estacao(ing), int(Dados.produtos.get(ing, {}).get("unidades_caixa", 10)))
			if ing == COPO:
				Jogo.estoque_reserva[ing] = int(Jogo.estoque_reserva.get(ing, 0)) + 1
			novos.append(ing)
	if not novos.is_empty():
		Eventos.estoque_mudou.emit()


## Copo descartável à venda (o bar do quiosque usa quando falta copo limpo). true = a primeira caixa chegou agora.
static func liberar_copos() -> bool:
	if Jogo.liberados.has(COPO):
		return false
	Jogo.liberados.append(COPO)
	Jogo.estoque_estacao[COPO] = int(Jogo.estoque_estacao.get(COPO, 0)) + 10
	Jogo.estoque_reserva[COPO] = int(Jogo.estoque_reserva.get(COPO, 0)) + 1
	return true


# --- Unidade sem o jogador ------------------------------------------------------------------------------

## Os sabores que os móveis de um layout servem.
static func do_layout(layout: Dictionary) -> Array:
	var r: Array = []
	for p in layout.get("pecas", []):
		var cat := Dados.peca(str(p.get("id", "")))
		for s in cat.get("sabores", MaquinaBebida.SABORES if str(cat.get("script", "")) == "maquina_bebida" else []):
			if liberada(str(s)) and not r.has(str(s)):
				r.append(str(s))
	return r
