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
var texto_soltar := ""
var texto_arremessar := ""  # segura pra mirar, solta pra jogar; com ferramenta, bate
var pode_mover := false
var pode_vender := false

var _joy_idx := -1
var _joy_centro := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _olhando := {}  # dedo -> última posição: todos os que podem virar a câmera
var _olhar_idx := -1  # o que virou por último
var _olhou_em := 0
var _arr_idx := -1
var _brilho_acao := 0.0
var _desenhado: Array = []  # o que está na tela agora
var _fonte: Font
var _caixa := Tema.cartao(0)
var _risco := StyleBoxFlat.new()
var _icone_livro: TextureRect  # ícone da Marin num nó próprio (desenhado no _draw ficava branco)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte = Tema.fonte()
	_risco.bg_color = Tema.TEXTO
	_risco.set_corner_radius_all(4)
	var ic := Visuais.icone("livro_receitas")
	if ic != null:
		_icone_livro = TextureRect.new()
		_icone_livro.texture = ic
		_icone_livro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icone_livro.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icone_livro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_icone_livro)


## Onde o direcional espera o dedo (ele nasce onde o dedo encosta).
func centro_joy() -> Vector2:
	return Vector2(190, size.y - 140)


func _centro_acao() -> Vector2:
	return size - Vector2(170, 170)  # maior, ele cresce no lugar: pra cima cobriria as comandas


## Botão de baixo à direita: `r` é a distância do canto, e tudo cresce junto com a opção "Botões de toque".
func _maior(r: Rect2) -> Rect2:
	var f := Acesso.escala_botoes
	return Rect2(size - r.position * f, r.size * f)


func _rect_soltar() -> Rect2:
	return _maior(Rect2(420, 130, 150, 90))


func _rect_mover() -> Rect2:
	return _maior(Rect2(420, 240, 150, 90))


func _rect_arremessar() -> Rect2:
	return _maior(Rect2(420, 350, 150, 90))


func _rect_pausa() -> Rect2:
	return Rect2(size.x - 120, 24, 90, 70)


## Livro de receitas, do lado da pausa (no celular não tem tecla R).
func _rect_livro() -> Rect2:
	return Rect2(size.x - 225, 24, 90, 70)


## Botão comum da tela (Obra, Pular tutorial...) debaixo do dedo. Os controles engolem o toque, então ele é apertado daqui.
func _botao_em(p: Vector2) -> Button:
	if loja == null or loja.ui == null:
		return null
	for no in loja.ui.find_children("*", "Button", true, false):
		var b := no as Button
		if b.is_visible_in_tree() and not b.disabled and b.mouse_filter != MOUSE_FILTER_IGNORE \
				and b.get_global_rect().has_point(p) and _da_pra_ver(b):
			return b
	return null


## Cartão que já sumiu (ou ainda vai aparecer) está transparente, não escondido: o botão dele não pode comer o toque.
func _da_pra_ver(no: Control) -> bool:
	var a := no.self_modulate.a
	var n: Node = no
	while n is CanvasItem and a > 0.05:
		a *= (n as CanvasItem).modulate.a
		n = n.get_parent()
	return a > 0.05


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed:
		if _dedo_saiu(event.index) and ativo and is_visible_in_tree():  # vale até com os controles escondidos
			get_viewport().set_input_as_handled()
		return
	if not ativo or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		_dedo_encostou(event.index, event.position)
		get_viewport().set_input_as_handled()
		queue_redraw()
	elif event is InputEventScreenDrag:
		_dedo_andou(event.index, event.position)
		get_viewport().set_input_as_handled()
		queue_redraw()


func _dedo_encostou(i: int, p: Vector2) -> void:
	_largar_sumidos()
	if p.distance_to(_centro_acao()) < 120.0 * Acesso.escala_botoes:
		_brilho_acao = 0.15
		_vai_olhar(i, p)  # apertou e arrastou: o mesmo dedo já olha em volta
		loja.jogador.interagir()
	elif pode_soltar and _rect_soltar().has_point(p):
		loja.jogador.soltar_item()
	elif pode_mover and _rect_mover().has_point(p):
		loja.jogador.mover()
	elif pode_vender and _rect_mover().has_point(p):
		loja.jogador.vender()
	elif texto_arremessar != "" and _arr_idx == -1 and _rect_arremessar().has_point(p):
		_arr_idx = i
		_vai_olhar(i, p)
		loja.arremesso.apertar()
	elif _rect_pausa().has_point(p):
		loja.abrir_pausa()
	elif _rect_livro().has_point(p):
		loja.abrir_receitas()
	else:
		var b := _botao_em(p)
		if b != null:
			b.pressed.emit()
		elif p.x < size.x * 0.45 and _joy_idx == -1:
			_joy_idx = i
			_joy_centro = p
			_joy_pos = p
		else:
			_vai_olhar(i, p)


func _vai_olhar(i: int, p: Vector2) -> void:
	_olhando[i] = p
	_olhar_idx = i
	_olhou_em = Time.get_ticks_msec()


