extends "res://tests/caso.gd"


class Ponte:
	var avisar: Callable
	var lista := []
	var focos := []
	var trocas := []
	var fechados := []

	func ligar(f) -> void:
		avisar = f

	func campos(t: String) -> void:
		lista = JSON.parse_string(t)

	func foco(id: int) -> void:
		focos.append(id)

	func trocar(_id: int, t: String) -> void:
		trocas.append(t)

	func fechar(id: int) -> void:
		fechados.append(id)


var _p := Ponte.new()


func provas() -> Array:
	TecladoWeb.ligar(_p)
	return [_nome_da_campanha, _busca, _solto]


func _tocar(c: Dictionary) -> void:
	var pos := Vector2(float(c["x"]) + float(c["l"]) * 0.5, float(c["y"]) + float(c["a"]) * 0.5) * Vector2(get_tree().root.size)
	for baixo in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = pos
		ev.global_position = pos
		ev.pressed = baixo
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame


func _campo(raiz: Node) -> LineEdit:
	for e: LineEdit in raiz.find_children("*", "LineEdit", true, false):
		if e.is_visible_in_tree():
			return e
	return null


func _nome_da_campanha() -> void:
	var t := TelaInicio.new()
	add_child(t)
	await esperar(0.3)
	await esperar(0.5)
	var e := _campo(t)
	checar(e != null, "o começo da campanha tem o campo do nome")
	if e != null:
		await _usar(e)
	t.queue_free()
	await esperar(0.3)
	checar(_p.lista.is_empty(), "a tela fechou e o campo saiu da lista")


func _busca() -> void:
	var l: Loja = await nova_loja()
	Laboratorio.entrar()
	Jogo.demo = true
	TelaMods.abrir(l)
	await esperar(0.5)
	var e := _campo(l)
	checar(e != null, "o laboratório tem a busca")
	if e != null:
		await _usar(e)
	l.fechar_tela()
	Laboratorio.sair()
	Jogo.demo = false
	await esperar(0.5)
	var pc := TelaComputador.new()
	pc.loja = l
	pc.aba_inicial = "navegador"
	l.abrir_tela(pc)
	await esperar(0.5)
	checar(_campo(pc) != null and _p.lista.size() >= 1, "o computador da loja também tem os campos dele")
	for c: Dictionary in _p.lista.duplicate():
		_p.focos.clear()
		await _tocar(c)
		checar(_p.focos.has(int(c["id"])), "tocar no campo do computador pega ele")
	l.fechar_tela()
	await esperar(0.5)
	checar(_p.lista.is_empty(), "fechou o computador e a lista esvaziou")


func _usar(e: LineEdit) -> void:
	checar(_p.lista.size() == 1, "o navegador recebeu o campo")
	var c: Dictionary = _p.lista[0]
	var id := int(c["id"])
	checar(float(c["x"]) >= 0.0 and float(c["x"]) + float(c["l"]) <= 1.001 and float(c["y"]) >= 0.0 and float(c["y"]) + float(c["a"]) <= 1.001, "o lugar dele cabe na tela")
	_p.focos.clear()
	await _tocar(c)
	checar(e.has_focus() and _p.focos.has(id), "tocar no lugar que o navegador conhece pega esse campo")
	_p.fechados.clear()
	_p.avisar.call(["abriu", id, e.text])
	await esperar(0.6)
	checar(_p.fechados.is_empty(), "o teclado fica aberto")
	var ouvidos := []
	e.text_changed.connect(func(x): ouvidos.append(x))
	_p.avisar.call(["texto", id, "Zé"])
	checar(e.text == "Zé" and ouvidos == ["Zé"], "o que se digita chega no campo e avisa a tela")
	_p.trocas.clear()
	await esperar(0.3)
	checar(_p.trocas.is_empty(), "o jogo não devolve o texto por cima de quem digita")
	if e.max_length > 0:
		_p.avisar.call(["texto", id, "a".repeat(e.max_length + 5)])
		checar(e.text.length() == e.max_length, "respeita o tamanho máximo")
	_p.avisar.call(["fim", id, e.text])
	checar(not e.has_focus(), "fechar o teclado solta o campo")


func _solto() -> void:
	var e := LineEdit.new()
	e.size = Vector2(200, 50)
	add_child(e)
	await esperar(0.3)
	var id := int(_p.lista[0]["id"])
	_p.fechados.clear()
	_p.avisar.call(["abriu", id, ""])
	await esperar(0.6)
	checar(_p.fechados == [id], "campo tapado, que não pegou o toque, fecha o teclado")
	var foi := []
	e.text_submitted.connect(func(x):
		foi.append(x)
		e.queue_free())
	e.grab_focus()
	_p.avisar.call(["abriu", id, ""])
	_p.avisar.call(["enviar", id, "loja"])
	checar(foi == ["loja"], "OK envia o texto")
	await esperar(0.3)
	checar(_p.lista.is_empty() and not is_instance_valid(e), "campo que some ao enviar não deixa resto")
