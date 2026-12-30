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


static func alcool_liberado() -> bool:
	return bool(Dados.bebidas.get("alcool_liberado", false))


## Drink com álcool fica fora do jogo enquanto "alcool_liberado" for falso (docs/BEBIDAS.md).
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
