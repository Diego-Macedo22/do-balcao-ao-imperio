class_name TelaBalanco
extends TelaBase
## Fim do dia: o resumo (quanto sobrou, por que a reputação mexeu) e, num botão, as contas completas.
## Acerto de contas do fim do dia + a decisão de gestão do ciclo (preço do cardápio).

var sujeira_deixada := 0
var louca_deixada := 0  # pratos que dormiram sujos na pia
var _balanco: Dictionary
var _rot_preco: Label
var _resumo: VBoxContainer
var _contas: VBoxContainer
var _bt_contas: Button


func montar() -> void:
	fechavel = false  # o dia só fecha no "Próximo dia"
	_balanco = Jogo.calcular_balanco()
	titulo.text = Dados.t("balanco_titulo", {"dia": Jogo.dia})
	conteudo.add_theme_constant_override("separation", 10)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 28)
	conteudo.add_child(lados)
	var esquerda := VBoxContainer.new()
	esquerda.custom_minimum_size = Vector2(780, 0)
	esquerda.add_theme_constant_override("separation", 10)
	lados.add_child(esquerda)
	_resumo = VBoxContainer.new()
	_resumo.name = "Resumo"
	_resumo.add_theme_constant_override("separation", 14)
	esquerda.add_child(_resumo)
	_contas = VBoxContainer.new()
	_contas.name = "Contas"
	_contas.add_theme_constant_override("separation", 4)
	_contas.visible = false
	esquerda.add_child(_contas)
	_montar_resumo()
	_montar_contas(_contas)
	if (Jogo.amanha.get("opcoes", []) as Array).is_empty():  # com a lousa, o preço se decide lá, vendo o que vem
		_rot_preco = Tema.rotulo("", 24, Tema.DESTAQUE)
		esquerda.add_child(_rot_preco)
		esquerda.add_child(TelaLousa.slider_preco(_on_preco))
		esquerda.add_child(Tema.rotulo(Dados.t("balanco_preco_dica"), 20, Color(Tema.TEXTO, 0.7)))
		_on_preco(Jogo.preco_mult)
	_coluna_clientes(lados)
	var h := linha()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_bt_contas = Tema.botao(Dados.t("resumo_contas"), _trocar_lado, Vector2(260, 84))
	h.add_child(_bt_contas)
	var bt := Tema.botao(Dados.t("balanco_proximo" if _rot_preco != null else "balanco_ver_lousa"), _on_proximo, Vector2(360, 84))
	bt.name = "Proximo"
	Tema.pintar_botao(bt, Tema.DESTAQUE)
	h.add_child(bt)


func _trocar_lado() -> void:
	_contas.visible = not _contas.visible
	_resumo.visible = not _contas.visible
	_bt_contas.text = Dados.t("resumo_voltar" if _contas.visible else "resumo_contas")


## Três números grandes e o porquê da reputação ter mexido: o que dá pra fazer melhor amanhã.
func _montar_resumo() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_resumo.add_child(h)
	var lucro := float(_balanco["lucro"])
	var saiu := float(_balanco["compras"]) + float(_balanco["melhorias"]) + float(_balanco["multas"]) + float(_balanco["contas"])
	_numero(h, "R$ " + Dados.reais(absf(lucro)), Dados.t("resumo_sobrou" if lucro >= 0.0 else "resumo_faltou"),
		Dados.t("resumo_vendeu", {"v": "%.0f" % (lucro + saiu), "g": "%.0f" % saiu}), Tema.LANCHONETE_VERDE if lucro >= 0.0 else Tema.ALERTA)
	var antes := float(Jogo.registro.get("reputacao_inicio", Jogo.reputacao))
	var seta := " ▲" if Jogo.reputacao - antes >= 0.05 else (" ▼" if antes - Jogo.reputacao >= 0.05 else "")
	_numero(h, "%s → %s%s" % [_nota(antes), _nota(Jogo.reputacao), seta], Dados.t("resumo_fama"),
		Bairro.dados_fama().get("nome", ""), Color("#D98A2B"))
	_numero(h, Dados.t("resumo_meta", {"a": int(_balanco["atendidos"]), "m": int(_balanco["meta"])}), Dados.t("resumo_clientes"),
		Dados.t("resumo_xp", {"xp": int(_balanco["xp_clientes"]) + int(_balanco["xp_fechamento"])}), Tema.DESTAQUE)
	var cartao := _cartao(_resumo)
	cartao.add_child(Tema.rotulo(Dados.t("resumo_porque"), 22, Tema.DESTAQUE))
	for m in motivos():
		cartao.add_child(Tema.rotulo(("▲  " if m[0] else "▼  ") + str(m[1]), 21, Tema.LANCHONETE_VERDE.darkened(0.2) if m[0] else Tema.ALERTA.darkened(0.1)))
	if str(Jogo.amanha.get("placar", "")) != "":
		_resumo.add_child(Tema.rotulo(str(Jogo.amanha["placar"]), 21))
	for k in ["fiado", "cortesia"]:
		if float(_balanco.get(k, 0.0)) > 0.0:
			_resumo.add_child(Tema.rotulo(Dados.t("balanco_" + k, {"valor": Dados.reais(float(_balanco[k]))}), 21))
	if float(_balanco["caixa_final"]) < 0.0:
		_resumo.add_child(Tema.rotulo(Dados.t("balanco_divida"), 21, Tema.ALERTA))


