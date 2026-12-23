class_name Hud
extends Control
## HUD: dinheiro, dia, hora, reputação, pedidos anotados, mira, ação atual, avisos e controles de toque.

var loja: Loja
var botao_obra: Button = null  # entra no modo obra (some com a loja aberta)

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
var _nivel: Label
var _barra_xp: ProgressBar
var _caixa_xp: HBoxContainer
var _fila_vinhetas: Array[Vinheta] = []
var vinheta_atual: Vinheta
var _quebra_acao := TextServer.AUTOWRAP_OFF  # como o tema deixa os textos do meio da tela


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Tema.criar()

	var topo_esq := PanelContainer.new()
	topo_esq.position = Vector2(48, 24)
	topo_esq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(topo_esq)
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo_esq.add_child(coluna)
	_info = Tema.rotulo("", 26)
	_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	coluna.add_child(_info)
	# nível: estrela, "Nível N" e a barrinha de XP até o próximo
	_caixa_xp = HBoxContainer.new()
	_caixa_xp.name = "XP"
	_caixa_xp.add_theme_constant_override("separation", 6)
	_caixa_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(_caixa_xp)
	var estrela := TextureRect.new()
	estrela.texture = Visuais.icone("estrela_xp")
	estrela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	estrela.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	estrela.custom_minimum_size = Vector2(30, 30)
	_caixa_xp.add_child(estrela)
	_nivel = Tema.rotulo("", 22, Tema.DESTAQUE)
	_nivel.autowrap_mode = TextServer.AUTOWRAP_OFF
	_caixa_xp.add_child(_nivel)
	_barra_xp = ProgressBar.new()
	_barra_xp.name = "BarraXP"
	_barra_xp.custom_minimum_size = Vector2(150, 16)
	_barra_xp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_barra_xp.show_percentage = false
	_barra_xp.max_value = 1.0
	_barra_xp.step = 0.0
	_barra_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var trilho := Tema.botao_caixa(Tema.CREME.darkened(0.12), 8, true)
	var cheio := Tema.botao_caixa(Tema.DESTAQUE, 8, true)
	for sb in [trilho, cheio]:
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		sb.border_width_bottom = 0
		sb.expand_margin_top = 0
	_barra_xp.add_theme_stylebox_override("background", trilho)
	_barra_xp.add_theme_stylebox_override("fill", cheio)
	_caixa_xp.add_child(_barra_xp)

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
	_quebra_acao = _acao.autowrap_mode
	_fase = _rotulo_centro(Vector2(-400, -170), 26)
	_fase.add_theme_color_override("font_color", Tema.DESTAQUE)

	_avisos = VBoxContainer.new()
	_avisos.add_theme_constant_override("separation", 6)
	_ancorar(_avisos, Control.PRESET_CENTER_TOP, Rect2(-300, 24, 600, 0))
	_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_avisos)

	_dica_teclado = Tema.rotulo("", 18, Color(Tema.TEXTO, 0.7))
	_ancorar(_dica_teclado, Control.PRESET_BOTTOM_LEFT, Rect2(48, -50, 900, 30))
	_dica_teclado.autowrap_mode = TextServer.AUTOWRAP_OFF
	_dica_teclado.add_theme_constant_override("outline_size", 6)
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
	Eventos.aviso_imagem.connect(func(texto: String, imagem: Texture2D): _on_aviso(texto, "fixo", imagem))
	Eventos.nivel_subiu.connect(_on_nivel)
	Eventos.fase_mudou.connect(_on_fase)
	Eventos.marco.connect(_on_marco)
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


## Na bancada o pedido já aparece no cartão de cima: a lista da direita sai pra dar lugar aos botões.
func mostrar_tickets(visivel: bool) -> void:
	if _tickets != null:
		_tickets.visible = visivel


