class_name AppCardapio
extends RefCounted
## O app Cardápio do computador (regras em Cardapio): a lista dos pratos da loja por cozinha, com a estrela de maestria e
## a chave de pôr/tirar, e o passaporte com os selos e o dia temático.

const CARD := Vector2(186, 236)


static func _grade(area: VBoxContainer, colunas: int, alto := 0.0) -> GridContainer:
	var rolar := ScrollContainer.new()
	rolar.name = "Rolar"
	rolar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolar.custom_minimum_size.y = alto
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.add_child(rolar)
	var g := GridContainer.new()
	g.columns = colunas
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	rolar.add_child(g)
	return g


static func _estrelas(n: int, tam := 26) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in 3:
		var e := PainelReceita.imagem("estrela", tam)
		e.modulate = Color.WHITE if k < n else Color(0.35, 0.3, 0.28, 0.25)
		h.add_child(e)
	return h


static func _centro(texto: String, tam: int, cor := Tema.TEXTO) -> Label:
	var l := Tema.rotulo(texto, tam, cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# --- Cardápio -------------------------------------------------------------------------------------

static var filtro := "todas"


static func montar_cardapio(pc: TelaComputador, area: VBoxContainer) -> void:
	var loja := pc.loja
	var possiveis: Array = loja.receitas_da_loja() if loja != null else Jogo.receitas_disponiveis()
	var cozinhas: Array = ["todas"]
	for id in possiveis:
		if not cozinhas.has(Cardapio.cozinha(id)):
			cozinhas.append(Cardapio.cozinha(id))
	if not cozinhas.has(filtro):
		filtro = "todas"
	if Jogo.ramo == Negocio.PADRAO and loja != null:  # Especial do Dia: criar, publicar e ver como está
		var be := Tema.botao(Dados.t("especial_hoje", {"nome": EspecialDaCasa.nome(), "n": EspecialDaCasa.vendidos()}) if EspecialDaCasa.vale_hoje() else Dados.t("especial_abrir"), func():
			var t := TelaEspecial.new()
			t.loja = loja
			loja.fechar_tela()
			loja.abrir_tela(t), Vector2(0, 58))
		be.name = "EspecialDoDia"
		Tema.pintar_botao(be, Tema.SUCESSO)
		Tema.por_icone(be, "prato_x_tudo", 44)
		area.add_child(be)
	var topo := HFlowContainer.new()
	topo.add_theme_constant_override("h_separation", 6)
	topo.add_theme_constant_override("v_separation", 6)
	area.add_child(topo)
	for c in cozinhas:
		var b := Tema.botao(Dados.t("cardapio_todas" if c == "todas" else "cozinha_" + c), func():
			filtro = c
			pc._mostrar_aba("cardapio"), Vector2(118, 46))
		b.name = "Cozinha_" + c
		Tema.letra(b, 18)
		Tema.pintar_botao(b, Tema.DESTAQUE.darkened(0.1) if c == filtro else Tema.CREME)
		topo.add_child(b)
	var conta := Tema.rotulo("", 18, Tema.fraco(0.8))
	conta.name = "Conta"
	area.add_child(conta)
	var grade := _grade(area, 6)
	var lista := possiveis.filter(func(i): return filtro == "todas" or Cardapio.cozinha(i) == filtro)
	for id in lista:
		grade.add_child(_card(id, possiveis, conta))
	_contar(conta, possiveis)


static func _contar(conta: Label, possiveis: Array) -> void:
	conta.text = Dados.t("cardapio_conta", {"n": possiveis.filter(Cardapio.ativo).size(), "total": possiveis.size()})


static func _card(id: String, possiveis: Array, conta: Label) -> Control:
	var b := Button.new()
	b.name = "Prato_" + id
	b.custom_minimum_size = CARD
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Tema.pintar_botao(b, Tema.LANCHONETE_CREME)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 8
	v.offset_bottom = -12
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(_foto("prato_" + id, 96))
	v.add_child(_centro(Dados.nome_receita(id), 17))
	v.add_child(_centro("R$ " + Dados.reais(Jogo.preco_receita(id)), 18, Tema.SUCESSO.darkened(0.35)))
	v.add_child(_estrelas(Cardapio.estrelas(id)))
	var falta := Cardapio.andamento(id)
	v.add_child(_centro(Dados.t("maestria_falta", {"n": falta[0], "m": falta[1]}) if falta[1] > 0 else Dados.t("maestria_mestre"), 14, Tema.fraco(0.7)))
	var estado := _centro("", 16)
	estado.name = "Estado"
	v.add_child(estado)
	var pintar := func():
		var sim := Cardapio.ativo(id)
		estado.text = Dados.t("cardapio_ligado" if sim else "cardapio_desligado")
		estado.add_theme_color_override("font_color", Tema.SUCESSO.darkened(0.35) if sim else Tema.ALERTA)
		b.modulate = Color.WHITE if sim else Color(1, 1, 1, 0.55)
	pintar.call()
	b.pressed.connect(func():
		if Cardapio.alternar(id, possiveis):
			Visuais.tocar("pop_ui", -4.0)
		else:
			Eventos.avisar(Dados.t("cardapio_minimo", {"n": Cardapio.MINIMO}), "ruim")
		pintar.call()
		_contar(conta, possiveis))
	return b


static func _foto(icone: String, alto: float) -> TextureRect:
	var f := TextureRect.new()
	f.texture = Visuais.icone(icone)
	f.custom_minimum_size = Vector2(0, alto)
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f


# --- Passaporte e dia temático --------------------------------------------------------------------

static func montar_passaporte(pc: TelaComputador, area: VBoxContainer) -> void:
	var texto := Dados.t("passaporte_dica", {"n": Cardapio.meta_selo(), "v": "%.0f" % float(Cardapio.cfg("selo_dinheiro", 60))})
	if Cardapio.tema() != "":
		texto = Dados.t("tema_hoje", {"cozinha": Dados.t("cozinha_" + Cardapio.tema()), "n": int(Jogo.evento_dia.get("tema_servidos", 0)), "m": Cardapio.meta_tema()})
	elif Jogo.tema_amanha != "":
		texto = Dados.t("tema_marcado", {"cozinha": Dados.t("cozinha_" + Jogo.tema_amanha)})
	var dica := Tema.rotulo(texto, 18, Tema.fraco(0.8))
	dica.name = "TextoPassaporte"
	area.add_child(dica)
	var grade := _grade(area, 4)
	for coz in Cardapio.cozinhas():
		grade.add_child(_selo(coz, pc))


static func _selo(coz: String, pc: TelaComputador) -> Control:
	var loja := pc.loja
	var tem := Cardapio.tem_selo(coz)
	var card := PanelContainer.new()
	card.name = "Selo_" + coz
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", Tema.botao_caixa(Tema.LANCHONETE_CREME, 18, false))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	card.add_child(h)
	var foto := _foto("selo_" + coz, 104)
	foto.custom_minimum_size.x = 104
	foto.modulate = Color.WHITE if tem else Color(0.5, 0.5, 0.5, 0.4)
	h.add_child(foto)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	h.add_child(v)
	var nome := Tema.rotulo(Dados.t("cozinha_" + coz), 20)
	nome.add_theme_font_override("font", Tema.fonte(true))
	v.add_child(nome)
	var n := int(Jogo.selos.get(coz, 0))
	var barra := PainelReceita.barra(12)
	barra.value = float(n) / Cardapio.meta_selo()
	barra.visible = not tem
	v.add_child(barra)
	var feitos: Array = loja.receitas_da_loja().filter(func(i): return Cardapio.cozinha(i) == coz) if loja != null else []
	v.add_child(Tema.rotulo(Dados.t("selo_tem") if tem else Dados.t("selo_andamento", {"n": n, "m": Cardapio.meta_selo()}), 15, Tema.fraco(0.75)))
	v.add_child(Tema.rotulo(Dados.t("selo_pratos", {"n": feitos.size(), "m": Cardapio.pratos_da(coz).size()}), 15, Tema.fraco(0.75)))
	if loja != null:
		var motivo := Cardapio.motivo_tema(coz, loja)
		var b := Tema.botao(Dados.t("tema_botao", {"v": "%.0f" % Cardapio.custo_tema()}) if motivo == "" else Dados.t(motivo, {"n": int(Cardapio.cfg("tema_pratos", 2))}), func():
			if Cardapio.marcar_tema(coz, loja):
				Eventos.avisar(Dados.t("tema_marcado", {"cozinha": Dados.t("cozinha_" + coz)}), "bom")
				Visuais.tocar("comprou", -4.0)
				pc._mostrar_aba("passaporte"), Vector2(0, 46))
		b.name = "Tema"
		Tema.letra(b, 15)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = motivo != ""
		if motivo == "":
			Tema.pintar_botao(b, Color(Cardapio.CORES[coz][0]))
		v.add_child(b)
	return card