static func _nota(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")


## [[bom?, texto]]: o que subiu e o que derrubou a reputação hoje, com o nome de quem reclamou.
func motivos() -> Array:
	var felizes := 0
	var culpa := {"ingrediente": [], "ponto": [], "espera": [], "caro": []}
	for c in Jogo.registro.get("clientes", []):
		if bool(c.get("caro", false)):
			(culpa["caro"] as Array).append(str(c["nome"]))
		if float(c["nota"]) >= 4.0:
			felizes += 1
			continue
		var et: Dictionary = c.get("etapas", {})
		if bool(c.get("caro", false)) and float(et.get("montagem", 5.0)) >= 4.0 and float(et.get("ponto", 5.0)) >= 4.0:
			continue
		var pior := "espera"
		var menor := float(et.get("espera", 5.0))
		for par in [["ingrediente", "montagem"], ["ponto", "ponto"]]:
			if float(et.get(par[1], 5.0)) < menor:
				menor = float(et[par[1]])
				pior = par[0]
		(culpa[pior] as Array).append(str(c["nome"]))
	var l: Array = []
	if felizes > 0:
		l.append([true, Dados.t("resumo_felizes", {"n": felizes})])
	for k in culpa:
		if not culpa[k].is_empty():
			var quem := ", ".join((culpa[k] as Array).slice(0, 4)) + ("..." if culpa[k].size() > 4 else "")
			l.append([false, Dados.t("resumo_" + k, {"n": culpa[k].size(), "quem": quem})])
	for par in [["perdidos", int(_balanco["perdidos"])], ["sujeira", sujeira_deixada], ["louca", louca_deixada]]:
		if par[1] > 0:
			l.append([false, Dados.t("resumo_" + par[0], {"n": par[1]})])
	if not l.any(func(m): return not m[0]):
		l.append([true, Dados.t("resumo_calmo")])
	return l


func _cartao(pai: Control) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFF1D6")
	sb.border_color = Tema.BORDA
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", sb)
	pai.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	return v


func _numero(pai: Control, grande: String, nome: String, pe: String, cor: Color) -> void:
	var v := _cartao(pai)
	for l: Label in [Tema.titulo(grande, 34, cor), Tema.rotulo(nome, 21), Tema.rotulo(pe, 18, Color(Tema.TEXTO, 0.7))]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_child(l)


## A conta inteira, linha por linha.
func _montar_contas(conteudo: Control) -> void:
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 40)
	grade.columns = 2
	conteudo.add_child(grade)
	_item(grade, "balanco_vendas", _balanco["vendas"], 1)
	_item(grade, "balanco_gorjetas", _balanco["gorjetas"], 1)
	for k in ["moveis", "bairro"]:
		if float(_balanco.get(k, 0.0)) > 0.0:
			_item(grade, "balanco_" + k, _balanco[k], 1)
	_item(grade, "balanco_compras", _balanco["compras"], -1)
	for k in ["melhorias", "multas"]:
		if float(_balanco.get(k, 0.0)) > 0.0:
			_item(grade, "balanco_" + k, _balanco[k], -1)
	_item(grade, "balanco_aluguel", _balanco["aluguel"], -1)
	_item(grade, "balanco_luz", _balanco["luz"], -1)
	if float(_balanco["salarios"]) > 0.0:
		_item(grade, "balanco_salarios", _balanco["salarios"], -1)
	conteudo.add_child(HSeparator.new())
	var g2 := GridContainer.new()
	g2.columns = 2
	g2.add_theme_constant_override("h_separation", 40)
	conteudo.add_child(g2)
	_item(g2, "balanco_lucro", _balanco["lucro"], 0, 30)
	_item(g2, "balanco_caixa", _balanco["caixa_final"], 0, 26)
	var estrelas := "★".repeat(int(round(Jogo.reputacao))) + "☆".repeat(5 - int(round(Jogo.reputacao)))
	conteudo.add_child(Tema.rotulo(Dados.t("balanco_atendidos", {"a": _balanco["atendidos"], "p": _balanco["perdidos"]}), 22))
	conteudo.add_child(Tema.rotulo(Dados.t("balanco_reputacao", {"estrelas": estrelas}), 22))
	if loja != null and loja.has_method("charme_estrelas"):
		conteudo.add_child(Tema.rotulo(Dados.t("balanco_charme", {"estrelas": Charme.texto_estrelas(loja.charme_estrelas())}), 22))
	# XP: clientes do dia + fechar o dia (+ a meta, se bateu). O do fechamento entra ao passar pro próximo dia.
	var a := int(_balanco["atendidos"])
	var m := int(_balanco["meta"])
	if _balanco["bateu_meta"]:
		conteudo.add_child(Tema.rotulo(Dados.t("balanco_meta_ok", {"a": a, "m": m, "xp": int(Dados.progressao.get("xp_meta", 50))}), 22, Tema.SUCESSO))
	else:
		conteudo.add_child(Tema.rotulo(Dados.t("balanco_meta_nao", {"a": a, "m": m}), 22))
	var xp_dia := int(_balanco["xp_clientes"]) + int(_balanco["xp_fechamento"])
	conteudo.add_child(Tema.rotulo(Dados.t("balanco_xp", {"xp": xp_dia}) + "  ·  " + Dados.t("balanco_nivel",
		{"n": Jogo.nivel_de_xp(Jogo.xp + int(_balanco["xp_fechamento"])), "xp": Jogo.xp + int(_balanco["xp_fechamento"]),
		"prox": maxi(Jogo.xp_do_nivel(Jogo.nivel_de_xp(Jogo.xp + int(_balanco["xp_fechamento"])) + 1), Jogo.xp + int(_balanco["xp_fechamento"]))}), 22, Tema.DESTAQUE))
	if float(_balanco["caixa_final"]) < 0.0:
		conteudo.add_child(Tema.rotulo(Dados.t("balanco_divida"), 22, Tema.ALERTA))


