class_name TelaBalanco
extends TelaBase
## Acerto de contas do fim do dia + a decisão de gestão do ciclo (preço do cardápio).

var sujeira_deixada := 0
var louca_deixada := 0  # pratos que dormiram sujos na pia
var _balanco: Dictionary
var _rot_preco: Label
var _rot_justo: Label


func montar() -> void:
	fechavel = false  # o dia só fecha no "Próximo dia"
	_balanco = Jogo.calcular_balanco()
	titulo.text = Dados.t("balanco_titulo", {"dia": Jogo.dia})
	conteudo.add_theme_constant_override("separation", 10)
	_bilhete_da_familia()
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 18)
	conteudo.add_child(lados)
	var notinha := _coluna(lados, 384)
	_conta(notinha)
	if Negocio.atual().eh_varejo():
		_resumo_varejo(_cartao(notinha))
	else:
		_preco(_cartao(notinha))
	var meio := _coluna(lados, 372)
	meio.add_child(CenaLoja.criar(true, 372.0))
	_o_dia(_cartao(meio))
	_clientes(_coluna(lados, 356))
	var h := linha()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var bt := Tema.botao(Dados.t("balanco_proximo"), _on_proximo, Vector2(340, 68))
	Tema.pintar_botao(bt, Tema.DESTAQUE)
	h.add_child(bt)


func _coluna(lados: Control, largura: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = largura
	v.add_theme_constant_override("separation", 10)
	lados.add_child(v)
	return v


## Cartão claro em volta de um assunto; devolve a coluna de dentro.
func _cartao(pai: Control) -> VBoxContainer:
	var p := PanelContainer.new()
	var c := Tema.cartao(12)
	c.bg_color = Color("#FFFBF2")
	c.shadow_size = 3
	p.add_theme_stylebox_override("panel", c)
	pai.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	return v


## A notinha do caixa: papel branco com a borda de baixo picotada.
func _conta(pai: Control) -> void:
	var p := PanelContainer.new()
	var vazio := StyleBoxEmpty.new()
	vazio.set_content_margin_all(18)
	vazio.content_margin_bottom = 26
	p.add_theme_stylebox_override("panel", vazio)
	p.draw.connect(func():
		var t := p.size
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(t.x, 0)])
		var n := 16
		for i in n + 1:
			pts.append(Vector2(t.x * (1.0 - float(i) / n), t.y - 10.0))
			if i < n:
				pts.append(Vector2(t.x * (1.0 - (i + 0.5) / n), t.y))
		var sombra := pts.duplicate()
		for i in sombra.size():
			sombra[i] += Vector2(0, 5)
		p.draw_colored_polygon(sombra, Color(0.35, 0.2, 0.1, 0.16))
		p.draw_colored_polygon(pts, Color("#FFFFFF"))
		p.draw_rect(Rect2(0, 0, t.x, 8), Tema.DESTAQUE))
	pai.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var grade := GridContainer.new()
	grade.columns = 2
	v.add_child(grade)
	_item(grade, "balanco_vendas", _balanco["vendas"], 1)
	_item(grade, "balanco_gorjetas", _balanco["gorjetas"], 1)
	_item(grade, "balanco_compras", _balanco["compras"], -1)
	_item(grade, "balanco_casa", float(_balanco["aluguel"]) + float(_balanco["luz"]), -1)
	if float(_balanco["salarios"]) > 0.0:
		_item(grade, "balanco_salarios", _balanco["salarios"], -1)
	if float(_balanco.get("roubo", 0.0)) > 0.0:
		_item(grade, "balanco_roubo", _balanco["roubo"], -1)
	var risco := Control.new()
	risco.custom_minimum_size.y = 6
	risco.draw.connect(func(): risco.draw_dashed_line(Vector2(0, 3), Vector2(risco.size.x, 3), Tema.fraco(0.5), 2.0, 8.0))
	v.add_child(risco)
	var g2 := GridContainer.new()
	g2.columns = 2
	v.add_child(g2)
	_item(g2, "balanco_lucro", _balanco["lucro"], 0, 28)
	_item(g2, "balanco_caixa", _balanco["caixa_final"], 0, 22)
	if float(_balanco["caixa_final"]) < 0.0:
		v.add_child(Tema.rotulo(Dados.t("balanco_divida"), 18, Tema.ALERTA))


