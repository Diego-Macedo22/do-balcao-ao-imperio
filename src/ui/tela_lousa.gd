class_name TelaLousa
extends TelaBase
## A lousa de amanhã: quadro-negro com moldura de madeira e letra de giz. O que vem por aí e 1 de 3 jeitos de tocar o dia.
## Regras em src/core/lousa.gd.

const GIZ := Color("#F4F1E6")
const GIZ_AMARELO := Color("#FFE08A")
const GIZ_VERDE := Color("#BFE8A8")
const GIZ_ROSA := Color("#FFC2B0")
const QUADRO := Color("#2F4A3E")

var balanco: Dictionary = {}
var _cartas: Array[Button] = []


func montar() -> void:
	fechavel = false  # a saída é abrir o dia
	painel.add_theme_stylebox_override("panel", _quadro())
	painel.custom_minimum_size = Vector2(1120, 0)
	var receitas: Array = Jogo.receitas_disponiveis().filter(Cardapio.ativo)
	var a := Lousa.preparar(receitas)
	titulo.text = Dados.t("cv_lousa_titulo", {"dia": int(a["dia"])})
	titulo.add_theme_color_override("font_color", GIZ)
	titulo.add_theme_color_override("font_outline_color", Color("#1E3A30"))
	conteudo.add_theme_constant_override("separation", 12)
	var linhas := VBoxContainer.new()
	linhas.name = "Previsao"
	linhas.add_theme_constant_override("separation", 4)
	conteudo.add_child(linhas)
	linhas.add_child(_giz(Dados.t("cv_lousa_vem_ai"), 22, GIZ_AMARELO))
	for p: Dictionary in Lousa.previsao(receitas).slice(0, 4):
		linhas.add_child(_giz("•  " + str(p["t"]), 21, GIZ_ROSA if bool(p["ruim"]) else GIZ))
	conteudo.add_child(_giz(Dados.t("cv_lousa_escolha"), 22, GIZ_AMARELO))
	var h := linha()
	h.name = "Cartas"
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 18)
	var ops: Array = a["opcoes"]
	for i in ops.size():
		var b := _carta(ops[i], i)
		_cartas.append(b)
		h.add_child(b)
	var pe := linha()
	pe.alignment = BoxContainer.ALIGNMENT_CENTER
	var bt := Tema.botao(Dados.t("cv_lousa_abrir"), _on_abrir, Vector2(360, 80))
	bt.name = "Abrir"
	Tema.pintar_botao(bt, Tema.DESTAQUE)
	pe.add_child(bt)
	escolher(int(a["escolha"]))


static func _quadro() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = QUADRO
	sb.border_color = Color("#9C6B3F")
	sb.set_border_width_all(16)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 28
	sb.content_margin_bottom = 26
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 14
	return sb


static func _giz(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Tema.rotulo(texto, tamanho, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _carta(op: Dictionary, i: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(326, 216)
	b.pressed.connect(func():
		escolher(i)
		Visuais.tocar("pop_ui", -4.0))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	b.add_child(v)
	for l: Label in [_giz(Lousa.texto(op, "titulo"), 25, GIZ), _giz("+ " + Lousa.texto(op, "bom"), 19, GIZ_VERDE), _giz("− " + Lousa.texto(op, "ruim"), 19, GIZ_ROSA)]:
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
		for e in ["normal", "hover", "pressed", "focus"]:
			_cartas[k].add_theme_stylebox_override(e, sb)


func _on_abrir() -> void:
	loja.proximo_dia(balanco)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var n: int = event.keycode - KEY_1
		if n >= 0 and n < _cartas.size():
			get_viewport().set_input_as_handled()
			escolher(n)
