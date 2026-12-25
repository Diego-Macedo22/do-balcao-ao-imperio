class_name AppBanco
extends RefCounted
## Banco Ameixa. Conta: saldo da empresa e o caixa de cada unidade, com transferências. Crédito: simulação com parcela e
## custo total antes de assinar, dívidas em aberto e quitação antecipada. Investir: o que rende por dia. Extrato: tudo
## que entrou e saiu da conta. As contas são todas do Banco (src/core/banco.gd); aqui só se mostra e se aperta.

const COR := Color("#7B4BB7")

static var linha := "giro"
static var valor := 500.0
static var prazo := 10


static func montar(pc: TelaComputador, area: VBoxContainer, aba: String) -> void:
	var refazer := func(): pc._mostrar_aba(aba)
	_faixa(area)
	var corpo := AppKit.linha(area, 14)
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	match aba:
		"banco": _conta(corpo, refazer)
		"credito": _credito(corpo, refazer)
		"investir": _investir(corpo, refazer)
		"extrato": _extrato(corpo)


## Saldo, dívida, aplicação e o score, sempre em cima.
static func _faixa(area: VBoxContainer) -> void:
	var c := AppKit.cartao(area, COR, 16)
	var h := AppKit.linha(c, 34)
	for p in [["banco_conta", Banco.conta(), "Conta"], ["banco_caixa_aqui", Jogo.dinheiro, "Saldo"], ["banco_aplicado", float(Banco.estado().get("aplicado", 0.0)), "Aplicado"], ["banco_divida", Banco.divida(), "Divida"]]:
		var v := AppKit.coluna(h, 0, false)
		v.add_child(AppKit.rot(Dados.t(p[0]), 17, Color(1, 1, 1, 0.8)))
		var l := AppKit.rot("R$ " + Dados.reais(float(p[1])), 32, Color.WHITE)
		l.name = p[2]
		v.add_child(l)
	var s := AppKit.coluna(h, 4)
	var selo := "ruim" if Banco.score() < 450 else ("medio" if Banco.score() < 620 else "bom")
	s.add_child(AppKit.rot(Dados.t("banco_score", {"n": Banco.score(), "s": Dados.t("banco_score_" + selo)}), 18, Color.WHITE))
	AppKit.barra(s, inverse_lerp(300.0, 900.0, Banco.score()), {"ruim": Color("#F28C7A"), "medio": Color("#F2C230"), "bom": Color("#8FE0A8")}[selo], 16.0)
	if Banco.nome_sujo():
		s.add_child(AppKit.rot(Dados.t("banco_nome_sujo"), 16, Color("#FFD0C6")))


static func _conta(corpo: Control, refazer: Callable) -> void:
	var v := AppKit.rolagem(corpo)
	v.add_child(AppKit.paragrafo(Dados.t("banco_conta_dica"), 17, Tema.fraco(0.75)))
	for id: String in Imperio.unidades():
		var c := AppKit.cartao(v, Tema.LANCHONETE_CREME, 12)
		c.get_parent().name = "Caixa_" + id
		var tem := float(Imperio.campo(id, "dinheiro"))
		AppKit.par(c, Imperio.nome(id), AppKit.dinheiro(tem), AppKit.cor_do_valor(tem), 21)
		var h := HFlowContainer.new()
		h.add_theme_constant_override("h_separation", 6)
		h.add_theme_constant_override("v_separation", 6)
		c.add_child(h)
		for par in [[1.0, "banco_por_na_conta", tem], [-1.0, "banco_tirar_da_conta", Banco.conta()]]:
			h.add_child(AppKit.rot(Dados.t(par[1]), 16, Tema.fraco(0.75)))
			for q in [100.0, 500.0, -1.0]:
				var quanto: float = floorf(float(par[2])) if q < 0.0 else q
				var b := AppKit.botao(h, Dados.t("banco_tudo") if q < 0.0 else "R$ %d" % int(q), func():
					var deu := Banco.transferir(id, -quanto * float(par[0])) if id != Imperio.atual() else (Banco.depositar(quanto) if par[0] > 0.0 else Banco.sacar(quanto))
					if deu:
						Visuais.tocar("pop_ui")
					refazer.call(), Tema.CREME, Vector2(84, 42), 16)
				b.name = ("Depositar" if par[0] > 0.0 else "Sacar") + ("Tudo" if q < 0.0 else str(int(q)))
				b.disabled = quanto <= 0.0 or float(par[2]) < quanto
	var dir := AppKit.cartao(corpo)
	dir.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	dir.get_parent().size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dir.custom_minimum_size.x = 380
	dir.add_child(AppKit.rot(Dados.t("banco_hoje"), 22, COR))
	for k in ["vendas", "gorjetas", "compras", "melhorias"]:
		AppKit.par(dir, Dados.t("banco_mov_" + k), "R$ " + Dados.reais(float(Jogo.registro.get(k, 0.0))), Tema.TEXTO, 18)
	var amanha := Banco.parcelas_do_dia()
	AppKit.par(dir, Dados.t("banco_vence"), "R$ " + Dados.reais(amanha), AppKit.VERMELHO if amanha > Banco.conta() else Tema.TEXTO, 18)
	if amanha > Banco.conta():
		dir.add_child(AppKit.paragrafo(Dados.t("banco_vence_dica"), 16, AppKit.VERMELHO))