## A câmera segue qualquer dedo que esteja olhando, o último que encostou ou se mexeu. Não existe mais "o dono da câmera": um dono que sumia
## sem avisar deixava a tela morta até abrir alguma tela.
func _dedo_andou(i: int, p: Vector2) -> void:
	if i == _joy_idx:
		_joy_pos = p
		var v: Vector2 = (_joy_pos - _joy_centro) / RAIO_JOY
		loja.jogador.mover_toque = v.limit_length(1.0)
	elif not _olhando.has(i):
		_olhando[i] = p  # encostou quando uma tela estava aberta e ela fechou: daqui pra frente ele já olha
	else:
		var antes: Vector2 = _olhando[i]
		_olhando[i] = p
		if _olhar_idx != i and _olhando.size() > 1 and Time.get_ticks_msec() - _olhou_em < 90:
			return  # dois dedos olhando ao mesmo tempo não brigam: fica o que já estava mexendo
		_olhar_idx = i
		_olhou_em = Time.get_ticks_msec()
		loja.jogador.olhar(p - antes, SENSIBILIDADE)


## Devolve se era um dedo daqui.
func _dedo_saiu(i: int) -> bool:
	var era := i in [_joy_idx, _arr_idx] or _olhando.has(i)
	if i == _joy_idx:
		_joy_idx = -1
		loja.jogador.mover_toque = Vector2.ZERO
	_olhando.erase(i)
	if i == _olhar_idx:
		_olhar_idx = -1
	if i == _arr_idx:
		_arr_idx = -1
		loja.arremesso.soltar()
	queue_redraw()
	return era


## Um dedo novo encostou: quem o navegador já não vê sai antes, pra não segurar o direcional nem o arremesso.
func _largar_sumidos() -> void:
	for i in _olhando.keys() + [_joy_idx, _arr_idx]:
		if i != -1 and Toques.sumiu(i):
			_dedo_saiu(i)


func _soltar_tudo() -> void:
	_olhando.clear()
	_joy_idx = -1
	_olhar_idx = -1
	_arr_idx = -1
	if loja != null and loja.arremesso != null:
		loja.arremesso.cancelar()
	if loja != null and loja.jogador != null:
		loja.jogador.mover_toque = Vector2.ZERO
	queue_redraw()


func _process(delta: float) -> void:
	if _brilho_acao > 0.0:
		_brilho_acao -= delta
	# redesenha só quando muda (o toque já pede o dele): eram 60 desenhos por segundo da mesma imagem
	var agora := [Dados.idioma, Acesso.escala_botoes, Acesso.escala_texto, Acesso.contraste, texto_acao, texto_soltar, pode_soltar, pode_mover, pode_vender, texto_arremessar, _brilho_acao > 0.0, size]
	if agora != _desenhado:
		_desenhado = agora
		queue_redraw()


func _draw() -> void:
	# joystick
	var centro := _joy_centro if _joy_idx != -1 else centro_joy()
	var pino := _joy_pos if _joy_idx != -1 else centro
	pino = centro + (pino - centro).limit_length(RAIO_JOY)
	draw_circle(centro, RAIO_JOY, Color(Tema.FUNDO, 0.35))
	draw_arc(centro, RAIO_JOY, 0, TAU, 48, Color(Tema.TEXTO, 0.4), 3.0)
	draw_circle(pino, 46, Tema.fraco(0.55))
	# botão de ação
	var c := _centro_acao()
	var tem_acao := texto_acao != ""
	var cor := Tema.DESTAQUE if tem_acao else Color(Tema.SUPERFICIE, 0.6)
	if _brilho_acao > 0.0:
		cor = cor.lightened(0.35)
	var raio := 110.0 * Acesso.escala_botoes
	draw_circle(c, raio, Color(cor, 0.92))
	draw_arc(c, raio, 0, TAU, 48, Tema.fraco(0.6), 4.0)
	if tem_acao:
		_texto_centralizado(texto_acao, c, raio * 1.8, Tema.FUNDO)
	else:
		draw_circle(c, 12.0, Tema.fraco(0.5), true, -1.0, true)
	# soltar
	if pode_soltar:
		var r := _rect_soltar()
		_botao(r)
		_texto_centralizado(texto_soltar, r.get_center(), r.size.x - 10, Tema.TEXTO)
	if pode_mover or pode_vender:
		var rm := _rect_mover()
		_botao(rm)
		_texto_centralizado(Dados.t("botao_mover" if pode_mover else "acao_vender"), rm.get_center(), rm.size.x - 10, Tema.TEXTO)
	if texto_arremessar != "":
		var ra := _rect_arremessar()
		_botao(ra)
		_texto_centralizado(texto_arremessar, ra.get_center(), ra.size.x - 10, Tema.TEXTO)
	# pausa
	var rp := _rect_pausa()
	_botao(rp)
	for dx in [-16.0, 5.0]:
		draw_style_box(_risco, Rect2(rp.get_center() + Vector2(dx, -17), Vector2(11, 34)))
	var rl := _rect_livro()
	_botao(rl)
	if _icone_livro != null:
		_icone_livro.position = rl.position + Vector2(4, 4)
		_icone_livro.size = rl.size - Vector2(8, 8)


func _botao(r: Rect2) -> void:
	draw_style_box(_caixa, r)


func _texto_centralizado(texto: String, centro: Vector2, largura: float, cor: Color) -> void:
	var tamanho := Tema.tamanho(roundi(26 * Acesso.escala_botoes))
	while tamanho > 18 and _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura:
		tamanho -= 2
	var medida := _fonte.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho)
	draw_multiline_string(_fonte, centro - Vector2(largura / 2.0, medida.y / 2.0 - tamanho * 0.8), texto,
		HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho, -1, cor)