func _preco(v: VBoxContainer) -> void:
	_rot_preco = Tema.rotulo("", 22, Tema.DESTAQUE)
	v.add_child(_rot_preco)
	var slider := HSlider.new()
	slider.min_value = float(Dados.cfg("preco_mult_min", 0.7))
	slider.max_value = float(Dados.cfg("preco_mult_max", 1.6))
	slider.step = 0.05
	slider.value = Jogo.preco_mult
	slider.custom_minimum_size = Vector2(300, 36)
	slider.value_changed.connect(_on_preco)
	v.add_child(slider)
	_rot_justo = Tema.rotulo("", 17)
	v.add_child(_rot_justo)
	v.add_child(Tema.rotulo(Dados.t("balanco_preco_dica"), 16, Tema.fraco(0.75)))
	_on_preco(Jogo.preco_mult)


## Como foi o dia: gente, estrelas, meta e experiência.
func _o_dia(v: VBoxContainer) -> void:
	v.add_child(Tema.rotulo(Dados.t("balanco_atendidos", {"a": _balanco["atendidos"], "p": _balanco["perdidos"]}), 20))
	_estrelas(v, "balanco_reputacao", Jogo.reputacao)
	if loja != null and loja.has_method("charme_estrelas"):
		_estrelas(v, "balanco_charme", loja.charme_estrelas())
	# XP: clientes do dia + fechar o dia (+ a meta, se bateu). O do fechamento entra ao passar pro próximo dia.
	var a := int(_balanco["atendidos"])
	var m := int(_balanco["meta"])
	if _balanco["bateu_meta"]:
		v.add_child(Tema.rotulo(Dados.t("balanco_meta_ok", {"a": a, "m": m, "xp": Progressao.xp_da_meta()}), 20, Tema.SUCESSO.darkened(0.35)))
	else:
		v.add_child(Tema.rotulo(Dados.t("balanco_meta_nao", {"a": a, "m": m}), 20))
	var xp_dia := int(_balanco["xp_clientes"]) + int(_balanco["xp_fechamento"])
	var xp_total := Jogo.xp + int(_balanco["xp_fechamento"])
	v.add_child(Tema.rotulo(Dados.t("balanco_xp", {"xp": AppEvolucao.inteiro(xp_dia)}), 20, Tema.DESTAQUE))
	v.add_child(Tema.rotulo(Dados.t("balanco_nivel",
		{"n": Jogo.nivel, "xp": AppEvolucao.inteiro(xp_total), "prox": AppEvolucao.inteiro(maxi(Jogo.xp_do_nivel(Jogo.nivel + 1), xp_total))}), 17, Tema.fraco(0.85)))
	_xp_por_tipo(v)
	if louca_deixada > 0:
		v.add_child(Tema.rotulo(Dados.t("balanco_louca", {"n": louca_deixada}), 18, Tema.ALERTA))
	if sujeira_deixada > 0:
		v.add_child(Tema.rotulo(Dados.t("balanco_sujeira", {"n": sujeira_deixada}), 18, Tema.ALERTA))


## "Reputação:" e as estrelas desenhadas do lado.
func _estrelas(v: VBoxContainer, chave: String, nota: float) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	var r := Tema.rotulo(Dados.t(chave, {"estrelas": ""}).strip_edges(), 20)
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(r)
	h.add_child(Tema.estrelas(nota, 28.0))


