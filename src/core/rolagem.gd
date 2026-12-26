extends Node
## Autoload Rolagem: em toda lista que rola, o dedo pode começar em cima de qualquer coisa (botão, cartão, ficha, foto).
## No Godot um botão ou painel fica com o toque só pra ele, e a lista atrás nem sabe que o dedo andou. Aqui, tudo que entra numa
## lista passa o toque adiante. O aperto continua do botão: ele só desiste quando o dedo anda mais que a folga
## (gui/common/default_scroll_deadzone no project.godot).
## Quem precisa do arrasto pra si (deslizante, lista dentro de lista) fica como está; outro controle assim usa o meta "arrasto_proprio".

var _botao: Control  # o que está apertado agora
var _soltar: Callable


func _enter_tree() -> void:
	get_tree().node_added.connect(_entrou)


func _entrou(n: Node) -> void:
	if n is ScrollContainer and not (n as ScrollContainer).scroll_started.is_connected(_rolou):
		(n as ScrollContainer).scroll_started.connect(_rolou)
	var c := n as Control
	if c == null or c.mouse_filter != Control.MOUSE_FILTER_STOP or c is ScrollContainer or c is Range or c.has_meta("arrasto_proprio"):
		return
	var pai := c.get_parent() as Control
	while pai != null:
		if pai is ScrollContainer:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		pai = pai.get_parent() as Control


## O botão que encolhe avisa quem é e como volta: quando a lista começa a andar, o Godot cancela o aperto mas não solta o botão.
func apertou(b: Control, soltar: Callable) -> void:
	_botao = b
	_soltar = soltar


func _rolou() -> void:
	if is_instance_valid(_botao) and _botao.is_inside_tree():
		_soltar.call()
	_botao = null
