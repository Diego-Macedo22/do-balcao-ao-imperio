extends "res://tests/caso.gd"
## O dedo no celular: depois de bater, arremessar ou abrir qualquer coisa, a tela inteira tem que continuar respondendo.
## Os toques entram pelo Input do motor (o mesmo caminho do celular), não chamando o controle direto.
## godot --headless --fixed-fps 60 res://tests/teste_toque.tscn


func provas() -> Array:
	return [_aviso_perdido, _direcional_perdido, _cartao_transparente, _cliente, _ladrao, _bigode, _moto]


## O Safari não avisou que o dedo saiu: a câmera tem que continuar virando com o próximo dedo, na hora.
func _aviso_perdido() -> void:
	Jogo.controles_toque = 1
	var loja := await nova_loja()
	var j := loja.jogador
	_t = loja.hud._toque
	j.segurar({"tipo": "vassoura"})
	await esperar(0.2)
	var p := Vector2(0.7, 0.4) * _t.size
	_dedo(500, p, true)
	_arrasta(500, p + Vector2(20, 0), Vector2(20, 0))
	await get_tree().process_frame
	_dedo(501, _t._rect_arremessar().get_center(), true)  # bate, e nenhum dos dois avisa que saiu
	await get_tree().process_frame
	await esperar(0.3)
	checar(await _virou(j, 502, p) > 0.2, "com o aviso perdido, o dedo seguinte vira a câmera")
	checar(await _virou(j, 503, Vector2(0.5, 0.6) * _t.size) > 0.2, "em outro canto também")
	await esperar(1.0)
	var antes := j.mao.get_child_count()
	Toques.navegador_diz("504")  # o navegador só vê o dedo novo
	_dedo(504, _t._rect_arremessar().get_center(), true)
	await get_tree().process_frame
	checar(_t._arr_idx == 504, "o botão Bater aceita o dedo novo mesmo com o velho perdido")
	await get_tree().process_frame
	await get_tree().process_frame
	checar(Toques.perdidos >= 2 and Toques._dedos.keys() == [504], "os dedos perdidos foram soltos (%d)" % Toques.perdidos)
	Toques.navegador_diz("")
	_dedo(504, Vector2.ZERO, false)
	await get_tree().process_frame
	checar(_t._arr_idx == -1 and _t._olhando.is_empty(), "ninguém ficou preso")
	checar(j.mao.get_child_count() == antes, "a vassoura continua na mão")
	Toques._sabe = false


## Direcional com o aviso perdido: o boneco não pode sair andando sozinho.
func _direcional_perdido() -> void:
	Jogo.controles_toque = 1
	var loja := await nova_loja()
	_t = loja.hud._toque
	await esperar(0.2)
	var p := Vector2(0.15, 0.8) * _t.size
	Toques.navegador_diz("600")
	_dedo(600, p, true)
	_arrasta(600, p + Vector2(0, -90), Vector2(0, -90))
	await get_tree().process_frame
	checar(loja.jogador.mover_toque.y < -0.5, "o direcional anda")
	Toques.navegador_diz("")
	await get_tree().process_frame
	await get_tree().process_frame
	checar(loja.jogador.mover_toque == Vector2.ZERO and _t._joy_idx == -1, "sumiu o dedo, parou de andar")
	Toques.navegador_diz("601")
	_dedo(601, p, true)
	_arrasta(601, p + Vector2(90, 0), Vector2(90, 0))
	await get_tree().process_frame
	checar(loja.jogador.mover_toque.x > 0.5, "o próximo dedo assume o direcional")
	_dedo(601, p, false)
	Toques._sabe = false
	await get_tree().process_frame


