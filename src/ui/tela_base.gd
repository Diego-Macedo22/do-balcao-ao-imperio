class_name TelaBase
extends Control
## Tela por cima do jogo: fundo escurecido + painel central com título e conteúdo.

var loja: Loja
var painel: PanelContainer
var conteudo: VBoxContainer
var titulo: Label
var _fundo: ColorRect
var _fechando := false
var _centro: CenterContainer
var _ancora: Control  # ponto no meio da tela onde o painel fica pendurado (é ele que encolhe)
var fechavel := true  # mostra o ✕ no canto (desligue em montar() se a tela tem a própria saída obrigatória)
var bt_x: Button  # o ✕ grande, sempre dentro da tela (celular)

const MARGEM_TELA := Vector2(24, 12)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.criar()
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.45)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_fundo = fundo
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	# o painel pendura num ponto fixo no meio da tela: só esse ponto encolhe quando a janela não cabe
	_ancora = Control.new()
	_ancora.name = "Ancora"
	_ancora.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(_ancora)
	painel = PanelContainer.new()
	_ancora.add_child(painel)
	painel.resized.connect(_encaixar)
	painel.minimum_size_changed.connect(func(): _encaixar.call_deferred())
	conteudo = VBoxContainer.new()
	conteudo.add_theme_constant_override("separation", 12)
	painel.add_child(conteudo)
	titulo = Tema.titulo("", 36)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	conteudo.add_child(titulo)
	_centro = centro
	montar()
	if fechavel:
		bt_x = Tema.botao_icone("fechar", _on_x, 80.0)
		bt_x.name = "BotaoFechar"
		bt_x.tooltip_text = Dados.t("fechar")
		Tema.pintar_botao(bt_x, Tema.ALERTA.darkened(0.15))
		add_child(bt_x)
	_centro.resized.connect(_encaixar)
	get_viewport().size_changed.connect(_encaixar)
	_encaixar.call_deferred()
	_animar_entrada()


## Celular: a janela nunca passa da tela (encolhe inteira se precisar) e o ✕ fica no canto dela.
func _encaixar() -> void:
	if not is_inside_tree() or _centro == null:
		return
	var tela := get_viewport_rect().size
	var minimo := painel.get_combined_minimum_size()
	if not painel.size.is_equal_approx(minimo):
		painel.size = minimo  # fora de container o tamanho só cresce: aqui volta pro justo
	var tam := painel.size
	var f := 1.0
	if tam.x > 0.0 and tam.y > 0.0:
		f = minf(1.0, minf((tela.x - MARGEM_TELA.x * 2.0) / tam.x, (tela.y - MARGEM_TELA.y * 2.0) / tam.y))
	painel.position = -tam / 2.0
	_ancora.scale = Vector2(f, f)
	if bt_x == null:
		return
	var lado := bt_x.size.x if bt_x.size.x > 0.0 else 80.0
	var canto := Vector2(tela.x - lado - 16.0, 16.0)
	if painel_visivel():
		canto = tela / 2.0 + Vector2(tam.x, -tam.y) * f / 2.0 + Vector2(-lado * 0.6, -lado * 0.4)
	bt_x.position = canto.clamp(Vector2(8, 8), tela - Vector2(lado + 8.0, lado + 8.0))


func painel_visivel() -> bool:
	return _centro.visible and _ancora.visible and painel.visible


## Telas que não usam o painel do meio (bancadas): o ✕ vai pro canto da tela.
func esconder_painel() -> void:
	_centro.visible = false
	_encaixar.call_deferred()


## ✕: a tela decide o que é fechar (o livro volta pra pausa, a bancada guarda a câmera...).
func _on_x() -> void:
	if has_method("_on_fechar"):
		call("_on_fechar")
	else:
		fechar()


## Janela entra com pop elástico (0,9 → 1,05 → 1, DESIGN_COZY), a não ser que a tela tenha o seu.
func _animar_entrada() -> void:
	painel.resized.connect(func(): painel.pivot_offset = painel.size / 2.0)
	_fundo.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_fundo, "modulate:a", 1.0, 0.15)
	if Acesso.calma:
		painel.scale = Vector2.ONE
		return
	if painel.scale != Vector2.ONE:
		return  # a tela já faz a entrada dela (evento, desbloqueio)
	painel.scale = Vector2(0.9, 0.9)
	var pop := create_tween()
	pop.tween_property(painel, "scale", Vector2(1.05, 1.05), 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	pop.tween_property(painel, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_SINE)


## Sobrescrever para preencher `conteudo`.
func montar() -> void:
	pass


func linha() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	conteudo.add_child(h)
	return h


func limpar_conteudo() -> void:
	for filho in conteudo.get_children():
		if filho != titulo:
			filho.name = "_saindo"  # o nome fica livre pra quem entra no lugar dele agora
			filho.queue_free()


## Fecha encolhendo pro centro com um pop (~0,25 s); o jogo só volta quando a janela some.
func fechar() -> void:
	if _fechando:
		return
	_fechando = true
	if bt_x != null:
		bt_x.visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween().set_parallel(true)
	if not Acesso.calma:
		tw.tween_property(painel, "scale", Vector2(1.06, 1.06), 0.07)
		tw.chain().tween_property(painel, "scale", Vector2(0.2, 0.2), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(painel, "modulate:a", 0.0, 0.18).set_delay(0.05)
	tw.parallel().tween_property(_fundo, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(func():
		if loja == null:  # aberta no menu do começo
			queue_free()
		elif loja._tela_aberta == self:
			loja.fechar_tela())


## Teclado e controle: a primeira seta (ou Tab) põe o foco no primeiro botão; daí em diante o Godot leva.
func _shortcut_input(event: InputEvent) -> void:
	focar_primeiro(self, event)


static func focar_primeiro(raiz: Control, event: InputEvent) -> void:
	if raiz.get_viewport() == null or raiz.get_viewport().gui_get_focus_owner() != null:
		return
	if raiz is TelaBase and not (raiz as TelaBase).painel_visivel():
		return  # nas bancadas as setas são do minijogo
	for a in ["ui_down", "ui_up", "ui_left", "ui_right", "ui_focus_next", "ui_focus_prev"]:
		if event.is_action_pressed(a):
			for b in raiz.find_children("*", "Button", true, false):
				if (b as Button).is_visible_in_tree() and not b.disabled and b.focus_mode == Control.FOCUS_ALL and b.name != "BotaoFechar":
					b.grab_focus()
					raiz.get_viewport().set_input_as_handled()
					return