func mostrar_controles(visivel: bool) -> void:
	var toque := Jogo.usar_toque()
	_toque.ativo = visivel and toque
	_toque.visible = visivel and toque
	_dica_teclado.visible = visivel and not toque
	var de_cima := loja.jogador != null and loja.jogador.visto_de_cima()
	_dica_teclado.text = Dados.t("hud_teclas_cima" if de_cima else "hud_teclas")
	_mira.visible = visivel and not de_cima
	# de cima o meio da tela é o seu boneco: o texto da ação desce
	for par in [[_acao, 40.0], [_mover, 96.0 if de_cima else 84.0]]:
		var l: Label = par[0]
		l.offset_top = float(par[1]) + (172.0 if de_cima else 0.0)
		l.offset_bottom = l.offset_top + 50.0
	_acao.visible = visivel
	_mover.visible = visivel and not toque


func _process(_delta: float) -> void:
	if botao_obra != null and loja != null:
		botao_obra.visible = (Jogo.fase == "fechada" or Jogo.fase == "balanco") and loja.modo_obra == null and _acao.visible
	var estrelas := "★".repeat(int(round(Jogo.reputacao))) + "☆".repeat(5 - int(round(Jogo.reputacao)))
	_info.text = "%s · %s\nR$ %s\n%s" % [Dados.t("hud_dia", {"dia": Jogo.dia}), loja.hora_do_dia(), Dados.reais(Jogo.dinheiro), estrelas]
	if Jogo.fase == "aberta":
		_info.text += "\n" + Dados.t("hud_meta", {"a": int(Jogo.registro.get("atendidos", 0)), "m": Jogo.meta_do_dia()})
	_nivel.text = Dados.t("hud_nivel", {"n": Jogo.nivel})
	_barra_xp.value = lerpf(_barra_xp.value, Jogo.progresso_nivel(), 0.15) if _barra_xp.value <= Jogo.progresso_nivel() \
		else Jogo.progresso_nivel()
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


## De cima, o texto da ação ganha uma plaquinha do tamanho dele: por baixo passa a loja inteira.
func _plaquinhas() -> void:
	var de_cima := loja.jogador.visto_de_cima()
	for l: Label in [_acao, _mover]:
		if de_cima != l.has_theme_stylebox_override("normal"):
			if de_cima:
				var sb := StyleBoxFlat.new()
				sb.bg_color = Color(Tema.SUPERFICIE, 0.9)
				sb.set_corner_radius_all(16)
				l.add_theme_stylebox_override("normal", sb)
				l.autowrap_mode = TextServer.AUTOWRAP_OFF
			else:
				l.remove_theme_stylebox_override("normal")
				l.autowrap_mode = _quebra_acao
		var meia := 400.0
		if de_cima:
			meia = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x / 2.0 + 22.0
			l.self_modulate.a = 0.0 if l.text == "" else 1.0
		else:
			l.self_modulate.a = 1.0
		l.offset_left = -meia
		l.offset_right = meia
		l.offset_bottom = l.offset_top + (40.0 if de_cima else 50.0)
	# no celular o botão grande já diz a ação: embaixo só ficam as dicas
	if de_cima and Jogo.usar_toque() and not loja.jogador.acao_atual.begins_with("!"):
		_acao.self_modulate.a = 0.0


func _atualizar_tickets() -> void:
	for filho in _tickets.get_children():
		filho.queue_free()
	for p in loja.tickets:
		var painel := PanelContainer.new()
		painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := Tema.rotulo(Dados.t("hud_pedido", {"n": p.numero, "texto": p.resumo()}) + ("  ·  " + Dados.t("hud_turma") if p.turma else ""), 22, Tema.TEXTO)
		painel.add_child(l)
		_tickets.add_child(painel)


# --- Vinhetas (uma por vez, em fila) ------------------------------------------------

func vinheta(id: String, titulo: String, sub: String = "", cor: Color = Tema.LANCHONETE_VERMELHO) -> void:
	var v := Vinheta.criar(id, titulo, sub, cor)
	v.terminou.connect(_proxima_vinheta)
	_fila_vinhetas.append(v)
	if vinheta_atual == null:
		_proxima_vinheta()


func _proxima_vinheta() -> void:
	vinheta_atual = null
	if _fila_vinhetas.is_empty():
		return
	vinheta_atual = _fila_vinhetas.pop_front()
	add_child(vinheta_atual)
	Visuais.tocar("contratou")


