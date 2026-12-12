class_name TelaBase
extends Control
## Tela por cima do jogo: fundo escurecido + painel central com título e conteúdo.

var loja: Loja
var painel: PanelContainer
var conteudo: VBoxContainer
var titulo: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.criar()
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.45)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	painel = PanelContainer.new()
	centro.add_child(painel)
	conteudo = VBoxContainer.new()
	conteudo.add_theme_constant_override("separation", 12)
	painel.add_child(conteudo)
	titulo = Tema.rotulo("", 32, Tema.DESTAQUE)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	conteudo.add_child(titulo)
	montar()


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


func fechar() -> void:
	loja.fechar_tela()
