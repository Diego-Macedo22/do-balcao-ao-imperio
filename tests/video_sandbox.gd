extends Node
## Vídeo do sandbox: colisão dos clientes, encomenda pelo computador, caminhão que joga a caixa,
## montar o móvel girando 360° pela mira (com encaixe), e mover móvel com a loja aberta.
## godot --rendering-method gl_compatibility --write-movie <saida.avi> --fixed-fps 30 res://tests/video_sandbox.tscn

var loja: Loja
var _titulo: Label
var _cam: Camera3D


func _ready() -> void:
	Jogo.caminho_save = "user://save_video.json"
	Jogo.controles_toque = 0
	_criar_titulo()
	await _trecho_colisao()
	await _trecho_expressoes()
	await _trecho_entrega()
	await _trecho_mover_aberta()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _trecho_colisao() -> void:
	_nova_loja()
	_mostrar_titulo("Clientes não se atravessam mais e viram suave")
	loja.abrir_loja()
	loja._proximo_cliente = 0.1
	_camera()
	_cam.global_position = Vector3(-1.0, 6.5, 7.5)
	_cam.look_at(Vector3(-2.2, 0.3, 2.2))
	Engine.time_scale = 1.5
	var t := 0.0
	while t < 10.0:
		if loja._proximo_cliente > 0.9:
			loja._proximo_cliente = 0.9
		await get_tree().process_frame
		t += get_process_delta_time()
	Engine.time_scale = 1.0


func _trecho_expressoes() -> void:
	_nova_loja()
	_mostrar_titulo("Expressões da Marin no rosto (neutro, falando, feliz, bravo, estrela)")
	_camera()
	_cam.fov = 50
	var ids := ["cliente_normal", "cliente_normal_2", "cliente_normal_3", "cliente_apressado",
		"cliente_exigente", "funcionario_cozinheiro", "seguranca", "vilao"]
	var rostos: Array = []
	for i in ids.size():
		var m := Visuais.modelo("personagem", ids[i], "", Vector3(0.6, 1.6, 0.6))
		loja.add_child(m)
		m.position = Vector3(-3.5 + i * 1.0, 0, 3.0)
		m.rotation.y = 0.0  # de frente pra câmera
		rostos.append(Rosto.colocar(m))
	_cam.global_position = Vector3(0, 1.3, 6.7)
	_cam.look_at(Vector3(0, 0.9, 3.0))
	for e in ["neutro", "falando", "feliz", "bravo", "estrela"]:
		for i in rostos.size():
			if rostos[i] != null:
				rostos[i].mostrar(e)
		await _esperar(1.3)


func _trecho_entrega() -> void:
	_nova_loja()
	loja.ui.visible = true
	var j := loja.jogador
	Jogo.dinheiro = 400.0
	_mostrar_titulo("Encomenda pelo computador (aba Móveis)")
	_pos(j, Vector3(3.8, 0.05, -2.9), 0.0, -0.35)
	await _esperar(0.6)
	var tela := TelaComputador.new()
	tela.loja = loja
	tela.aba_inicial = "moveis"
	loja.abrir_tela(tela)
	await _esperar(1.6)
	loja.entregas.encomendar("mesa")
	await _esperar(1.6)
	loja.fechar_tela()
	# corte: pula a espera
	_mostrar_titulo("10 segundos depois: entrega \"cuidadosa\"")
	loja.ui.visible = false
	loja.entregas.a_caminho[0]["t"] = 1.2
	_camera()
	_cam.fov = 60
	_cam.global_position = Vector3(6.5, 1.7, 8.0)
	_cam.look_at(Vector3(-1.5, 0.7, 11.5))
	var t := 0.0
	var lento := false
	while t < 9.0:
		var cam_alvo := Vector3(-1.5, 0.7, 11.5)
		if not loja.entregas.caminhoes.is_empty():
			var x: float = loja.entregas.caminhoes[0]["no"].position.x
			lento = x > Entregas.X_ARREMESSO - 0.6 and x < Entregas.X_ARREMESSO + 4.0
		elif not loja.entregas.caixas.is_empty():
			lento = false
		if not loja.entregas.caixas.is_empty():
			cam_alvo = loja.entregas.caixas[0].global_position
		Engine.time_scale = 0.35 if lento else 1.0
		var olhar := -_cam.global_transform.basis.z
		var desejado := (cam_alvo - _cam.global_position).normalized()
		_cam.look_at(_cam.global_position + olhar.lerp(desejado, 0.06))
		await get_tree().process_frame
		t += get_process_delta_time() / maxf(Engine.time_scale, 0.01)
	Engine.time_scale = 1.0
	# abrir e montar, em primeira pessoa
	_mostrar_titulo("Abre a caixa e coloca onde quiser: 360° pela mira, sem grade")
	loja.ui.visible = true
	_cam.current = false
	j.camera.current = true
	var cx: CaixaEntrega = loja.entregas.caixas[0]
	var p := cx.global_position
	_pos(j, Vector3(p.x - 0.3, 0.05, p.z + 1.6), -0.15, -0.55)
	await _esperar(1.4)
	cx.interagir(j)
	await _esperar(0.8)
	await _ir(j, Vector3(0.0, 0.05, 8.6), 0.0, -0.4, 1.0)
	await _ir(j, Vector3(-0.3, 0.05, 4.2), 0.0, -0.42, 1.4)
	# volta completa devagar: o fantasma acompanha (verde/vermelho)
	var tw := create_tween()
	tw.tween_property(j, "rotation:y", j.rotation.y + TAU, 6.0).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_mostrar_titulo("Encaixa do lado de outra igual (e nas paredes)")
	await _ir(j, Vector3(-0.5, 0.05, 3.45), -PI / 2.0 + 0.1, -0.4, 1.4)
	await _esperar(1.4)
	j.interagir()
	await _esperar(1.5)