func _on_fase(fase: String) -> void:
	match fase:
		"aberta":
			vinheta("abrir", Dados.t("hud_dia", {"dia": Jogo.dia}), Dados.t("vinheta_abrir_sub"), Tema.LANCHONETE_VERMELHO)
		"fechando":
			vinheta("fechar", Dados.t("vinheta_fechar"), Dados.t("vinheta_fechar_sub"), Color("#8A5A9E"))


func _on_marco(id: String) -> void:
	match id:
		"meta":
			Visuais.tocar("comemoracao")
			Efeitos.confete_tela(self)
			# cartão pequeno: a faixa grande tapava os pedidos no meio do serviço
			_on_aviso(Dados.t("vinheta_meta") + " " + Dados.t("vinheta_meta_sub", {"xp": int(Dados.progressao.get("xp_meta", 50))}), "bom")
		"primeiro":
			_on_aviso(Dados.t("vinheta_primeiro"), "bom")


func _on_nivel(n: int) -> void:
	Visuais.tocar("nivel_subiu")
	Efeitos.confete_tela(self)
	vinheta("nivel", Dados.t("vinheta_nivel", {"n": n}), Dados.t("vinheta_nivel_sub"), Color("#D98A2B"))
	_caixa_xp.pivot_offset = _caixa_xp.size / 2.0
	var tw := create_tween()
	tw.tween_property(_caixa_xp, "scale", Vector2(1.25, 1.25), 0.15).set_trans(Tween.TRANS_BACK)
	tw.tween_property(_caixa_xp, "scale", Vector2.ONE, 0.2)


const ICONE_AVISO := {"bom": "estrela_xp", "ruim": "paciencia", "info": "relogio"}
const COR_AVISO := {"bom": Color("#3E9B62"), "ruim": Color("#D9534F"), "info": Color("#B07A55"), "fixo": Color("#8A63D2")}


## Aviso em cartãozinho creme: faixa colorida do lado, ícone, entra com pop e sobe sumindo.
func _on_aviso(texto: String, tipo: String, imagem: Texture2D = null) -> void:
	var cor: Color = COR_AVISO.get(tipo, COR_AVISO["info"])
	var cartao := PanelContainer.new()
	cartao.name = "Aviso"
	cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartao.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFF1D6")
	sb.set_corner_radius_all(18)
	sb.border_color = cor
	sb.border_width_left = 10
	sb.border_width_bottom = 4
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 20
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	cartao.add_theme_stylebox_override("panel", sb)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartao.add_child(linha)
	var icone := TextureRect.new()
	icone.texture = imagem if imagem != null else Visuais.icone(ICONE_AVISO.get(tipo, "relogio"))
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.custom_minimum_size = Vector2(64, 64) if imagem != null else Vector2(34, 34)  # retrato maior
	icone.visible = icone.texture != null
	linha.add_child(icone)
	var l := Tema.rotulo(texto, 22, Tema.TEXTO)
	l.add_theme_font_override("font", Tema.fonte(true))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	linha.add_child(l)
	_avisos.add_child(cartao, true)
	while _avisos.get_child_count() > 4:
		var velho := _avisos.get_child(0)
		_avisos.remove_child(velho)
		velho.queue_free()
	cartao.resized.connect(func(): cartao.pivot_offset = cartao.size / 2.0)
	cartao.scale = Vector2(0.6, 0.6)
	var tw := cartao.create_tween()
	tw.tween_property(cartao, "scale", Vector2(1.06, 1.06), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(cartao, "scale", Vector2.ONE, 0.08)
	tw.tween_interval(2.4)
	tw.tween_property(cartao, "modulate:a", 0.0, 0.4)
	tw.tween_callback(cartao.queue_free)


func _fim_fase() -> void:
	_plaquinhas()
	match Jogo.fase:
		"fechada":
			_fase.text = "" if loja.dia_zero != null else Dados.t("hud_fechada")
		"fechando":
			_fase.text = Dados.t("hud_limpeza" if loja.hora_da_limpeza else "hud_fechando")
		_:
			_fase.text = ""