static func _credito(corpo: Control, refazer: Callable) -> void:
	var esq := AppKit.rolagem(corpo)
	var c := AppKit.cartao(esq)
	c.get_parent().name = "Simulador"
	c.add_child(AppKit.rot(Dados.t("banco_simular"), 22, COR))
	AppKit.escolha(c, ["giro", "expansao"].map(func(l): return [l, Dados.t("banco_linha_" + l)]), linha, COR, func(l):
		linha = l
		prazo = int(Banco.linha(l)["prazos"][1])
		refazer.call(), 200)
	c.add_child(AppKit.paragrafo(Dados.t("banco_linha_%s_desc" % linha), 17, Tema.fraco(0.8)))
	var l := Banco.linha(linha)
	var limite := Banco.limite(linha)
	if not Banco.linha_liberada(linha):
		c.add_child(AppKit.paragrafo(Dados.t("imovel_motivo_nivel", {"n": int(l["nivel"])}), 19, Tema.ALERTA))
	elif limite < float(l["minimo"]):
		c.add_child(AppKit.paragrafo(Dados.t("banco_nome_sujo" if Banco.nome_sujo() else "banco_sem_limite"), 19, Tema.ALERTA))
	else:
		valor = clampf(valor, float(l["minimo"]), limite)
		AppKit.par(c, Dados.t("banco_limite"), "R$ " + Dados.reais(limite))
		var rv := AppKit.par(c, Dados.t("banco_valor"), "", COR, 24)
		var s := HSlider.new()
		s.name = "Valor"
		s.min_value = float(l["minimo"])
		s.max_value = limite
		s.step = 10.0
		s.value = valor
		s.custom_minimum_size.y = 40
		c.add_child(s)
		AppKit.escolha(c, (l["prazos"] as Array).map(func(p): return [int(p), Dados.t("banco_n_dias", {"n": int(p)})]), prazo, COR, func(p):
			prazo = p
			refazer.call())
		AppKit.par(c, Dados.t("banco_juros_dia"), "%.2f%%" % (Banco.taxa(linha) * 100.0))
		var rp := AppKit.par(c, Dados.t("banco_parcela"), "", COR, 22)
		var rt := AppKit.par(c, Dados.t("banco_total"), "")
		var conta := func(q: float):
			valor = q
			var p := Banco.parcela(q, Banco.taxa(linha), prazo)
			rv.text = "R$ " + Dados.reais(q)
			rp.text = "%d × R$ %s" % [prazo, Dados.reais(p)]
			rt.text = "R$ %s (+ R$ %s)" % [Dados.reais(p * prazo), Dados.reais(p * prazo - q)]
		s.value_changed.connect(conta)
		conta.call(valor)
		var b := AppKit.botao(c, Dados.t("banco_assinar"), func():
			if not Banco.contratar(linha, valor, prazo).is_empty():
				Visuais.tocar("contratou")
				Eventos.avisar(Dados.t("banco_assinou", {"v": Dados.reais(valor)}), "bom")
			refazer.call(), Tema.SUCESSO.darkened(0.15), Vector2(0, 56), 21)
		b.name = "Assinar"
	c.add_child(AppKit.paragrafo(Dados.t("banco_regras", {"n": int(Banco.cfg()["atrasos_nome_sujo"]), "m": int(Banco.cfg()["atrasos_tomar"])}), 15, Tema.fraco(0.7)))
	var dir := AppKit.rolagem(corpo)
	dir.add_child(AppKit.rot(Dados.t("banco_dividas"), 22, COR))
	if Banco.emprestimos().is_empty():
		dir.add_child(AppKit.paragrafo(Dados.t("banco_sem_dividas"), 18, Tema.fraco(0.75)))
	for e: Dictionary in Banco.emprestimos():
		var d := AppKit.cartao(dir, Tema.LANCHONETE_CREME, 12)
		d.get_parent().name = "Divida_%d" % int(e["id"])
		var nome := Dados.t("banco_linha_" + str(e["linha"]))
		if str(e.get("terreno", "")) != "":
			nome += " · " + Imperio.nome_terreno(str(e["terreno"]))
		d.add_child(AppKit.rot(nome, 19, COR))
		AppKit.barra(d, float(e["pagas"]) / float(e["prazo"]), COR, 12.0)
		AppKit.par(d, Dados.t("banco_pagas"), "%d / %d" % [int(e["pagas"]), int(e["prazo"])], Tema.TEXTO, 17)
		AppKit.par(d, Dados.t("banco_parcela"), "R$ " + Dados.reais(float(e["parcela"])), Tema.TEXTO, 17)
		AppKit.par(d, Dados.t("banco_devendo"), "R$ " + Dados.reais(float(e["saldo"])), Tema.TEXTO, 17)
		if float(e.get("atrasado", 0.0)) > 0.0:
			AppKit.par(d, Dados.t("banco_atrasado", {"n": int(e["atrasos"])}), "R$ " + Dados.reais(float(e["atrasado"])), AppKit.VERMELHO, 17)
		var q := Banco.valor_pra_quitar(e)
		var b := AppKit.botao(d, Dados.t("banco_quitar", {"v": Dados.reais(q), "e": Dados.reais(Banco.economia_ao_quitar(e))}), func():
			if Banco.quitar(e):
				Visuais.tocar("contratou")
			refazer.call(), Tema.CREME, Vector2(0, 44), 16)
		b.name = "Quitar"
		b.disabled = Banco.disponivel() < q