## Botão de cartão que já sumiu (transparente) não come o toque.
func _cartao_transparente() -> void:
	Jogo.controles_toque = 1
	var loja := await nova_loja()
	_t = loja.hud._toque
	var b := Button.new()
	loja.ui.add_child(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var apertos := [0]
	b.pressed.connect(func(): apertos[0] += 1)
	b.modulate.a = 0.0
	await esperar(0.2)
	checar(await _virou(loja.jogador, 700, Vector2(0.7, 0.4) * _t.size) > 0.2 and apertos[0] == 0, "transparente: o toque passa")
	b.modulate.a = 1.0
	await _virou(loja.jogador, 701, Vector2(0.7, 0.4) * _t.size)
	checar(apertos[0] == 1, "visível: o botão é apertado")
	b.queue_free()


func _cliente() -> void:
	await _varre_depois_de_bater("cliente")


func _ladrao() -> void:
	await _varre_depois_de_bater("ladrao")


func _bigode() -> void:
	await _varre_depois_de_bater("bigode")


func _moto() -> void:
	await _varre_depois_de_bater("moto")


var _t: ControlesToque


func _dedo(i: int, p: Vector2, apertou: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = _t.get_viewport().get_screen_transform() * p
	e.pressed = apertou
	Input.parse_input_event(e)


func _arrasta(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = _t.get_viewport().get_screen_transform() * p
	e.relative = rel
	Input.parse_input_event(e)


## O dedo encosta em `p`, arrasta 80 px e solta. Devolve quanto a câmera virou.
func _virou(j: Jogador, i: int, p: Vector2) -> float:
	var antes := j.rotation.y
	_dedo(i, p, true)
	await get_tree().process_frame
	_arrasta(i, p + Vector2(80, 0), Vector2(80, 0))
	await get_tree().process_frame
	_dedo(i, p + Vector2(80, 0), false)
	await get_tree().process_frame
	return absf(angle_difference(antes, j.rotation.y))


func _varre_depois_de_bater(alvo: String) -> void:
	Jogo.controles_toque = 1
	var loja := await nova_loja()
	var j := loja.jogador
	_t = loja.hud._toque
	print("toque ativo=", _t.ativo, " tamanho=", _t.size)
	var n := 10
	for vez in 1:
		var no: Node3D
		match alvo:
			"cliente":
				no = freguesa(loja)
				no.fixo = {}
			"ladrao": no = Ladrao.entrar(loja, "larica")
			"bigode": no = Bigode.entrar(loja, "sabotar", "turista")
			"moto": no = loja.moto
		if no == null:
			continue
		j.segurar({"tipo": "vassoura"})
		if alvo != "moto":
			no.global_position = Vector3(0, 0.05, 2.4)
		j.global_position = no.global_position + Vector3(0, 0.05, 1.3)
		j.rotation.y = 0.0
		await esperar(0.2)
		var bater := _t._rect_arremessar().get_center()
		# um dedo segurando a câmera, outro batendo: é assim que se joga
		n += 2
		_dedo(n, Vector2(_t.size.x * 0.62, _t.size.y * 0.35), true)
		await get_tree().process_frame
		_dedo(n + 1, bater, true)
		await get_tree().process_frame
		_dedo(n + 1, bater, false)
		await get_tree().process_frame
		_dedo(n, Vector2(_t.size.x * 0.62, _t.size.y * 0.35), false)
		var travou := 0
		for k in 20:
			await esperar(1.0)
			var ruins := []
			for x in [0.5, 0.65, 0.8]:
				for y in [0.25, 0.45, 0.65]:
					var p := Vector2(x, y) * _t.size
					n += 1
					if await _virou(j, n, p) < 0.05:
						ruins.append([x, y, _t._botao_em(p)])
			if not ruins.is_empty():
				travou += 1
				print(alvo, " t=", k, " olhar=", _t._olhando, " joy=", _t._joy_idx, " arr=", _t._arr_idx, " tela=", loja._tela_aberta, " ruins=", ruins)
		checar(travou == 0, "%s: 20 s varrendo a tela depois de bater, a câmera sempre virou (%d falhas)" % [alvo, travou])
