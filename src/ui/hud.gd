class_name Hud
extends Control
## HUD: dinheiro, dia, hora, reputação, pedidos anotados, mira, ação atual, avisos e controles de toque.

var loja: Loja

var _info: Label
var _tickets: VBoxContainer
var _acao: Label
var _mover: Label
var _mira: Label
var _fase: Label
var _avisos: VBoxContainer
var _toque: ControlesToque
var _dica_teclado: Label
var _desempenho: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Tema.criar()

	var topo_esq := PanelContainer.new()
	topo_esq.position = Vector2(48, 24)
	topo_esq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(topo_esq)
	_info = Tema.rotulo("", 26)
	_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	topo_esq.add_child(_info)

	_tickets = VBoxContainer.new()
	_ancorar(_tickets, Control.PRESET_TOP_RIGHT, Rect2(-380, 110, 330, 0))
	_tickets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tickets)

	_mira = Tema.rotulo("•", 34)
	_ancorar(_mira, Control.PRESET_CENTER, Rect2(-20, -20, 40, 40))
	_mira.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mira.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mira.add_theme_constant_override("outline_size", 6)
	add_child(_mira)

	_acao = _rotulo_centro(Vector2(-400, 40), 30)
	_mover = _rotulo_centro(Vector2(-400, 84), 24)
	_fase = _rotulo_centro(Vector2(-400, -170), 26)
	_fase.add_theme_color_override("font_color", Tema.DESTAQUE)

	_avisos = VBoxContainer.new()
	_ancorar(_avisos, Control.PRESET_CENTER_TOP, Rect2(-300, 24, 600, 0))
	_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_avisos)

	_dica_teclado = Tema.rotulo("WASD andar · mouse olhar · E/clique agir · F mover móvel · V vender · Q soltar · Esc pausa", 18, Color(Tema.TEXTO, 0.7))
	_ancorar(_dica_teclado, Control.PRESET_BOTTOM_LEFT, Rect2(48, -50, 900, 30))
	_dica_teclado.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_dica_teclado)

	_desempenho = Tema.rotulo("", 18, Tema.SUCESSO)
	_desempenho.autowrap_mode = TextServer.AUTOWRAP_OFF
	_desempenho.add_theme_constant_override("outline_size", 6)
	_ancorar(_desempenho, Control.PRESET_TOP_LEFT, Rect2(260, 28, 300, 80))
	add_child(_desempenho)

	_toque = ControlesToque.new()
	_toque.loja = loja
	add_child(_toque)

	Eventos.aviso.connect(_on_aviso)
	Eventos.pedidos_mudaram.connect(_atualizar_tickets)
	mostrar_controles(true)


func _rotulo_centro(deslocamento: Vector2, fonte: int) -> Label:
	var l := Tema.rotulo("", fonte)
	_ancorar(l, Control.PRESET_CENTER, Rect2(deslocamento, Vector2(800, 50)))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Âncora + deslocamento relativo à âncora (posição direta ignora a âncora).
static func _ancorar(c: Control, preset: int, r: Rect2) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.position.x + r.size.x
	c.offset_bottom = r.position.y + r.size.y


func mostrar_controles(visivel: bool) -> void:
	var toque := Jogo.usar_toque()
	_toque.ativo = visivel and toque
	_toque.visible = visivel and toque
	_dica_teclado.visible = visivel and not toque
	_mira.visible = visivel
	_acao.visible = visivel
	_mover.visible = visivel and not toque


func _process(_delta: float) -> void:
	var estrelas := "★".repeat(int(round(Jogo.reputacao))) + "☆".repeat(5 - int(round(Jogo.reputacao)))
	_info.text = "%s · %s\nR$ %s\n%s" % [Dados.t("hud_dia", {"dia": Jogo.dia}), loja.hora_do_dia(), Dados.reais(Jogo.dinheiro), estrelas]
	_desempenho.visible = Jogo.mostrar_desempenho
	if Jogo.mostrar_desempenho:
		_desempenho.text = "%d fps\n%d triângulos\n%d draw calls" % [Engine.get_frames_per_second(),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
	var j := loja.jogador
	var a := j.acao_atual
	if a == "":
		_acao.text = ""
		_mira.modulate = Color(1, 1, 1, 0.6)
	elif a.begins_with("!"):
		_acao.text = a.substr(1)
		_acao.modulate = Color(1, 1, 1, 0.55)
		_mira.modulate = Color(1, 1, 1, 0.6)
	else:
		_acao.text = a if Jogo.usar_toque() else "[E] " + a
		_acao.modulate = Color.WHITE
		_mira.modulate = Tema.DESTAQUE
	_toque.texto_acao = "" if a.begins_with("!") else a
	_toque.pode_soltar = not j.mao_vazia()
	_toque.texto_soltar = Dados.t("acao_cancelar") if j.segura("movel") else Dados.t("acao_soltar")
	var m := j.acao_mover
	_toque.pode_vender = j.segura("movel")
	if j.segura("movel"):
		m = Dados.t("acao_vender")
		_mover.text = "[V] " + m
		_mover.modulate = Color.WHITE
		_toque.pode_mover = false
		_fim_fase()
		return
	_toque.pode_mover = m != "" and not m.begins_with("!")
	if m == "":
		_mover.text = ""
	elif m.begins_with("!"):
		_mover.text = m.substr(1)
		_mover.modulate = Color(1, 1, 1, 0.55)
	else:
		_mover.text = "[F] " + m
		_mover.modulate = Color.WHITE
	_fim_fase()


func _atualizar_tickets() -> void:
	for filho in _tickets.get_children():
		filho.queue_free()
	for p in loja.tickets:
		var painel := PanelContainer.new()
		painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := Tema.rotulo(Dados.t("hud_pedido", {"n": p.numero, "texto": p.resumo()}), 22, Tema.LANCHONETE_CREME)
		painel.add_child(l)
		_tickets.add_child(painel)


func _on_aviso(texto: String, tipo: String) -> void:
	var cor := Tema.TEXTO
	if tipo == "bom":
		cor = Tema.SUCESSO
	elif tipo == "ruim":
		cor = Tema.ALERTA
	var l := Tema.rotulo(texto, 26, cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 8)
	_avisos.add_child(l)
	if _avisos.get_child_count() > 4:
		_avisos.get_child(0).queue_free()
	var tw := l.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


func _fim_fase() -> void:
	match Jogo.fase:
		"fechada":
			_fase.text = Dados.t("hud_fechada")
		"fechando":
			_fase.text = Dados.t("hud_fechando")
		_:
			_fase.text = ""