static func _investir(corpo: Control, refazer: Callable) -> void:
	var v := AppKit.rolagem(corpo)
	var c := AppKit.cartao(v)
	c.add_child(AppKit.rot(Dados.t("banco_cofrinho"), 24, COR))
	if not Imperio.liberado("investir"):
		c.add_child(AppKit.paragrafo(Dados.t("imovel_motivo_nivel", {"n": Imperio.nivel_do_sistema("investir")}), 19, Tema.ALERTA))
		return
	var tem := float(Banco.estado().get("aplicado", 0.0))
	var rende := float(Banco.cfg().get("rendimento", 0.006))
	c.add_child(AppKit.paragrafo(Dados.t("banco_cofrinho_dica", {"p": "%.1f" % (rende * 100.0)}), 18, Tema.fraco(0.8)))
	AppKit.par(c, Dados.t("banco_aplicado"), "R$ " + Dados.reais(tem), COR, 24)
	AppKit.par(c, Dados.t("banco_rende"), "+ R$ " + Dados.reais(tem * rende), AppKit.VERDE)
	AppKit.par(c, Dados.t("banco_rende_mes"), "+ R$ " + Dados.reais(tem * (pow(1.0 + rende, 30.0) - 1.0)), AppKit.VERDE)
	for par in [["banco_aplicar", Banco.conta(), "Aplicar"], ["banco_resgatar", tem, "Resgatar"]]:
		var h := AppKit.linha(c, 6)
		var l := AppKit.rot(Dados.t(par[0]), 18, Tema.fraco(0.8))
		l.custom_minimum_size.x = 190
		h.add_child(l)
		for q in [100.0, 500.0, 1000.0, -1.0]:
			var quanto: float = floorf(float(par[1])) if q < 0.0 else q
			var b := AppKit.botao(h, Dados.t("banco_tudo") if q < 0.0 else "R$ %d" % int(q), func():
				if Banco.aplicar(quanto) if par[2] == "Aplicar" else Banco.resgatar(quanto):
					Visuais.tocar("pop_ui")
				refazer.call(), Tema.CREME, Vector2(110, 46), 17)
			b.name = str(par[2]) + ("Tudo" if q < 0.0 else str(int(q)))
			b.disabled = quanto <= 0.0 or float(par[1]) < quanto


static func _extrato(corpo: Control) -> void:
	for lado in [["banco_extrato_conta", Banco.estado().get("extrato", [])], ["banco_extrato_caixa", Jogo.extrato]]:
		var v := AppKit.coluna(corpo, 6)
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(AppKit.rot(Dados.t(lado[0], {"nome": Imperio.nome(Imperio.atual())}), 22, COR))
		var lista := AppKit.rolagem(v)
		var movs: Array = lado[1]
		if movs.is_empty():
			lista.add_child(AppKit.paragrafo(Dados.t("banco_vazio"), 19, Tema.fraco(0.6)))
		for i in range(movs.size() - 1, maxi(movs.size() - 60, 0) - 1, -1):
			var e: Dictionary = movs[i]
			var q := float(e.get("valor", 0.0))
			var ref := str(e.get("ref", ""))
			var l := AppKit.par(lista, Dados.t("hud_dia", {"dia": int(e.get("dia", 1))}) + " · " + Dados.t("banco_mov_" + str(e.get("tipo", e.get("chave", "outro")))) + (" · " + ref if ref != "" else ""),
				("+ " if q >= 0.0 else "") + AppKit.dinheiro(q), AppKit.cor_do_valor(q), 17)
			(l.get_parent().get_child(0) as Label).clip_text = true
