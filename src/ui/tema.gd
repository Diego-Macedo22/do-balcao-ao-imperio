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


const FONTE := "res://assets/ui/fontes/fredoka_600.woff2"
const FONTE_TITULO := "res://assets/ui/fontes/fredoka_700.woff2"
const PROFUNDIDADE := 6  # px da "lateral" do botão; apertado ele afunda isso


static func fonte(titulo := false) -> Font:
	var c := FONTE_TITULO if titulo else FONTE
	return load(c) if ResourceLoader.exists(c) else ThemeDB.fallback_font


static func criar() -> Theme:
	var t := Theme.new()
	t.default_font = fonte()
	t.default_font_size = 24
	t.set_color("font_color", "Label", TEXTO)
	t.set_color("font_outline_color", "Label", FUNDO)
	t.set_constant("outline_size", "Label", 0)

	var painel := _caixa(Color(FUNDO, 0.94), 18, DESTAQUE, 0)
	painel.set_content_margin_all(20)
	t.set_stylebox("panel", "PanelContainer", painel)
	t.set_stylebox("panel", "Panel", painel)

	estilo_botao(t, "Button", SUPERFICIE.lightened(0.12))
	t.set_color("font_color", "Button", TEXTO)
	t.set_color("font_hover_color", "Button", TEXTO)
	t.set_color("font_pressed_color", "Button", TEXTO)
	t.set_color("font_hover_pressed_color", "Button", TEXTO)
	t.set_color("font_focus_color", "Button", TEXTO)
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


## Botão "de verdade": tem uma lateral mais escura embaixo (profundidade). Em cima do mouse ele
## clareia; apertado ele desce até encostar na base, e o texto desce junto.
static func estilo_botao(t: Theme, tipo: String, cor: Color, raio := 14) -> void:
	t.set_stylebox("normal", tipo, botao_caixa(cor, raio, false))
	t.set_stylebox("hover", tipo, botao_caixa(cor.lightened(0.12), raio, false))
	t.set_stylebox("pressed", tipo, botao_caixa(cor.darkened(0.08), raio, true))
	t.set_stylebox("hover_pressed", tipo, botao_caixa(cor.darkened(0.04), raio, true))
	t.set_stylebox("disabled", tipo, botao_caixa(Color(cor.darkened(0.3), 0.6), raio, true))
	t.set_stylebox("focus", tipo, StyleBoxEmpty.new())


static func botao_caixa(cor: Color, raio := 14, apertado := false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	s.border_color = cor.darkened(0.45)
	s.anti_aliasing = true
	var p := PROFUNDIDADE
	if apertado:
		# afundou: a face desce p-1 px (a margem de cima vira "vazio") e quase não sobra lateral
		s.border_width_bottom = 1
		s.expand_margin_top = -float(p - 1)
		s.content_margin_top = 10 + p - 1
		s.content_margin_bottom = 10 + 1
	else:
		s.border_width_bottom = p
		s.content_margin_top = 10
		s.content_margin_bottom = 10 + p
	s.content_margin_left = 16
	s.content_margin_right = 16
	return s


## Cor de botão por papel: ação principal (comprar), neutro, ou aba escolhida.
static func pintar_botao(b: BaseButton, cor: Color) -> void:
	var t := Theme.new()
	estilo_botao(t, "Button", cor)
	for estado in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, t.get_stylebox(estado, "Button"))


## Título com contorno escuro e sombra, na fonte grossa (a "textura" das palavras do jogo).
static func titulo(texto: String, tamanho := 34, cor: Color = DESTAQUE) -> Label:
	var l := rotulo(texto, tamanho, cor)
	l.add_theme_font_override("font", fonte(true))
	l.add_theme_constant_override("outline_size", maxi(6, tamanho / 5))
	l.add_theme_color_override("font_outline_color", FUNDO)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 4)
	return l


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
	Tema.apertadinha(b)
	return b


## Squash ao tocar: o botão encolhe um pouco e volta com um pulinho (DESIGN_COZY).
static func apertadinha(b: Control) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	var baixar := func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.04, 0.9), 0.06)
	var subir := func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	b.button_down.connect(baixar)
	b.button_up.connect(subir)


static func rotulo(texto: String, tamanho_fonte: int = 24, cor: Color = TEXTO) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho_fonte)
	l.add_theme_color_override("font_color", cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
