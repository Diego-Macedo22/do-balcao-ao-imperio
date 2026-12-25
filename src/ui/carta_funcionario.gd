class_name CartaFuncionario
extends RefCounted
## As peças da carta de funcionário: moldura pela nota geral (novato a lenda), retrato, barras das habilidades,
## características, humor e salário. `deitada` é a da equipe; `em_pe`, a dos candidatos lado a lado.

## Cor da moldura por raridade (Carreira.RARIDADES).
const CORES := [Color("#A98B6C"), Color("#5F9F55"), Color("#3D83BE"), Color("#8650B8"), Color("#D9961E")]
const COR_ATRIBUTO := {"velocidade": Color("#E08A2C"), "precisao": Color("#3D83BE"), "organizacao": Color("#8650B8"),
	"atendimento": Color("#D65A7C"), "preparo": Color("#D9512F"), "limpeza": Color("#2F9C95"), "lideranca": Color("#C9921A"),
	"administracao": Color("#4C7A4A")}


static func cor(d: Dictionary) -> Color:
	return CORES[Carreira.raridade(d)]


## Rótulo de uma linha que corta com reticências em vez de esticar a carta.
static func linha(texto: String, tam: int, c := Color.TRANSPARENT, centro := false) -> Label:
	var l := Tema.rotulo(texto, tam, Tema.TEXTO if c == Color.TRANSPARENT else c)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func _coluna(sep := 4) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func _fileira(sep := 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func caixa(fundo: Color, borda: Color, largura := 4, margem := 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(16)
	s.set_content_margin_all(margem)
	return s


## Retrato com fundo na cor da raridade e o selo da nota no canto.
static func retrato(d: Dictionary, foto: FotoFuncionario, tam: Vector2) -> Control:
	var c := cor(d)
	var p := Panel.new()
	p.custom_minimum_size = tam
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", caixa(c.lerp(Color("#FFF6E8"), 0.62), c, 3, 0.0))
	var t := TextureRect.new()
	t.texture = Visuais.icone("chapeu_bone")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if foto != null and tam.x < tam.y * 0.95 else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	p.add_child(t)
	if foto != null:
		foto.por(d, t)
	if Carreira.em_treino(d):
		t.modulate = Color(1, 1, 1, 0.45)
	var selo := PanelContainer.new()
	selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cs := caixa(c.darkened(0.25), Tema.TEXTO_CLARO, 2, 0.0)
	cs.content_margin_left = 8
	cs.content_margin_right = 8
	selo.add_theme_stylebox_override("panel", cs)
	var n := Tema.rotulo(str(roundi(Carreira.nota(d))), 24, Tema.TEXTO_CLARO)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selo.add_child(n)
	selo.position = Vector2(7, 7)
	p.add_child(selo)
	return p


## Uma barra por habilidade do cargo, com o número. `alto`: tamanho da letra.
static func barras(d: Dictionary, letra := 16, comparar := {}) -> VBoxContainer:
	var v := _coluna(3)
	for id in Carreira.atributos_do_cargo(str(d.get("funcao", ""))):
		v.add_child(barra(str(id), Carreira.atributo(d, id), letra, float(comparar.get(id, -1.0))))
	return v


static func barra(id: String, valor: float, letra := 16, melhor := -1.0) -> Control:
	var h := _fileira(8)
	var nome := linha(Dados.t("atr_" + id), letra)
	nome.custom_minimum_size.x = Tema.tamanho(letra) * 7.0
	nome.size_flags_horizontal = Control.SIZE_FILL
	h.add_child(nome)
	var b := trilho(valor / 100.0, COR_ATRIBUTO.get(id, Tema.DESTAQUE), letra * 0.75)
	h.add_child(b)
	var eh_melhor := melhor >= 0.0 and valor >= melhor - 0.5
	var num := Tema.rotulo(str(roundi(valor)), letra + 2, Tema.SUCESSO.darkened(0.35) if eh_melhor else Tema.TEXTO)
	num.autowrap_mode = TextServer.AUTOWRAP_OFF
	num.custom_minimum_size.x = letra * 1.8
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(num)
	return h


static func trilho(valor: float, c: Color, alto: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.001
	b.value = valor
	b.custom_minimum_size = Vector2(40, alto)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := caixa(Color(Tema.TEXTO, 0.13), Color.TRANSPARENT, 0, 0.0)
	fundo.set_corner_radius_all(int(alto / 2.0))
	var cheio := caixa(c, Color.TRANSPARENT, 0, 0.0)
	cheio.set_corner_radius_all(int(alto / 2.0))
	b.add_theme_stylebox_override("background", fundo)
	b.add_theme_stylebox_override("fill", cheio)
	return b


## Etiqueta arredondada (característica, especialização, raridade).
static func etiqueta(texto: String, c: Color, letra := 15, dica := "", justa := false) -> PanelContainer:
	var p := PanelContainer.new()
	var s := caixa(Color(c, 0.16), Color(c, 0.75), 2, 2.0)
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.set_corner_radius_all(10)
	p.add_theme_stylebox_override("panel", s)
	p.tooltip_text = dica
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE if dica == "" else Control.MOUSE_FILTER_PASS
	var l := linha(texto, letra, Tema.TEXTO)
	if justa:
		l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	p.add_child(l)
	return p


static func humor(d: Dictionary, letra := 16) -> Control:
	var h := _fileira(4)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var f := Carreira.felicidade(d)
	var c := Tema.SUCESSO.darkened(0.3) if Carreira.humor(d) == "feliz" else (Tema.ALERTA if Carreira.humor(d) == "triste" else Tema.TEXTO)
	h.add_child(PainelReceita.imagem("paciencia", letra + 6))
	h.add_child(linha("%s %d%%" % [Dados.t("humor_" + Carreira.humor(d)), roundi(f)], letra, c))
	return h


static func cargo_e_nivel(d: Dictionary) -> String:
	return "%s · ★%d" % [Dados.t("funcao_" + str(d.get("funcao", ""))), Carreira.nivel(d)] \
		+ (" · " + Dados.t("oper_turno_" + Operacao.turno(d)) if Operacao.turno(d) != "dia" else "")


## Botão com moldura da raridade: a carta inteira é o clique.
static func _base(d: Dictionary, tam: Vector2) -> Button:
	var b := Button.new()
	b.custom_minimum_size = tam
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c := cor(d)
	for e in [["normal", Tema.LANCHONETE_CREME], ["hover", Color("#FFFFFF")], ["pressed", Tema.CREME], ["disabled", Tema.LANCHONETE_CREME], ["focus", Color.TRANSPARENT]]:
		var s := caixa(e[1], c, 5)
		s.shadow_color = Color(0.25, 0.12, 0.05, 0.2)
		s.shadow_size = 5 if e[0] != "focus" else 0
		s.shadow_offset = Vector2(0, 3)
		b.add_theme_stylebox_override(e[0], s)
	Tema.apertadinha(b)
	return b


static func _dentro(b: Control, no: Control) -> void:
	no.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 13)
	b.add_child(no)


## Carta da equipe: retrato à esquerda, o resto à direita.
static func deitada(d: Dictionary, foto: FotoFuncionario, tam: Vector2, ao_abrir: Callable) -> Button:
	var b := _base(d, tam)
	b.name = "Carta_" + str(d.get("funcao", ""))
	b.pressed.connect(ao_abrir)
	var h := _fileira(12)
	_dentro(b, h)
	var esq := _coluna(5)
	esq.size_flags_horizontal = Control.SIZE_FILL
	h.add_child(esq)
	esq.add_child(retrato(d, foto, Vector2(136, 174)))
	var rar := linha(Dados.t("raridade_" + Carreira.RARIDADES[Carreira.raridade(d)]), 17, cor(d).darkened(0.25), true)
	esq.add_child(rar)
	esq.add_child(linha(Dados.t("equipe_salario", {"v": "%.0f" % Carreira.salario_do_dia(d)}), 17, Color.TRANSPARENT, true))
	var v := _coluna(5)
	h.add_child(v)
	v.add_child(linha(str(d.get("nome", "")), 24))
	v.add_child(linha(cargo_e_nivel(d), 16, Tema.fraco(0.8)))
	v.add_child(barras(d, 15))
	for tr in Carreira.traits(d):
		v.add_child(etiqueta(Dados.t("trait_" + tr), cor(d), 14))
	var vao := Control.new()
	vao.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(vao)
	if Carreira.em_treino(d):
		v.add_child(linha(Dados.t("equipe_estado_curso", {"hab": Dados.t("atr_" + str(d["treino"]["atributo"])), "n": int(d["treino"]["falta"])}), 14, Tema.DESTAQUE))
	elif Carreira.escolhas_pendentes(d) > 0:
		v.add_child(linha("★ " + Dados.t("equipe_especializacao"), 16, Tema.DESTAQUE))
	else:
		v.add_child(humor(d))
	return b


## Carta de candidato, em pé: tudo pra comparar com o do lado. `melhores`: o maior valor de cada habilidade entre eles.
static func em_pe(d: Dictionary, foto: FotoFuncionario, tam: Vector2, melhores: Dictionary, rodape: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = tam
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var s := caixa(Tema.LANCHONETE_CREME, cor(d), 5, 13.0)
	s.shadow_color = Color(0.25, 0.12, 0.05, 0.2)
	s.shadow_size = 5
	p.add_theme_stylebox_override("panel", s)
	var v := _coluna(5)
	p.add_child(v)
	var topo := _fileira(12)
	v.add_child(topo)
	topo.add_child(retrato(d, foto, Vector2(128, 122)))
	var lado := _coluna(0)
	topo.add_child(lado)
	lado.add_child(linha(str(d.get("nome", "")), 25))
	lado.add_child(linha("%s · %s" % [Dados.t("equipe_nivel", {"n": Carreira.nivel(d)}), Dados.t("raridade_" + Carreira.RARIDADES[Carreira.raridade(d)])], 18, cor(d).darkened(0.25)))
	lado.add_child(linha(Dados.t("equipe_salario", {"v": "%.0f" % float(d.get("salario", 0))}), 21))
	if Carreira.nota(d) >= float(melhores.get("nota", 999.0)) - 0.01:
		lado.add_child(etiqueta(Dados.t("equipe_melhor"), Tema.SUCESSO, 14))
	v.add_child(barras(d, 17, melhores))
	for tr in Carreira.traits(d):
		v.add_child(etiqueta(Dados.t("trait_" + tr), cor(d), 16))
		var dica := Tema.rotulo(Dados.t("trait_dica_" + tr), 14, Tema.fraco(0.8))
		dica.custom_minimum_size.x = tam.x - 40
		v.add_child(dica)
	var vao := Control.new()
	vao.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(vao)
	v.add_child(rodape)
	return p


## Lugar vazio na equipe: o cargo, o que ele faz e o botão de ver candidatos (ou o nível que falta).
static func vaga(funcao: String, tam: Vector2, trava: String, ao_abrir: Callable, ocupadas := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = tam
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", caixa(Color(Tema.CREME, 0.45), Color(Tema.BORDA, 0.7), 3, 14.0))
	var v := _coluna(8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	v.add_child(linha(Dados.t("funcao_" + funcao), 24, Color.TRANSPARENT, true))
	v.add_child(linha(Dados.t("equipe_vaga") if ocupadas == "" else Dados.t("equipe_mais_um", {"n": ocupadas}), 16, Tema.fraco(0.75), true))
	var dica := Tema.rotulo(Dados.t(("pc_dica_" if ocupadas == "" else "equipe_mais_") + funcao), 16, Tema.fraco(0.8))
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.custom_minimum_size.x = tam.x - 40
	v.add_child(dica)
	var b := Tema.botao(Dados.t("equipe_ver_candidatos") if trava == "" else trava, ao_abrir, Vector2(230, 52))
	b.name = "Vaga_" + funcao
	Tema.letra(b, 19)
	if trava == "":
		Tema.pintar_botao(b, Tema.DESTAQUE.darkened(0.1))
	b.disabled = trava != ""
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	return p