## De onde veio o XP de hoje: um pontinho da cor e o nome de cada categoria que rendeu.
func _xp_por_tipo(v: VBoxContainer) -> void:
	var cat: Dictionary = Progressao.estado()["hoje"].get("cat", {}).duplicate()
	if int(Progressao.estado()["hoje"].get("dia", -1)) != Jogo.dia:
		cat = {}
	for x in Progressao.do_fechamento(float(_balanco["lucro"])):
		var k := Progressao.categoria(x[0])
		cat[k] = int(cat.get(k, 0)) + int(float(x[2]) * int(x[1]))
	var l := HFlowContainer.new()
	l.name = "XpPorTipo"
	l.add_theme_constant_override("h_separation", 12)
	for k: String in Dados.evolucao["categorias"]:
		if int(cat.get(k, 0)) <= 0:
			continue
		var h := AppKit.linha(l, 5)
		var b := Control.new()
		b.custom_minimum_size = Vector2(12, 12)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.draw.connect(func(): b.draw_circle(Vector2(6, 6), 6.0, AppEvolucao.cor_da_categoria(k), true, -1.0, true))
		h.add_child(b)
		h.add_child(AppKit.rot("%s +%s" % [Dados.t("evo_cat_" + k), AppEvolucao.inteiro(int(cat[k]))], 17, Tema.fraco(0.85)))
	v.add_child(l)


## Nos primeiros dias a família deixa um bilhete: carinho e uma dica do que mais deu errado hoje (Escola.bilhete).
func _bilhete_da_familia() -> void:
	var b := Escola.bilhete()
	if b.is_empty():
		return
	var papel := PanelContainer.new()
	papel.name = "BilheteFamilia"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFF3B0")
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	papel.add_theme_stylebox_override("panel", sb)
	conteudo.add_child(papel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	papel.add_child(h)
	var cara := PainelReceita.imagem("mao_gesto", 72)
	cara.texture = Escola.retrato(b["id"])
	cara.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(cara)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Tema.rotulo(Dados.t("bilhete_titulo", {"nome": Escola.nome(b["id"])}), 17, Tema.DESTAQUE.darkened(0.2)))
	v.add_child(Tema.rotulo(b["texto"], 20))
	if b["dica"] != "":
		v.add_child(Tema.rotulo(b["dica"], 18, Tema.fraco(0.9)))


## Loja de prateleira: o preço é por produto (computador), então aqui vai o que a mercadoria rendeu.
func _resumo_varejo(v: VBoxContainer) -> void:
	var h := Mercadoria.hoje()
	var valor := float(h["valor"])
	v.add_child(Tema.rotulo(Dados.t("balanco_varejo", {"n": int(h["itens"]), "m": Dados.reais(valor - float(h["cmv"])), "p": roundi((1.0 - float(h["cmv"]) / maxf(valor, 0.01)) * 100.0) if valor > 0.0 else 0}), 21, Tema.DESTAQUE))
	var top: Array = Mercadoria.estado()["vendas"].keys().filter(func(k): return int(Mercadoria.estado()["vendas"][k].get("hoje", 0)) > 0)
	top.sort_custom(func(a, b): return int(Mercadoria.estado()["vendas"][a]["hoje"]) > int(Mercadoria.estado()["vendas"][b]["hoje"]))
	if not top.is_empty():
		v.add_child(Tema.rotulo(Dados.t("balanco_varejo_top", {"lista": ", ".join(top.slice(0, 3).map(func(k): return Mercadoria.nome(k)))}), 18))
	if int(h["perdas"]) > 0:
		v.add_child(Tema.rotulo(Dados.t("balanco_varejo_faltou", {"n": int(h["perdas"])}), 18, Tema.ALERTA))
	if top.is_empty():
		v.add_child(Tema.rotulo(Dados.t("balanco_varejo_dica"), 17, Tema.fraco(0.7)))


