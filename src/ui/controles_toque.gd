class_name ControlesToque
extends Control
## Controles de celular com multitoque: joystick flutuante na esquerda, arrastar na direita para olhar,
## botão grande de ação (muda de texto conforme o alvo), botão Soltar e pausa.

const RAIO_JOY := 110.0
const SENSIBILIDADE := 0.0055

var loja: Loja
var ativo := false:
	set(v):
		ativo = v
		if not v:
			_soltar_tudo()
var texto_acao := ""
var pode_soltar := false
var texto_soltar := "Soltar"
var pode_mover := false
var pode_vender := false

var _joy_idx := -1
var _joy_centro := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _olhar_idx := -1
var _brilho_acao := 0.0
var _fonte: Font
var _icone_livro: TextureRect  # ícone da Marin num nó próprio (desenhado no _draw ficava branco)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte = ThemeDB.fallback_font
	var ic := Visuais.icone("livro_receitas")
	if ic != null:
		_icone_livro = TextureRect.new()
		_icone_livro.texture = ic
		_icone_livro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icone_livro.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icone_livro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_icone_livro)


func _centro_acao() -> Vector2:
	return Vector2(size.x - 170, size.y - 170)


func _rect_soltar() -> Rect2:
	return Rect2(size.x - 420, size.y - 130, 150, 90)


func _rect_mover() -> Rect2:
	return Rect2(size.x - 420, size.y - 240, 150, 90)


func _rect_pausa() -> Rect2:
	return Rect2(size.x - 120, 24, 90, 70)


## Livro de receitas, do lado da pausa (no celular não tem tecla R).
func _rect_livro() -> Rect2:
	return Rect2(size.x - 225, 24, 90, 70)


## Troca a câmera (primeira pessoa / de cima), do lado do livro.
func _rect_vista() -> Rect2:
	return Rect2(size.x - 330, 24, 90, 70)


func _botao_obra_em(p: Vector2) -> bool:
	var b: Button = loja.hud.botao_obra if loja != null and loja.hud != null else null
	return b != null and b.is_visible_in_tree() and b.get_global_rect().has_point(p)


func _input(event: InputEvent) -> void:
	if not ativo or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
			if p.distance_to(_centro_acao()) < 120.0:
				_brilho_acao = 0.15
				loja.jogador.interagir()
			elif pode_soltar and _rect_soltar().has_point(p):
				loja.jogador.soltar_item()
			elif pode_mover and _rect_mover().has_point(p):
				loja.jogador.mover()
			elif pode_vender and _rect_mover().has_point(p):
				loja.jogador.vender()
			elif _rect_pausa().has_point(p):
				loja.abrir_pausa()
			elif _rect_livro().has_point(p):
				loja.abrir_receitas()
			elif _rect_vista().has_point(p):
				loja.trocar_vista()
			elif _botao_obra_em(p):
				loja.abrir_obra()  # os controles de toque engolem o toque: o botão Obra é tratado aqui
			elif p.x < size.x * 0.45 and _joy_idx == -1:
				_joy_idx = event.index
				_joy_centro = p
				_joy_pos = p
			elif _olhar_idx == -1:
				_olhar_idx = event.index
		else:
			if event.index == _joy_idx:
				_joy_idx = -1
				loja.jogador.mover_toque = Vector2.ZERO
			elif event.index == _olhar_idx:
				_olhar_idx = -1
		get_viewport().set_input_as_handled()
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _joy_idx:
			_joy_pos = event.position
			var v: Vector2 = (_joy_pos - _joy_centro) / RAIO_JOY
			loja.jogador.mover_toque = v.limit_length(1.0)
		elif event.index == _olhar_idx:
			if loja.jogador.visto_de_cima():
				loja.vista.aproximar(1.0 + event.relative.y * 0.004)  # de cima, arrastar é zoom
			else:
				loja.jogador.olhar(event.relative, SENSIBILIDADE)
		get_viewport().set_input_as_handled()
		queue_redraw()


func _soltar_tudo() -> void:
	_joy_idx = -1
	_olhar_idx = -1
	if loja != null and loja.jogador != null:
		loja.jogador.mover_toque = Vector2.ZERO
	queue_redraw()


func _process(delta: float) -> void:
	if _brilho_acao > 0.0:
		_brilho_acao -= delta
	queue_redraw()


func _draw() -> void:
	# joystick
	var centro := _joy_centro if _joy_idx != -1 else Vector2(200, size.y - 200)
	var pino := _joy_pos if _joy_idx != -1 else centro
	pino = centro + (pino - centro).limit_length(RAIO_JOY)
	draw_circle(centro, RAIO_JOY, Color(Tema.FUNDO, 0.35))
	draw_arc(centro, RAIO_JOY, 0, TAU, 48, Color(Tema.TEXTO, 0.4), 3.0)
	draw_circle(pino, 46, Color(Tema.TEXTO, 0.55))
	# botão de ação
	var c := _centro_acao()
	var tem_acao := texto_acao != ""
	var cor := Tema.DESTAQUE if tem_acao else Color(Tema.SUPERFICIE, 0.6)
	if _brilho_acao > 0.0:
		cor = cor.lightened(0.35)
	draw_circle(c, 110, Color(cor, 0.92))
	draw_arc(c, 110, 0, TAU, 48, Color(Tema.TEXTO, 0.6), 4.0)
	var texto := texto_acao if tem_acao else "•"
	_texto_centralizado(texto, c, 200.0, Tema.FUNDO if tem_acao else Tema.TEXTO)
	# soltar
	if pode_soltar:
		var r := _rect_soltar()
		draw_rect(r, Color(Tema.SUPERFICIE, 0.85))
		_texto_centralizado(texto_soltar, r.get_center(), r.size.x - 10, Tema.TEXTO)
	if pode_mover or pode_vender:
		var rm := _rect_mover()
		draw_rect(rm, Color(Tema.SUPERFICIE, 0.85))
		_texto_centralizado(Dados.t("botao_mover" if pode_mover else "acao_vender"), rm.get_center(), rm.size.x - 10, Tema.TEXTO)
	# pausa
	var rp := _rect_pausa()
	draw_rect(rp, Color(Tema.SUPERFICIE, 0.7))
	_texto_centralizado("II", rp.get_center(), rp.size.x, Tema.TEXTO)
	var rv := _rect_vista()
	draw_rect(rv, Color(Tema.SUPERFICIE, 0.7))
	_texto_centralizado(Dados.t("botao_vista_primeira" if Jogo.vista == "cima" else "botao_vista_cima"), rv.get_center(), rv.size.x - 8, Tema.TEXTO)
	var rl := _rect_livro()
	draw_rect(rl, Color(Tema.SUPERFICIE, 0.7))
	if _icone_livro != null:
		_icone_livro.position = rl.position + Vector2(4, 4)
		_icone_livro.size = rl.size - Vector2(8, 8)
	else:
		_texto_centralizado("📖", rl.get_center(), rl.size.x, Tema.TEXTO)


func _texto_centralizado(texto: String, centro: Vector2, largura: float, cor: Color) -> void:
	var tamanho := 26
	while tamanho > 14 and _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura:
		tamanho -= 2
	var medida := _fonte.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho)
	draw_multiline_string(_fonte, centro - Vector2(largura / 2.0, medida.y / 2.0 - tamanho * 0.8), texto,
		HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho, -1, cor)
