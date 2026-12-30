class_name AppEstoque
extends RefCounted
## Feira Express, aba Estoque: cada ingrediente num cartão (foto, quanto tem na cozinha e na reserva, preço da caixa),
## com filtro por cozinha e o "Repor", que pede de uma vez uma caixa de tudo que está acabando no cardápio de hoje.

const POUCO := 5  # porções: daqui pra baixo, sem caixa na reserva, está acabando
const CARD := Vector2(210, 118)

static var filtro := "todos"


## Ingredientes que a loja usa, na ordem do ramo.
static func liberados() -> Array:
	return Dados.ramo(Jogo.ramo).get("ingredientes", []).filter(func(i): return Jogo.liberados.has(i))


## Os que o cardápio de hoje pede (prato desligado não conta).
static func do_cardapio(loja: Loja) -> Array:
	var usados := {}
	var cardapio: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {})
	for id in (loja.receitas_possiveis() if loja != null else Jogo.receitas_disponiveis()):
		for i in cardapio.get(id, {}).get("ingredientes", []):
			usados[i] = true
	for s in Bebidas.do_layout(Jogo.layout):
		for i in Bebidas.gasta(s):
			usados[i] = true
	return liberados().filter(func(i): return usados.has(i))


static func a_caminho(ing: String) -> int:
	return Jogo.ingredientes_entrega.count(ing)


static func acabando(loja: Loja) -> Array:
	return do_cardapio(loja).filter(func(i): return esta_acabando(i))


static func esta_acabando(ing: String) -> bool:
	return int(Jogo.estoque_estacao.get(ing, 0)) <= POUCO and int(Jogo.estoque_reserva.get(ing, 0)) + a_caminho(ing) <= 0


## Cozinhas em que o ingrediente entra ("lanchonete" pros de sempre).
static func cozinhas_do(ing: String) -> Array:
	var lista: Array = ["bebidas"] if Bebidas.eh_insumo(ing) else []
	var cardapio: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {})
	for id in cardapio:
		var c := Cardapio.cozinha(id)
		if not lista.has(c) and (cardapio[id].get("ingredientes", []) as Array).has(ing):
			lista.append(c)
	if lista.is_empty():
		lista.append("lanchonete")
	return lista


static func custo(ing: String) -> float:
	return Projetos.custo_caixa(ing)


static func montar(pc: TelaComputador, area: VBoxContainer) -> void:
	var ings := liberados()
	var de := {}
	var cozinhas: Array = ["todos"]
	for i in ings:
		de[i] = cozinhas_do(i)
		for c in de[i]:
			if not cozinhas.has(c):
				cozinhas.append(c)
	if not cozinhas.has(filtro):
		filtro = "todos"
	if cozinhas.size() > 2:
		var topo := HFlowContainer.new()
		topo.add_theme_constant_override("h_separation", 6)
		topo.add_theme_constant_override("v_separation", 6)
		area.add_child(topo)
		for c in cozinhas:
			var b := Tema.botao(Dados.t("estoque_todos" if c == "todos" else "cozinha_" + c), func():
				filtro = c
				pc._mostrar_aba("estoque"), Vector2(118, 46))
			Tema.letra(b, 18)
			Tema.pintar_botao(b, Tema.DESTAQUE.darkened(0.1) if c == filtro else Tema.CREME)
			topo.add_child(b)
	var repor := Tema.botao("", func(): _repor(pc), Vector2(0, 50))
	repor.name = "Repor"
	Tema.letra(repor, 20)
	area.add_child(repor)
	var grade := AppCardapio._grade(area, 4)
	# quem está acabando vem primeiro
	var falta := acabando(pc.loja)
	var lista := ings.filter(func(i): return filtro == "todos" or de[i].has(filtro))
	for i in lista.filter(func(i): return falta.has(i)) + lista.filter(func(i): return not falta.has(i)):
		grade.add_child(_card(pc, i))
	atualizar(pc, area)


static func _card(pc: TelaComputador, ing: String) -> Control:
	var p := PanelContainer.new()
	p.name = "Ing_" + ing
	p.custom_minimum_size = CARD
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", Tema._caixa(Tema.LANCHONETE_CREME, 12, Tema.CREME.darkened(0.12), 2))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	h.add_child(PainelReceita.imagem(PainelReceita.icone_de(ing), 48))
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var nome := Tema.rotulo(Dados.nome_ingrediente(ing), 17)
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.add_child(nome)
	var tem := Tema.rotulo("", 15)
	tem.name = "Tem"
	tem.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.add_child(tem)
	pc._linhas[ing] = tem
	var b := Tema.botao(Dados.t("pc_comprar", {"custo": "%.0f" % custo(ing)}), func(): pc._comprar_ingrediente(ing), Vector2(0, 46))
	b.name = "Comprar"
	Tema.letra(b, 18)
	v.add_child(b)
	return p


static func _repor(pc: TelaComputador) -> void:
	for i in acabando(pc.loja):
		if Jogo.dinheiro < custo(i):
			Eventos.avisar(Dados.t("estoque_sem_dinheiro"), "ruim")
			return
		pc._comprar_ingrediente(i)


## A cada quadro: quanto tem de cada um e o botão de repor.
static func atualizar(pc: TelaComputador, area: VBoxContainer) -> void:
	for ing in pc._linhas:
		var l: Label = pc._linhas[ing]
		var tem := int(Jogo.estoque_estacao.get(ing, 0))
		var vem := a_caminho(ing)
		var texto := Dados.t("pc_linha_estoque", {"est": tem, "res": int(Jogo.estoque_reserva.get(ing, 0))})
		if vem > 0:
			texto += "  " + Dados.t("estoque_vem", {"n": vem})
		if l.text != texto:
			l.text = texto
			l.add_theme_color_override("font_color", Tema.ALERTA if esta_acabando(ing) else Tema.fraco(0.75))
	var b := area.get_node_or_null("Repor") as Button
	if b == null:
		return
	var falta := acabando(pc.loja)
	b.disabled = falta.is_empty()
	var total := 0.0
	for i in falta:
		total += custo(i)
	var novo := Dados.t("estoque_em_dia") if falta.is_empty() else Dados.t("estoque_repor", {"n": falta.size(), "v": "%.0f" % total})
	if b.text != novo:
		b.text = novo
		Tema.pintar_botao(b, Tema.CREME if falta.is_empty() else Tema.SUCESSO)
