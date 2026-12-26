class_name AppBanco
extends RefCounted
## Banco Ameixa, numa tela só: quanto tem, como vai o dia e um empréstimo simples (quanto quer, em quantos dias paga).
## A outra aba é a lista do que entrou e saiu. As contas são todas do Banco (src/core/banco.gd); aqui só se mostra e se aperta.

const COR := Color("#7B4BB7")

static var valor := 500.0
static var prazo := 10


static func montar(pc: TelaComputador, area: VBoxContainer, aba: String) -> void:
	var refazer := func(): pc._mostrar_aba(aba)
	_faixa(area)
	if aba == "extrato":
		_extrato(area)
		return
	var corpo := AppKit.linha(area, 14)
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_emprestimo(corpo, refazer)
	_dia(corpo)


## O dinheiro da empresa, bem grande.
static func _faixa(area: VBoxContainer) -> void:
	var c := AppKit.cartao(area, COR, 16)
	var h := AppKit.linha(c, 34)
	for p in [["banco_dinheiro", Jogo.dinheiro, "Saldo", 40]] + ([["banco_divida", Banco.divida(), "Divida", 30]] if Banco.divida() > 0.0 else []):
		var v := AppKit.coluna(h, 0, false)
		v.add_child(AppKit.rot(Dados.t(p[0]), 18, Color(1, 1, 1, 0.85)))
		var l := AppKit.rot("R$ " + Dados.reais(float(p[1])), int(p[3]), Color.WHITE)
		l.name = p[2]
		v.add_child(l)
	var dica := AppKit.paragrafo(Dados.t("banco_dinheiro_dica"), 17, Color(1, 1, 1, 0.85))
	dica.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(dica)


static func _dia(corpo: Control) -> void:
	var dir := AppKit.cartao(corpo)
	dir.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	dir.get_parent().size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dir.custom_minimum_size.x = 380
	dir.add_child(AppKit.rot(Dados.t("banco_hoje"), 22, COR))
	for k in ["vendas", "gorjetas", "compras", "melhorias"]:
		AppKit.par(dir, Dados.t("banco_mov_" + k), "R$ " + Dados.reais(float(Jogo.registro.get(k, 0.0))), Tema.TEXTO, 18)
	var noite := Banco.parcelas_do_dia()
	if noite > 0.0:
		AppKit.par(dir, Dados.t("banco_vence"), "R$ " + Dados.reais(noite), AppKit.VERMELHO if noite > Banco.disponivel() else Tema.TEXTO, 18)
		if noite > Banco.disponivel():
			dir.add_child(AppKit.paragrafo(Dados.t("banco_vence_dica"), 16, AppKit.VERMELHO))


