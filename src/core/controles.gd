class_name Controles
extends RefCounted
## Mapa de controles (teclado, mouse, controle). O toque fica em src/ui/controles_toque.gd.


static func configurar() -> void:
	_acao("mover_frente", [KEY_W, KEY_UP], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_acao("mover_tras", [KEY_S, KEY_DOWN], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_acao("mover_esquerda", [KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_acao("mover_direita", [KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_acao("interagir", [], [MOUSE_BUTTON_LEFT], [])
	_acao("interagir_tecla", [KEY_E, KEY_SPACE], [], [], [JOY_BUTTON_A])
	_acao("confirmar", [KEY_ENTER, KEY_KP_ENTER], [], [], [JOY_BUTTON_X])  # termina a etapa do minijogo
	_acao("soltar", [KEY_Q], [MOUSE_BUTTON_RIGHT], [], [JOY_BUTTON_B])
	_acao("mover", [KEY_F], [], [], [JOY_BUTTON_Y])
	_acao("vender", [KEY_V], [], [], [JOY_BUTTON_X])
	_acao("arremessar", [KEY_G], [], [], [JOY_BUTTON_RIGHT_SHOULDER])  # segura = mira, solta = joga
	_acao("pausa", [KEY_ESCAPE, KEY_P], [], [], [JOY_BUTTON_START])
	_acao("receitas", [KEY_R, KEY_TAB], [], [], [JOY_BUTTON_BACK])
	_acao("caderninho", [KEY_B], [], [], [JOY_BUTTON_LEFT_SHOULDER])
	_acao("ajuda", [KEY_H, KEY_F1], [], [])
	_acao("obra", [KEY_O], [], [])
	_acao("missoes", [KEY_J], [], [])
	_acao("evolucao", [KEY_N], [], [])
	_acao("mapa", [KEY_M], [], [], [JOY_BUTTON_DPAD_UP])
	_acao("mapa_mais", [KEY_EQUAL, KEY_KP_ADD, KEY_PAGEUP], [], [], [JOY_BUTTON_DPAD_RIGHT])
	_acao("mapa_menos", [KEY_MINUS, KEY_KP_SUBTRACT, KEY_PAGEDOWN], [], [], [JOY_BUTTON_DPAD_LEFT])
	_acao("mapa_zoom", [KEY_Z], [], [], [JOY_BUTTON_DPAD_DOWN])
	_acao("camera", [KEY_C], [], [], [JOY_BUTTON_RIGHT_STICK])  # inclinada <-> de cima
	_acao("camera_primeira", [KEY_X], [], [], [JOY_BUTTON_LEFT_STICK])
	_acao("olhar_esquerda", [], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_acao("olhar_direita", [], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_acao("olhar_cima", [], [], [[JOY_AXIS_RIGHT_Y, -1.0]])
	_acao("olhar_baixo", [], [], [[JOY_AXIS_RIGHT_Y, 1.0]])


static func _acao(nome: String, teclas: Array, mouse: Array, eixos: Array, botoes: Array = []) -> void:
	if InputMap.has_action(nome):
		return
	InputMap.add_action(nome, 0.3)
	for k in teclas:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(nome, e)
	for b in mouse:
		var e := InputEventMouseButton.new()
		e.button_index = b
		InputMap.action_add_event(nome, e)
	for par in eixos:
		var e := InputEventJoypadMotion.new()
		e.axis = par[0]
		e.axis_value = par[1]
		InputMap.action_add_event(nome, e)
	for b in botoes:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		InputMap.action_add_event(nome, e)
