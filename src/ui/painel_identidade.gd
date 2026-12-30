class_name PainelIdentidade
extends VBoxContainer
## Os controles da cara da loja: nome, letreiro, emblema, parede, toldo, luz e enfeite. Muda na hora (`mudou`); quem mostra o
## resultado em 3D é a tela em volta. Serve no começo da carreira e depois, no computador da loja.

signal mudou

var ident := {}
var ramo := "lanchonete"
var campo_nome: LineEdit


static func criar(p_ramo: String, p_ident: Dictionary, p_nome: String) -> PainelIdentidade:
	var p := PainelIdentidade.new()
	p.ramo = p_ramo
	p.ident = p_ident
	p.add_theme_constant_override("separation", 10)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p._montar(p_nome)
	return p


func nome() -> String:
	var t := campo_nome.text.strip_edges()
	return t if t != "" else campo_nome.placeholder_text


func _montar(p_nome: String) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	add_child(AppKit.rot(Dados.t("ident_nome"), 20, Tema.DESTAQUE))
	var h := AppKit.linha(self, 8)
	campo_nome = campo(p_nome, str(Identidade.padrao(ramo)["nomes"][0]), 22)
	campo_nome.name = "NomeLoja"
	campo_nome.text_changed.connect(func(_t): mudou.emit())
	h.add_child(campo_nome)
	var dado := AppKit.botao(h, Dados.t("ident_sugerir"), func():
		var l: Array = Identidade.padrao(ramo)["nomes"]
		campo_nome.text = l[(l.find(campo_nome.text) + 1) % l.size()]
		mudou.emit(), Tema.CREME, Vector2(120, 52), 17)
	dado.name = "SugerirNome"
	var r := AppKit.rolagem(self)
	r.add_theme_constant_override("separation", 12)
	fichas(r, "ident_letreiro", Identidade.opcoes("letreiros"), str(ident["letreiro"]), "ident_let_", func(v): _por("letreiro", v))
	amostras(r, "ident_placa", Identidade.opcoes("cores"), str(ident["placa"]), func(v): _por("placa", v))
	amostras(r, "ident_letra", Identidade.opcoes("cores"), str(ident["letra"]), func(v): _por("letra", v))
	fichas(r, "ident_forma", Identidade.opcoes("formas"), str(ident["marca"][0]), "ident_forma_", func(v): _por("marca", v, 0))
	icones(r, "ident_icone", Identidade.icones(), str(ident["marca"][1]), func(v): _por("marca", v, 1))
	if not Negocio.de(ramo).dados.has("vitrine") and ramo != "quiosque":
		fichas(r, "ident_parede", Identidade.opcoes("paredes"), str(ident["parede"][0]), "ident_par_", func(v): _por("parede", v, 0))
		amostras(r, "ident_cor", Identidade.opcoes("cores"), str(ident["parede"][1]), func(v): _por("parede", v, 1))
	if ramo != "quiosque":
		fichas(r, "ident_toldo", Identidade.opcoes("toldos").filter(func(t): return t != "nenhum" or not Negocio.de(ramo).dados.has("vitrine")), str(ident["toldo"][0]), "ident_toldo_", func(v): _por("toldo", v, 0))
		amostras(r, "ident_cor1", Identidade.opcoes("cores"), str(ident["toldo"][1]), func(v): _por("toldo", v, 1))
		amostras(r, "ident_cor2", Identidade.opcoes("cores"), str(ident["toldo"][2]), func(v): _por("toldo", v, 2))
	amostras(r, "ident_luz", Identidade.opcoes("luzes"), str(ident["luz"]), func(v): _por("luz", v))
	if ramo != "quiosque":
		fichas(r, "ident_enfeite", Identidade.opcoes("enfeites"), str(ident["enfeite"]), "ident_enf_", func(v): _por("enfeite", v))
	var b := AppKit.botao(self, Dados.t("ident_sortear"), func():
		var novo := Identidade.sortear(ramo)
		var ic := Identidade.icones()
		novo["marca"][1] = ic[randi() % ic.size()]
		ident.merge(novo, true)
		var n := campo_nome.text
		_montar.call_deferred(n)
		mudou.emit(), Tema.CREME, Vector2(0, 50), 19)
	b.name = "Sortear"