static func _emprestimo(corpo: Control, refazer: Callable) -> void:
	var esq := AppKit.rolagem(corpo)
	for e: Dictionary in Banco.emprestimos():
		var d := AppKit.cartao(esq, Tema.LANCHONETE_CREME, 12)
		d.get_parent().name = "Divida_%d" % int(e["id"])
		var nome := Dados.t("banco_linha_" + str(e["linha"]))
		if str(e.get("terreno", "")) != "":
			nome += " · " + Imperio.nome_terreno(str(e["terreno"]))
		d.add_child(AppKit.rot(nome, 19, COR))
		AppKit.barra(d, float(e["pagas"]) / float(e["prazo"]), COR, 14.0)
		AppKit.par(d, Dados.t("banco_faltam", {"n": maxi(int(e["prazo"]) - int(e["pagas"]), 1)}), Dados.t("banco_por_dia", {"v": Dados.reais(float(e["parcela"]))}), Tema.TEXTO, 18)
		var q := Banco.valor_pra_quitar(e)
		var b := AppKit.botao(d, Dados.t("banco_quitar", {"v": Dados.reais(q), "e": Dados.reais(Banco.economia_ao_quitar(e))}), func():
			if Banco.quitar(e):
				Visuais.tocar("contratou")
			refazer.call(), Tema.CREME, Vector2(0, 46), 17)
		b.name = "Quitar"
		b.disabled = Banco.disponivel() < q
	var l := Banco.linha("giro")
	var c := AppKit.cartao(esq)
	c.get_parent().name = "Simulador"
	c.add_child(AppKit.rot(Dados.t("banco_simular"), 24, COR))
	var limite := Banco.limite("giro")
	if not Banco.linha_liberada("giro"):
		c.add_child(AppKit.paragrafo(Dados.t("imovel_motivo_nivel", {"n": int(l["nivel"])}), 19, Tema.ALERTA))
		return
	if limite < float(l["minimo"]):
		c.add_child(AppKit.paragrafo(Dados.t("banco_sem_limite"), 19, Tema.ALERTA))
		return
	valor = clampf(valor, float(l["minimo"]), limite)
	if not (l["prazos"] as Array).any(func(p): return int(p) == prazo):
		prazo = int(l["prazos"][0])
	var rv := AppKit.rot("", 34, COR)
	rv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(rv)
	var s := HSlider.new()
	s.name = "Valor"
	s.min_value = float(l["minimo"])
	s.max_value = limite
	s.step = 10.0
	s.value = valor
	s.custom_minimum_size.y = 44
	c.add_child(s)
	AppKit.escolha(c, (l["prazos"] as Array).map(func(p): return [int(p), Dados.t("banco_n_dias", {"n": int(p)})]), prazo, COR, func(p):
		prazo = p
		refazer.call())
	var rp := AppKit.rot("", 21)
	rp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(rp)
	var conta := func(q: float):
		valor = q
		var p := Banco.parcela(q, Banco.taxa("giro"), prazo)
		rv.text = "R$ " + Dados.reais(q)
		rp.text = Dados.t("banco_resumo", {"v": Dados.reais(p), "n": prazo, "t": Dados.reais(p * prazo)})
	s.value_changed.connect(conta)
	conta.call(valor)
	var b := AppKit.botao(c, Dados.t("banco_assinar"), func():
		if not Banco.contratar("giro", valor, prazo).is_empty():
			Visuais.tocar("contratou")
			Eventos.avisar(Dados.t("banco_assinou", {"v": Dados.reais(valor)}), "bom")
		refazer.call(), Tema.SUCESSO.darkened(0.15), Vector2(0, 60), 22)
	b.name = "Assinar"
	c.add_child(AppKit.paragrafo(Dados.t("banco_regras"), 16, Tema.fraco(0.75)))


## Uma lista só: o que a loja vendeu e gastou e o que a empresa pagou, do mais novo pro mais velho.
static func _extrato(area: Control) -> void:
	var movs: Array = []
	for fonte: Array in [Jogo.extrato, Banco.estado()["extrato"]]:
		for i in fonte.size():
			movs.append([int((fonte[i] as Dictionary).get("dia", 1)) * 1000 + i, fonte[i]])
	for id: String in Imperio.unidades():  # o dia de cada filial numa linha: o que sobrou lá
		for r: Dictionary in Imperio.unidade(id).get("relatorios", []):
			if not bool(r.get("jogador", false)):
				movs.append([int(r.get("dia", 1)) * 1000 + 900, {"dia": r.get("dia", 1), "tipo": "repasse", "ref": Imperio.nome(id), "valor": Imperio.saldo_do_dia(r)}])
	movs.sort_custom(func(a, b): return a[0] > b[0])
	var lista := AppKit.rolagem(area)
	if movs.is_empty():
		lista.add_child(AppKit.paragrafo(Dados.t("banco_vazio"), 19, Tema.fraco(0.6)))
	for m in movs.slice(0, 80):
		var e: Dictionary = m[1]
		var q := float(e.get("valor", 0.0))
		var ref := str(e.get("ref", ""))
		var l := AppKit.par(lista, Dados.t("hud_dia", {"dia": int(e.get("dia", 1))}) + " · " + Dados.t("banco_mov_" + str(e.get("tipo", e.get("chave", "outro")))) + (" · " + ref if ref != "" else ""),
			("+ " if q >= 0.0 else "") + AppKit.dinheiro(q), AppKit.cor_do_valor(q), 18)
		(l.get_parent().get_child(0) as Label).clip_text = true
