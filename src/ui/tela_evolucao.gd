class_name TelaEvolucao
extends TelaBase
## A evolução da loja em uma tela só dela: toque na barra de XP, tecla N ou pausa. O conteúdo é o AppEvolucao.

var _corpo: VBoxContainer


static func abrir(p_loja: Loja, parte := "") -> TelaEvolucao:
	if parte != "":
		AppEvolucao.parte = parte
	var t := TelaEvolucao.new()
	t.loja = p_loja
	p_loja.abrir_tela(t)
	return t


func montar() -> void:
	titulo.text = Dados.t("evo_titulo", {"nome": Imperio.nome(Imperio.atual())})
	_corpo = VBoxContainer.new()
	_corpo.name = "Corpo"
	_corpo.add_theme_constant_override("separation", 10)
	_corpo.custom_minimum_size = Vector2(1130, 566)
	conteudo.add_child(_corpo)
	_refazer()


func _refazer() -> void:
	for f in _corpo.get_children():
		_corpo.remove_child(f)
		f.queue_free()
	AppEvolucao.montar(_corpo, _refazer)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa") or event.is_action_pressed("evolucao"):
		get_viewport().set_input_as_handled()
		fechar()
