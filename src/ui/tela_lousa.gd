class_name TelaLousa
extends TelaBase
## A lousa de amanhã: depois das contas, o que vem por aí e 1 de 3 jeitos de tocar o dia seguinte.
## Quadro-negro com moldura de madeira e letra de giz. Regras em src/core/lousa.gd.

const GIZ := Color("#F4F1E6")
const GIZ_AMARELO := Color("#FFE08A")
const GIZ_VERDE := Color("#BFE8A8")
const GIZ_ROSA := Color("#FFC2B0")
const QUADRO := Color("#2F4A3E")

var balanco: Dictionary = {}
var _cartas: Array[Button] = []
var _rot_preco: Label


func montar() -> void:
	fechavel = false  # a saída é abrir o dia
	painel.add_theme_stylebox_override("panel", _quadro())
	titulo.text = Dados.t("lousa_titulo", {"dia": int(Jogo.amanha.get("dia", Jogo.dia + 1))})
	titulo.add_theme_color_override("font_color", GIZ)
	titulo.add_theme_font_size_override("font_size", 40)
	conteudo.add_theme_constant_override("separation", 14)
	var linhas := VBoxContainer.new()
	linhas.name = "Previsao"
	linhas.add_theme_constant_override("separation", 4)
	conteudo.add_child(linhas)
	linhas.add_child(_giz(Dados.t("lousa_vem_ai"), 22, GIZ_AMARELO))
	for p in Lousa.previsao().slice(0, 6):
		linhas.add_child(_giz("•  " + str(p["t"]), 21, GIZ_ROSA if str(p["tipo"]) == "rival" else GIZ))
	conteudo.add_child(_giz(Dados.t("lousa_escolha"), 22, GIZ_AMARELO))
	var h := linha()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 18)
	var ops: Array = Jogo.amanha.get("opcoes", [])
	for i in ops.size():
		var b := _carta(ops[i], i)
		_cartas.append(b)
		h.add_child(b)
	_rot_preco = _giz("", 22, GIZ)
	conteudo.add_child(_rot_preco)
	conteudo.add_child(slider_preco(_on_preco))
	conteudo.add_child(_giz(Dados.t("balanco_preco_dica"), 18, Color(GIZ, 0.75)))
	var pe := linha()
	pe.alignment = BoxContainer.ALIGNMENT_CENTER
	var bt := Tema.botao(Dados.t("lousa_abrir"), _on_abrir, Vector2(340, 72))
	bt.name = "Abrir"
	Tema.pintar_botao(bt, Tema.DESTAQUE)
	pe.add_child(bt)
	escolher(int(Jogo.amanha.get("escolha", 0)))
	_on_preco(Jogo.preco_mult)


static func _quadro() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = QUADRO
	sb.border_color = Color("#9C6B3F")
	sb.set_border_width_all(16)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 44
	sb.content_margin_right = 44
	sb.content_margin_top = 30
	sb.content_margin_bottom = 28
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 14
	return sb


static func _giz(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Tema.rotulo(texto, tamanho, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## O controle de preço do cardápio (também usado no fechamento antes de a lousa existir).
static func slider_preco(ao_mudar: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = float(Dados.cfg("preco_mult_min", 0.7))
	s.max_value = float(Dados.cfg("preco_mult_max", 1.6))
	s.step = 0.05
	s.value = Jogo.preco_mult
	s.custom_minimum_size = Vector2(600, 36)
	s.value_changed.connect(ao_mudar)
	return s


## "Preço do cardápio: 110% · sua reputação sustenta até 115%"
static func texto_preco(v: float) -> String:
	var justo := int(Bairro.preco_justo() * 100.0)
	return Dados.t("balanco_preco", {"pct": int(round(v * 100))}) + "  ·  " + Dados.t("preco_justo" if v * 100.0 <= justo + 0.5 else "preco_caro", {"pct": justo})


func _carta(op: Dictionary, i: int) -> Button:
	var c: Dictionary = Lousa.cfg()["cartas"][op["id"]]
	var b := Button.new()
	b.custom_minimum_size = Vector2(330, 212)
	b.pressed.connect(func():
		escolher(i)
		Visuais.tocar("pop_ui", -4.0))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	b.add_child(v)
	var t := _giz(Lousa.titulo(op), 25, GIZ)
	t.add_theme_font_override("font", Tema.fonte(true))
	for l: Label in [t, _giz("+ " + str(c["bom"]), 19, GIZ_VERDE), _giz("− " + str(c["ruim"]), 19, GIZ_ROSA)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	return b


func escolher(i: int) -> void:
	Lousa.escolher(i)
	for k in _cartas.size():
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(16)
		sb.bg_color = QUADRO.lightened(0.14) if k == i else QUADRO.darkened(0.12)
		sb.border_color = GIZ_AMARELO if k == i else Color(GIZ, 0.35)
		sb.set_border_width_all(5 if k == i else 2)
		for estado in ["normal", "hover", "pressed", "focus"]:
			_cartas[k].add_theme_stylebox_override(estado, sb)


func _on_preco(v: float) -> void:
	Jogo.preco_mult = v
	_rot_preco.text = TelaLousa.texto_preco(v)


func _on_abrir() -> void:
	loja.proximo_dia(balanco)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var n: int = (event as InputEventKey).physical_keycode - KEY_1
		if n >= 0 and n < _cartas.size():
			get_viewport().set_input_as_handled()
			escolher(n)