## Quem veio hoje (prato, nota e gorjeta) e o que mexeu na reputação.
func _clientes(col: VBoxContainer) -> void:
	var porque := motivos()
	if not porque.is_empty():
		var v := _cartao(col)
		v.name = "PorQue"
		v.add_child(Tema.rotulo(Dados.t("cv_por_que"), 20, Tema.DESTAQUE))
		for m: Dictionary in porque:
			v.add_child(Tema.rotulo(("▲ " if m["bom"] else "▼ ") + str(m["t"]), 17, Tema.SUCESSO.darkened(0.35) if m["bom"] else Tema.ALERTA))
	var cartao := _cartao(col)
	(cartao.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	cartao.add_child(Tema.rotulo(Dados.t("balanco_clientes"), 20, Tema.DESTAQUE))
	var rolar := ScrollContainer.new()
	rolar.custom_minimum_size = Vector2(0, 180)
	rolar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cartao.add_child(rolar)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # sem isso, texto que quebra linha saía uma letra embaixo da outra
	lista.add_theme_constant_override("separation", 6)
	rolar.add_child(lista)
	var clientes: Array = Jogo.registro.get("clientes", [])
	if clientes.is_empty():
		lista.add_child(Tema.rotulo(Dados.t("balanco_sem_clientes"), 18, Tema.fraco(0.7)))
	for c: Dictionary in clientes:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		lista.add_child(h)
		var nome := Tema.rotulo("%s · %s" % [str(c["nome"]), str(c["texto"]) if c.has("texto") else Dados.t("receita_" + str(c["receita"]))], 16)
		nome.autowrap_mode = TextServer.AUTOWRAP_OFF
		nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nome)
		h.add_child(Tema.estrelas(float(c["nota"]), 17.0))
		var gorjeta := float(c.get("gorjeta", 0.0))
		var g := Tema.rotulo(("+" + Dados.reais(gorjeta)) if gorjeta > 0.0 else "", 16, Tema.SUCESSO.darkened(0.35))
		g.autowrap_mode = TextServer.AUTOWRAP_OFF
		g.custom_minimum_size.x = 54
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(g)


## O que mexeu na reputação hoje, do que mais pesou pro que menos: [{t, bom}], até 4.
static func motivos() -> Array:
	var n := {"otimo": 0, "trocado": 0, "espera": 0, "ponto": 0, "caro": 0, "perdido": int(Jogo.registro.get("perdidos", 0))}
	for c: Dictionary in Jogo.registro.get("clientes", []):
		if not c.has("etapas"):
			continue
		var et: Dictionary = c["etapas"]
		if float(c["nota"]) >= 4.5:
			n["otimo"] += 1
			continue
		if float(et.get("montagem", 5.0)) < 3.0:
			n["trocado"] += 1
		elif float(et.get("ponto", 5.0)) < 3.0:
			n["ponto"] += 1
		if float(et.get("espera", 5.0)) < 3.5:
			n["espera"] += 1
		if bool(c.get("caro", false)):
			n["caro"] += 1
	var r := []
	for k: String in n:
		if int(n[k]) > 0:
			r.append({"k": k, "n": int(n[k]), "bom": k == "otimo", "t": Dados.t("cv_mot_" + k, {"n": int(n[k])})})
	r.sort_custom(func(a, b): return a["n"] > b["n"])
	return r.slice(0, 4)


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
		cor = Tema.SUCESSO.darkened(0.35) if v > 0.0 else Tema.TEXTO
	else:
		cor = Tema.SUCESSO.darkened(0.35) if v >= 0.0 else Tema.ALERTA
		texto = ("− " if v < 0.0 else "") + texto
	var l := Tema.rotulo(texto, fonte, cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade.add_child(l)


func _on_preco(v: float) -> void:
	Jogo.preco_mult = v
	_rot_preco.text = Dados.t("balanco_preco", {"pct": int(round(v * 100))})
	var justo := int(Bairro.preco_justo() * 100.0 + 0.1)
	var passou := v * 100.0 > justo + 0.5
	_rot_justo.text = Dados.t("cv_preco_caro" if passou else "cv_preco_justo", {"pct": justo})
	_rot_justo.add_theme_color_override("font_color", Tema.ALERTA if passou else Tema.SUCESSO.darkened(0.35))


func _on_proximo() -> void:
	if not Lousa.vale():
		loja.proximo_dia(_balanco)
		return
	var t := TelaLousa.new()  # o jogador escolhe que dia vai ser
	t.loja = loja
	t.balanco = _balanco
	loja.fechar_tela()
	loja.abrir_tela(t)
