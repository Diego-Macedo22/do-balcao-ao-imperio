class_name TelaLaboratorio
extends TelaBase
## A entrada do Demo & Testes, no menu do começo: escolhe em que negócio cair, tudo liberado. A carreira não é tocada.

signal abriu


func montar() -> void:
	titulo.text = Dados.t("lab_titulo")
	var sub := Tema.rotulo(Dados.t("lab_entrada"), 20, Tema.fraco(0.85))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.custom_minimum_size.x = 940
	conteudo.add_child(sub)
	if Laboratorio.tem_partida():
		var c := Tema.botao(Dados.t("lab_continuar"), func():
			if Laboratorio.continuar():
				_ir(), Vector2(0, 64))
		c.name = "ContinuarTestes"
		Tema.pintar_botao(c, Tema.SUCESSO.darkened(0.12))
		conteudo.add_child(c)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	conteudo.add_child(g)
	for ramo: String in Negocio.todos(true):
		var n := Negocio.de(ramo)
		g.add_child(_cartao(n.nome(), Dados.t("lab_ramo_" + ramo), str(n.dados.get("icone", "")), n.cor(), "Lab_" + ramo, func():
			Laboratorio.comecar(ramo)
			_ir()))
	g.add_child(_cartao(Dados.t("lab_rede"), Dados.t("lab_rede_sub"), "app_vendas", AppRede.COR, "Lab_rede", func():
		Laboratorio.comecar(Negocio.PADRAO, "mina", true)
		_ir()))


func _ir() -> void:
	abriu.emit()


static func _cartao(nome: String, sub: String, icone: String, cor: Color, id: String, f: Callable) -> Button:
	var b := Tema.botao("", f, Vector2(306, 124))
	b.name = id
	Tema.pintar_botao(b, cor)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 12
	h.offset_right = -10
	h.offset_bottom = -8
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var t := TextureRect.new()
	t.texture = Visuais.icone(icone) if icone != "" else null
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(76, 76)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(t)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	for par in [[nome, 23], [sub, 15]]:
		var l := Tema.rotulo(par[0], par[1], Tema.TEXTO if cor.get_luminance() > 0.6 else Tema.TEXTO_CLARO)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(l)
	return b
