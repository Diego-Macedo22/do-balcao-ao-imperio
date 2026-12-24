class_name Tema
extends RefCounted
## Theme do Godot montado a partir da paleta oficial da Marin (DESIGN_COZY.md → "Paleta oficial"):
## cozy e clara — painéis creme, texto marrom, destaque tomate.

const FUNDO := Color("#FFF3E2")
const SUPERFICIE := Color("#FFF6E8")
const TEXTO := Color("#4A3428")
const DESTAQUE := Color("#E4572E")
const SUCESSO := Color("#6FAE5E")
const ALERTA := Color("#D64541")
const CREME := Color("#F3E2C7")
const MADEIRA := Color("#C98F5A")
const TEXTO_CLARO := Color("#FFF8EE")  # em cima de botão colorido
const BORDA := Color("#C9A27E")  # contorno marrom macio dos painéis

const LANCHONETE_VERMELHO := Color("#D64541")
const LANCHONETE_CREME := Color("#FFFAF1")  # cards (um tom mais claro que o painel)
const LANCHONETE_VERDE := Color("#4C956C")


const FONTE := "res://assets/ui/fontes/fredoka_600.woff2"
const FONTE_TITULO := "res://assets/ui/fontes/fredoka_700.woff2"
const PROFUNDIDADE := 6  # px da "lateral" do botão; apertado ele afunda isso


## Sinais que aparecem no meio de textos ("★★★☆☆", "✿ +2"): em vez do desenho da fonte do aparelho (cada
## celular tem o seu), sai o ícone do jogo, colorido, do tamanho da letra.
const SINAIS := {"★": "estrela", "☆": "estrela_vazia", "✔": "certo", "🔒": "cadeado", "✿": "flor", "❤": "paciencia", "✂": "acao_cortar"}

static var _fonte_sinais: FontFile


static func fonte(titulo := false) -> Font:
	var c := FONTE_TITULO if titulo else FONTE
	if not ResourceLoader.exists(c):
		return ThemeDB.fallback_font
	var f: Font = load(c)
	if f.fallbacks.is_empty():
		f.fallbacks = [fonte_sinais()]
	return f


static func fonte_sinais() -> FontFile:
	if _fonte_sinais != null:
		return _fonte_sinais
	var lado := 64
	var f := FontFile.new()
	f.fixed_size = lado
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	f.generate_mipmaps = true
	f.set_cache_ascent(0, lado, lado * 0.8)
	f.set_cache_descent(0, lado, lado * 0.2)
	var folha := Image.create(lado * SINAIS.size(), lado, false, Image.FORMAT_RGBA8)
	var tam := Vector2i(lado, 0)
	var i := 0
	for s in SINAIS:
		var tex := Visuais.icone(SINAIS[s])
		if tex != null:
			var img := tex.get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			img.clear_mipmaps()
			img.resize(lado, lado, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(img, Rect2i(0, 0, lado, lado), Vector2i(i * lado, 0))
		var g: int = (s as String).unicode_at(0)
		f.set_glyph_advance(0, lado, g, Vector2(lado * 1.02, 0))
		f.set_glyph_offset(0, tam, g, Vector2(0, -lado * 0.8))
		f.set_glyph_size(0, tam, g, Vector2(lado, lado))
		f.set_glyph_uv_rect(0, tam, g, Rect2(i * lado, 0, lado, lado))
		f.set_glyph_texture_idx(0, tam, g, 0)
		i += 1
	f.set_texture_image(0, tam, 0, folha)
	_fonte_sinais = f
	return f


static func criar() -> Theme:
	var t := Theme.new()
	t.default_font = fonte()
	t.default_font_size = 24
	t.set_color("font_color", "Label", TEXTO)
	t.set_color("font_outline_color", "Label", FUNDO)
	t.set_constant("outline_size", "Label", 0)

	var painel := _caixa(Color(FUNDO, 0.97), 24, BORDA, 4)
	painel.set_content_margin_all(20)
	painel.shadow_color = Color(0.25, 0.12, 0.05, 0.25)
	painel.shadow_size = 12
	painel.shadow_offset = Vector2(0, 6)
	t.set_stylebox("panel", "PanelContainer", painel)
	t.set_stylebox("panel", "Panel", painel)

	estilo_botao(t, "Button", CREME)
	t.set_color("font_color", "Button", TEXTO)
	t.set_color("font_hover_color", "Button", TEXTO)
	t.set_color("font_pressed_color", "Button", TEXTO)
	t.set_color("font_hover_pressed_color", "Button", TEXTO)
	t.set_color("font_focus_color", "Button", TEXTO)
	t.set_color("font_disabled_color", "Button", Color(TEXTO, 0.4))

	var barra_fundo := _caixa(CREME.darkened(0.12), 8, Color.TRANSPARENT, 0)
	var barra := _caixa(DESTAQUE, 8, Color.TRANSPARENT, 0)
	t.set_stylebox("background", "ProgressBar", barra_fundo)
	t.set_stylebox("fill", "ProgressBar", barra)
	t.set_color("font_color", "ProgressBar", TEXTO)

	t.set_stylebox("slider", "HSlider", _caixa(CREME.darkened(0.08), 6, Color.TRANSPARENT, 0))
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
	# texto claro em botão colorido (tomate, verde), marrom em botão creme
	var letra := TEXTO_CLARO if cor.get_luminance() < 0.6 else TEXTO
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, letra)
	b.add_theme_color_override("font_disabled_color", Color(letra, 0.5))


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


## Cartão creme que flutua em cima do jogo (receita, pedidos, dia e dinheiro).
static func cartao(margem := 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(SUPERFICIE, 0.96)
	s.set_corner_radius_all(18)
	s.set_content_margin_all(margem)
	s.border_color = BORDA
	s.set_border_width_all(3)
	s.shadow_color = Color(0.25, 0.12, 0.05, 0.22)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 4)
	return s


## Fora de container o painel só cresce: chamado todo quadro, volta pro tamanho do conteúdo.
static func justo(p: Control) -> void:
	var m := p.get_combined_minimum_size()
	if not p.size.is_equal_approx(m):
		p.size = m


## Botão só com ícone (✕, setas, cadeado): o desenho ocupa o botão todo.
static func botao_icone(id: String, ao_apertar: Callable, lado := 64.0) -> Button:
	var b := botao("", ao_apertar, Vector2(lado, lado))
	por_icone(b, id)
	return b


static func por_icone(b: Button, id: String, largura := 0) -> void:
	b.icon = Visuais.icone(id)
	b.expand_icon = true
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if largura > 0:
		b.add_theme_constant_override("icon_max_width", largura)
		b.add_theme_constant_override("h_separation", 10)
	else:
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Fileira de 5 estrelas desenhadas (nota de 0 a 5).
static func estrelas(nota: float, lado := 30.0) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 2)
	for i in 5:
		h.add_child(PainelReceita.imagem("estrela", lado))
	acender(h, nota)
	return h


static func acender(h: HBoxContainer, nota: float) -> void:
	if int(h.get_meta("nota", -1)) == int(round(nota)):
		return
	h.set_meta("nota", int(round(nota)))
	for i in h.get_child_count():
		(h.get_child(i) as TextureRect).texture = Visuais.icone("estrela" if i < int(round(nota)) else "estrela_vazia")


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