func _trecho_mover_aberta() -> void:
	_mostrar_titulo("Mover com a loja aberta (F): não pode em cima de cliente")
	var j := loja.jogador
	loja.abrir_loja()
	loja._proximo_cliente = 0.1
	Engine.time_scale = 3.0
	var espera := 0.0
	while espera < 30.0:  # até ter alguém parado na fila
		var parado := false
		for c in loja.clientes:
			if c.chegou() and c.estado in ["fila", "balcao", "esperando"]:
				parado = true
		if parado:
			break
		await _esperar(0.2)
		espera += 0.2
	Engine.time_scale = 1.0
	_pos(j, Vector3(1.4, 0.05, 5.6), -PI / 2.0, -0.38)
	await _esperar(1.3)
	j.mover()
	await _esperar(0.6)
	# mira num cliente parado na fila (o fantasma em cima dele fica vermelho)
	var alvo: Cliente = null
	for c in loja.clientes:
		if c.chegou() and c.estado in ["fila", "balcao", "esperando"]:
			alvo = c
	if alvo != null:
		var d := alvo.global_position - j.global_position
		d.y = 0.0
		var perto := alvo.global_position - d.normalized() * 2.4
		perto.y = 0.05
		await _ir(j, perto, atan2(-d.x, -d.z), -atan(1.35 / 2.4), 1.6)
		await _esperar(2.0)
	_mostrar_titulo("Lugar livre: verde, coloca")
	await _ir(j, Vector3(-2.2, 0.05, 5.4), PI / 2.0, -0.42, 1.5)
	await _esperar(1.0)
	j.interagir()
	await _esperar(0.6)
	_mostrar_titulo("Clientes recalculam o caminho na hora")
	loja.ui.visible = false
	_camera()
	_cam.global_position = Vector3(2.0, 8.5, 9.0)
	_cam.look_at(Vector3(-1.0, 0, 3.0))
	loja._proximo_cliente = 0.1
	await _esperar(5.0)


# --- ajudantes -----------------------------------------------------------------

func _nova_loja() -> void:
	if loja != null:
		loja.queue_free()
	Jogo.novo_jogo("mina")
	loja = Loja.new()
	add_child(loja)
	loja.ui.visible = false
	_cam = null


func _camera() -> void:
	_cam = Camera3D.new()
	_cam.fov = 55
	loja.add_child(_cam)
	_cam.current = true


func _criar_titulo() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 50
	add_child(camada)
	var fundo := PanelContainer.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	fundo.offset_top = -86
	fundo.offset_bottom = -28
	fundo.offset_left = -330
	fundo.offset_right = 330
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#241A3DDD")
	estilo.set_corner_radius_all(14)
	fundo.add_theme_stylebox_override("panel", estilo)
	camada.add_child(fundo)
	_titulo = Label.new()
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titulo.add_theme_font_size_override("font_size", 26)
	_titulo.add_theme_color_override("font_color", Color("#FFB340"))
	fundo.add_child(_titulo)


func _mostrar_titulo(texto: String) -> void:
	_titulo.text = texto


func _pos(j: Jogador, p: Vector3, yaw: float, pitch: float) -> void:
	j.global_position = p
	j.rotation.y = yaw
	j._pitch = pitch
	j.camera.rotation.x = pitch


func _ir(j: Jogador, p: Vector3, yaw: float, pitch: float, dur: float) -> void:
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(j, "global_position", p, dur)
	tw.tween_property(j, "rotation:y", j.rotation.y + wrapf(yaw - j.rotation.y, -PI, PI), dur)
	tw.tween_property(j.camera, "rotation:x", pitch, dur)
	await tw.finished
	j._pitch = pitch


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout
