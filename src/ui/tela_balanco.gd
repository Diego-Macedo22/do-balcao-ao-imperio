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
	painel.custom_minimum_size = Vector2(760, 0)
	conteudo.add_theme_constant_override("separation", 6)
	_bilhete_da_familia()
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 40)
	grade.columns = 2
	conteudo.add_child(grade)
	_item(grade, "balanco_vendas", _balanco["vendas"], 1)
	_item(grade, "balanco_gorjetas", _balanco["gorjetas"], 1)
	_item(grade, "balanco_compras", _balanco["compras"], -1)
	_item(grade, "balanco_casa", float(_balanco["aluguel"]) + float(_balanco["luz"]), -1)
	if float(_balanco["salarios"]) > 0.0:
		_item(grade, "balanco_salarios", _balanco["salarios"], -1)
	if float(_balanco.get("roubo", 0.0)) > 0.0:
		_item(grade, "balanco_roubo", _balanco["roubo"], -1)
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
		conteudo.add_child(Tema.rotulo(Dados.t("balanco_meta_ok", {"a": a, "m": m, "xp": Progressao.xp_da_meta()}), 22, Tema.SUCESSO.darkened(0.35)))
	else:
		conteudo.add_child(Tema.rotulo(Dados.t("balanco_meta_nao", {"a": a, "m": m}), 22))
	var xp_dia := int(_balanco["xp_clientes"]) + int(_balanco["xp_fechamento"])
	var xp_total := Jogo.xp + int(_balanco["xp_fechamento"])
	conteudo.add_child(Tema.rotulo(Dados.t("balanco_xp", {"xp": AppEvolucao.inteiro(xp_dia)}) + "  ·  " + Dados.t("balanco_nivel",
		{"n": Jogo.nivel, "xp": AppEvolucao.inteiro(xp_total), "prox": AppEvolucao.inteiro(maxi(Jogo.xp_do_nivel(Jogo.nivel + 1), xp_total))}), 22, Tema.DESTAQUE))
	_xp_por_tipo()
	if louca_deixada > 0:
		conteudo.add_child(Tema.rotulo(Dados.t("balanco_louca", {"n": louca_deixada}), 22, Tema.ALERTA))
	if sujeira_deixada > 0:
		conteudo.add_child(Tema.rotulo(Dados.t("balanco_sujeira", {"n": sujeira_deixada}), 22, Tema.ALERTA))
	if float(_balanco["caixa_final"]) < 0.0:
		conteudo.add_child(Tema.rotulo(Dados.t("balanco_divida"), 22, Tema.ALERTA))
	if Negocio.atual().eh_varejo():
		_resumo_varejo()
		return
	_rot_preco = Tema.rotulo("", 24, Tema.DESTAQUE)
	conteudo.add_child(_rot_preco)
	var slider := HSlider.new()
	slider.min_value = float(Dados.cfg("preco_mult_min", 0.7))
	slider.max_value = float(Dados.cfg("preco_mult_max", 1.6))
	slider.step = 0.05
	slider.value = Jogo.preco_mult
	slider.custom_minimum_size = Vector2(600, 36)
	slider.value_changed.connect(_on_preco)
	conteudo.add_child(slider)
	_rot_justo = Tema.rotulo("", 18)
	conteudo.add_child(_rot_justo)
	conteudo.add_child(Tema.rotulo(Dados.t("balanco_preco_dica"), 18, Tema.fraco(0.7)))
	_on_preco(Jogo.preco_mult)
	var h := linha()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(Tema.botao(Dados.t("balanco_proximo"), _on_proximo, Vector2(300, 72)))
	_coluna_clientes()


## De onde veio o XP de hoje: um pontinho da cor e o nome de cada categoria que rendeu.
func _xp_por_tipo() -> void:
	var cat: Dictionary = Progressao.estado()["hoje"].get("cat", {}).duplicate()
	if int(Progressao.estado()["hoje"].get("dia", -1)) != Jogo.dia:
		cat = {}
	for x in Progressao.do_fechamento(float(_balanco["lucro"])):
		var k := Progressao.categoria(x[0])
		cat[k] = int(cat.get(k, 0)) + int(float(x[2]) * int(x[1]))
	var l := HFlowContainer.new()
	l.name = "XpPorTipo"
	l.add_theme_constant_override("h_separation", 16)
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
	conteudo.add_child(l)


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
func _resumo_varejo() -> void:
	var h := Mercadoria.hoje()
	var valor := float(h["valor"])
	conteudo.add_child(Tema.rotulo(Dados.t("balanco_varejo", {"n": int(h["itens"]), "m": Dados.reais(valor - float(h["cmv"])), "p": roundi((1.0 - float(h["cmv"]) / maxf(valor, 0.01)) * 100.0) if valor > 0.0 else 0}), 24, Tema.DESTAQUE))
	var top: Array = Mercadoria.estado()["vendas"].keys().filter(func(k): return int(Mercadoria.estado()["vendas"][k].get("hoje", 0)) > 0)
	top.sort_custom(func(a, b): return int(Mercadoria.estado()["vendas"][a]["hoje"]) > int(Mercadoria.estado()["vendas"][b]["hoje"]))
	if not top.is_empty():
		conteudo.add_child(Tema.rotulo(Dados.t("balanco_varejo_top", {"lista": ", ".join(top.slice(0, 3).map(func(k): return Mercadoria.nome(k)))}), 19))
	if int(h["perdas"]) > 0:
		conteudo.add_child(Tema.rotulo(Dados.t("balanco_varejo_faltou", {"n": int(h["perdas"])}), 19, Tema.ALERTA))
	if top.is_empty():
		conteudo.add_child(Tema.rotulo(Dados.t("balanco_varejo_dica"), 17, Tema.fraco(0.7)))
	var b := linha()
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(Tema.botao(Dados.t("balanco_proximo"), _on_proximo, Vector2(300, 72)))
	_coluna_clientes()


## Do lado: você de avental (com o chapéu do vestiário) e os clientes do dia, com nota e gorjeta (Papa Louie).
func _coluna_clientes() -> void:
	var esquerda := VBoxContainer.new()
	esquerda.add_theme_constant_override("separation", 6)
	for filho in conteudo.get_children():
		if filho != titulo:
			filho.reparent(esquerda)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 28)
	conteudo.add_child(lados)
	lados.add_child(esquerda)
	var direita := VBoxContainer.new()
	direita.add_theme_constant_override("separation", 4)
	direita.custom_minimum_size.x = 330
	lados.add_child(direita)
	var porque := motivos()
	direita.add_child(RetratoChef.criar(Vector2(330, 250 if porque.is_empty() else 170)))
	if not porque.is_empty():
		var v := VBoxContainer.new()
		v.name = "PorQue"
		v.add_theme_constant_override("separation", 2)
		direita.add_child(v)
		v.add_child(Tema.rotulo(Dados.t("cv_por_que"), 20, Tema.DESTAQUE))
		for m: Dictionary in porque:
			v.add_child(Tema.rotulo(("▲ " if m["bom"] else "▼ ") + str(m["t"]), 17, Tema.SUCESSO.darkened(0.35) if m["bom"] else Tema.ALERTA))
	direita.add_child(Tema.rotulo(Dados.t("balanco_clientes"), 22, Tema.DESTAQUE))
	var rolar := ScrollContainer.new()
	rolar.custom_minimum_size = Vector2(330, 260 if porque.is_empty() else 200)
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	direita.add_child(rolar)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # sem isso, texto que quebra linha saía uma letra embaixo da outra
	rolar.add_child(lista)
	var clientes: Array = Jogo.registro.get("clientes", [])
	if clientes.is_empty():
		lista.add_child(Tema.rotulo(Dados.t("balanco_sem_clientes"), 18, Tema.fraco(0.7)))
	for c in clientes:
		var gorjeta := float(c.get("gorjeta", 0.0))
		var linha_c := Tema.rotulo("%s · %s  %s%s" % [str(c["nome"]), str(c["texto"]) if c.has("texto") else Dados.t("receita_" + str(c["receita"])),
			Pedido.estrelas(float(c["nota"])), ("  +R$ " + Dados.reais(gorjeta)) if gorjeta > 0.0 else ""], 17)
		linha_c.autowrap_mode = TextServer.AUTOWRAP_OFF
		lista.add_child(linha_c)
	painel.custom_minimum_size.x = 1140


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
