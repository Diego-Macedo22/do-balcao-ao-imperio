class_name Tema
extends RefCounted
## Theme do Godot montado a partir de assets/ui/paleta.md (paleta da Marin).

const FUNDO := Color("#241A3D")
const SUPERFICIE := Color("#3A2B5C")
const TEXTO := Color("#FFF7EA")
const MADEIRA := Color("#C98F5A")
const DESTAQUE := Color("#FFB340")
const SUCESSO := Color("#4CC96F")
const ALERTA := Color("#FF5A5A")

const LANCHONETE_VERMELHO := Color("#D64541")
const LANCHONETE_CREME := Color("#FFF1D6")
const LANCHONETE_VERDE := Color("#4C956C")


static func criar() -> Theme:
	var t := Theme.new()
	t.default_font_size = 24
	t.set_color("font_color", "Label", TEXTO)
	t.set_color("font_outline_color", "Label", FUNDO)
	t.set_constant("outline_size", "Label", 0)

	var painel := _caixa(Color(FUNDO, 0.94), 18, DESTAQUE, 0)
	painel.set_content_margin_all(20)
	t.set_stylebox("panel", "PanelContainer", painel)
	t.set_stylebox("panel", "Panel", painel)

	t.set_stylebox("normal", "Button", _caixa(SUPERFICIE.lightened(0.1), 14, DESTAQUE, 2))
	t.set_stylebox("hover", "Button", _caixa(SUPERFICIE.lightened(0.22), 14, DESTAQUE, 2))
	t.set_stylebox("pressed", "Button", _caixa(DESTAQUE, 14, DESTAQUE, 2))
	t.set_stylebox("disabled", "Button", _caixa(Color(SUPERFICIE, 0.5), 14, Color(DESTAQUE, 0.3), 2))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXTO)
	t.set_color("font_hover_color", "Button", TEXTO)
	t.set_color("font_pressed_color", "Button", FUNDO)
	t.set_color("font_disabled_color", "Button", Color(TEXTO, 0.4))

	var barra_fundo := _caixa(Color(0, 0, 0, 0.45), 8, Color.TRANSPARENT, 0)
	var barra := _caixa(DESTAQUE, 8, Color.TRANSPARENT, 0)
	t.set_stylebox("background", "ProgressBar", barra_fundo)
	t.set_stylebox("fill", "ProgressBar", barra)
	t.set_color("font_color", "ProgressBar", TEXTO)

	t.set_stylebox("slider", "HSlider", _caixa(SUPERFICIE.lightened(0.15), 6, Color.TRANSPARENT, 0))
	t.set_stylebox("grabber_area", "HSlider", _caixa(DESTAQUE, 6, Color.TRANSPARENT, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", _caixa(DESTAQUE, 6, Color.TRANSPARENT, 0))
	return t


static func _caixa(cor: Color, raio: int, borda: Color, largura_borda: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	s.border_color = borda
	s.set_border_width_all(largura_borda)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


static func botao(texto: String, ao_apertar: Callable, tamanho_min := Vector2(0, 64)) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = tamanho_min
	b.pressed.connect(ao_apertar)
	return b


static func rotulo(texto: String, tamanho_fonte: int = 24, cor: Color = TEXTO) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho_fonte)
	l.add_theme_color_override("font_color", cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
