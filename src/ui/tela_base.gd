class_name TelaBase
extends Control
## Tela por cima do jogo: fundo escurecido + painel central com título e conteúdo.

var loja: Loja
var painel: PanelContainer
var conteudo: VBoxContainer
var titulo: Label
var _fundo: ColorRect
var _fechando := false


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
	painel = PanelContainer.new()
	centro.add_child(painel)
	conteudo = VBoxContainer.new()
	conteudo.add_theme_constant_override("separation", 12)
	painel.add_child(conteudo)
	titulo = Tema.titulo("", 36)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	conteudo.add_child(titulo)
	montar()
	_animar_entrada()


## Janela entra com pop elástico (0,9 → 1,05 → 1, DESIGN_COZY), a não ser que a tela tenha o seu.
func _animar_entrada() -> void:
	painel.resized.connect(func(): painel.pivot_offset = painel.size / 2.0)
	_fundo.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_fundo, "modulate:a", 1.0, 0.15)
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
			filho.queue_free()


## Fecha encolhendo pro centro com um pop (~0,25 s); o jogo só volta quando a janela some.
func fechar() -> void:
	if _fechando:
		return
	_fechando = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween().set_parallel(true)
	tw.tween_property(painel, "scale", Vector2(1.06, 1.06), 0.07)
	tw.chain().tween_property(painel, "scale", Vector2(0.2, 0.2), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(painel, "modulate:a", 0.0, 0.18).set_delay(0.05)
	tw.parallel().tween_property(_fundo, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(func():
		if loja != null and loja._tela_aberta == self:
			loja.fechar_tela())