func _por(campo_id: String, v: Variant, pos := -1) -> void:
	if pos < 0:
		ident[campo_id] = v
	else:
		ident[campo_id] = (ident[campo_id] as Array).duplicate()
		ident[campo_id][pos] = v
	Visuais.tocar("pop_ui")
	mudou.emit()


# --- Seletores (a criação do personagem usa os mesmos) ---------------------------------------------

static func campo(texto: String, dica: String, limite: int) -> LineEdit:
	var e := LineEdit.new()
	e.text = texto
	e.placeholder_text = dica
	e.max_length = limite
	e.custom_minimum_size = Vector2(200, 52)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.select_all_on_focus = true
	return e


static func _grade(pai: Control, titulo: String) -> HFlowContainer:
	pai.add_child(AppKit.rot(Dados.t(titulo), 18, Tema.fraco(0.8)))
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	pai.add_child(f)
	return f


static func fichas(pai: Control, titulo: String, ops: Array, atual: String, prefixo: String, f: Callable) -> void:
	var g := _grade(pai, titulo)
	var grupo := ButtonGroup.new()
	for o in ops:
		var b := Tema.botao(Dados.t(prefixo + str(o)), func(): f.call(o), Vector2(84, 46))
		Tema.letra(b, 17)
		b.toggle_mode = true
		b.button_group = grupo
		b.name = prefixo + str(o)
		Tema.pintar_botao(b, Tema.CREME)
		b.add_theme_stylebox_override("pressed", _marcado(Tema.DESTAQUE))
		b.add_theme_color_override("font_pressed_color", Color.WHITE)
		b.button_pressed = str(o) == atual
		g.add_child(b)


static func amostras(pai: Control, titulo: String, cores: Array, atual: String, f: Callable) -> void:
	var g := _grade(pai, titulo)
	var grupo := ButtonGroup.new()
	for c in cores:
		var b := _quadrado(grupo, str(c) == atual, func(): f.call(c))
		b.tooltip_text = str(c)
		for e in ["normal", "hover", "focus"]:
			b.add_theme_stylebox_override(e, _tinta(Color(str(c)), false))
		b.add_theme_stylebox_override("pressed", _tinta(Color(str(c)), true))
		b.add_theme_stylebox_override("hover_pressed", _tinta(Color(str(c)), true))
		g.add_child(b)


static func icones(pai: Control, titulo: String, ids: Array, atual: String, f: Callable) -> void:
	var g := _grade(pai, titulo)
	var grupo := ButtonGroup.new()
	for i in ids:
		var b := _quadrado(grupo, str(i) == atual, func(): f.call(i))
		b.custom_minimum_size = Vector2(56, 56)
		b.icon = Visuais.icone(str(i))
		b.expand_icon = true
		for e in ["normal", "hover", "focus"]:
			b.add_theme_stylebox_override(e, _tinta(Tema.CREME, false, 5))
		b.add_theme_stylebox_override("pressed", _tinta(Color("#FFFFFF"), true, 5))
		b.add_theme_stylebox_override("hover_pressed", _tinta(Color("#FFFFFF"), true, 5))
		g.add_child(b)


static func _quadrado(grupo: ButtonGroup, marcado: bool, f: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(46, 46)
	b.toggle_mode = true
	b.button_group = grupo
	b.button_pressed = marcado
	b.pressed.connect(f)
	return b


static func _tinta(cor: Color, marcado: bool, margem := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(12)
	s.border_color = Tema.DESTAQUE if marcado else cor.darkened(0.22)
	s.set_border_width_all(5 if marcado else 2)
	s.set_content_margin_all(margem + 2)
	return s


static func _marcado(cor: Color) -> StyleBoxFlat:
	var s := _tinta(cor, false, 8)
	s.border_color = cor.darkened(0.25)
	return s