## Do lado: você de avental (com o chapéu do vestiário) e os clientes do dia, com nota e gorjeta (Papa Louie).
func _coluna_clientes(lados: HBoxContainer) -> void:
	var direita := VBoxContainer.new()
	direita.add_theme_constant_override("separation", 4)
	direita.custom_minimum_size.x = 330
	lados.add_child(direita)
	direita.add_child(RetratoChef.criar(Vector2(330, 250)))
	direita.add_child(Tema.rotulo(Dados.t("balanco_clientes"), 22, Tema.DESTAQUE))
	var rolar := ScrollContainer.new()
	rolar.custom_minimum_size = Vector2(330, 260)
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	direita.add_child(rolar)
	var lista := VBoxContainer.new()
	rolar.add_child(lista)
	var clientes: Array = Jogo.registro.get("clientes", [])
	if clientes.is_empty():
		lista.add_child(Tema.rotulo(Dados.t("balanco_sem_clientes"), 18, Color(Tema.TEXTO, 0.7)))
	for c in clientes:
		var gorjeta := float(c.get("gorjeta", 0.0))
		var linha_c := Tema.rotulo("%s · %s  %s%s" % [str(c["nome"]), Dados.nome_receita(str(c["receita"])),
			Pedido.estrelas(float(c["nota"])), ("  +R$ " + Dados.reais(gorjeta)) if gorjeta > 0.0 else ""], 17)
		linha_c.autowrap_mode = TextServer.AUTOWRAP_OFF
		lista.add_child(linha_c)


func _item(grade: GridContainer, chave: String, valor, sinal: int, fonte: int = 22) -> void:
	var nome := Tema.rotulo(Dados.t(chave), fonte)
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	grade.add_child(nome)
	var v := float(valor)
	var cor := Tema.TEXTO
	var texto := "R$ " + Dados.reais(absf(v))
	if sinal < 0:
		texto = "− " + texto
		cor = Tema.ALERTA if v > 0.0 else Tema.TEXTO
	elif sinal > 0:
		texto = "+ " + texto
		cor = Tema.SUCESSO if v > 0.0 else Tema.TEXTO
	else:
		cor = Tema.SUCESSO if v >= 0.0 else Tema.ALERTA
		texto = ("− " if v < 0.0 else "") + texto
	var l := Tema.rotulo(texto, fonte, cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade.add_child(l)


func _on_preco(v: float) -> void:
	Jogo.preco_mult = v
	_rot_preco.text = TelaLousa.texto_preco(v)


func _on_proximo() -> void:
	loja.depois_do_balanco(_balanco)
