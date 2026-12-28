extends "res://tests/video_sandbox.gd"
## Trailer simples (pra pegar a vibe do jogo): fachada, loja cheia com a equipe, chapa, zelador, home run,
## caminhão de entrega e a fachada no pôr do sol. Os trechos de espera (loja enchendo, zelador andando) são
## gravados mas marcados: o log imprime "TRECHO ini fim" (em quadros) só do que entra no vídeo.
## godot --rendering-method gl_compatibility --write-movie <saida.avi> --fixed-fps 30 res://tests/video_trailer.tscn

var _quadro := 0
var _ini := -1
var _letreiro: Label
var _sub: Label


func _process(_d: float) -> void:
	_quadro += 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Jogo.caminho_save = "user://save_video.json"
	Jogo.controles_toque = 0
	_criar_letreiro()
	await _abertura()
	await _loja_cheia()
	await _home_run()
	await _entrega()
	await _final()
	_letreiro.get_parent().visible = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


# --- trechos --------------------------------------------------------------------

func _abertura() -> void:
	_nova_loja()
	loja.tempo_dia = _tempo_da_hora(9.0)
	_camera()
	_cam.fov = 50
	var pe := loja.porta_entrada
	_gravar()
	_letreiro_mostrar("DO BALCÃO AO IMPÉRIO", "")
	var t := 0.0
	while t < 6.0:
		var k := t / 6.0
		_cam.global_position = pe + Vector3(lerpf(-6.0, 3.0, k), lerpf(3.2, 2.0, k), lerpf(11.0, 8.0, k))
		_cam.look_at(pe + Vector3(0, 1.4, -2.5))
		await get_tree().process_frame
		t += get_process_delta_time()
	_letreiro_some()
	await _esperar(0.4)
	_parar()


func _loja_cheia() -> void:
	_nova_loja()
	Jogo.nivel = 4
	for fid in ["cozinheiro", "atendente", "garcom", "zelador"]:
		var cand := Jogo.gerar_candidato(RandomNumberGenerator.new(), fid)
		Jogo.contratar(cand)
	loja.abrir_loja()
	loja._proximo_cliente = 0.1
	loja.tempo_dia = _tempo_da_hora(12.0)
	_camera()
	_cam.fov = 55
	# a loja enche (fora do vídeo)
	_cam.global_position = Vector3(0, 30, 0)
	Engine.time_scale = 4.0
	var t := 0.0
	while t < 40.0 and loja.clientes.size() < 4:
		if loja._proximo_cliente > 1.5:
			loja._proximo_cliente = 1.5
		await _esperar(0.25)
		t += 0.25
	await _esperar(3.0)
	Engine.time_scale = 1.0
	# visão geral girando devagar
	_gravar()
	_letreiro_mostrar("", "Abra a sua lanchonete")
	t = 0.0
	while t < 7.0:
		var ang := 0.5 + t * 0.07
		_cam.global_position = Vector3(sin(ang) * 9.5, 6.0, cos(ang) * 9.5 + 1.5)
		_cam.look_at(Vector3(-0.8, 0.4, 0.5))
		_manter_clientes()
		await get_tree().process_frame
		t += get_process_delta_time()
	_letreiro_some()
	# cozinha: cozinheiro na chapa
	var ch := loja.chapa.global_position
	var fora := loja.frente_balcao
	_cam.global_position = ch + Vector3(2.5, 2.2, 2.5)  # a cozinha fica no canto: de dentro da loja, em diagonal
	_cam.look_at(ch + Vector3(0, 0.5, 0))
	_letreiro_mostrar("", "Contrate uma equipe")
	await _rodar(5.0)
	_letreiro_some()
	# balcão: atendente anotando, garçom com a bandeja
	var pp := loja.ponto_pedido
	_cam.global_position = pp + fora * 3.4 + Vector3(-2.0, 1.6, 0)
	_cam.look_at(pp + Vector3(0, 0.8, 0) - fora * 0.6)
	await _rodar(5.0)
	_parar()
	# mancha no chão: o zelador vem (fora do vídeo) e esfrega com a placa do lado
	var z: Ajudante = null
	for f in loja.funcionarios_nos:
		if f is Ajudante and (f as Ajudante).funcao() == "zelador":
			z = f
	var mancha := Sujeira.new()
	loja.add_child(mancha)
	mancha.preparar(loja, "mancha")
	mancha.position = pp + fora * 2.4 + Vector3(1.6, 0, 0)
	loja.sujeiras.append(mancha)
	Engine.time_scale = 3.0
	t = 0.0
	while t < 30.0 and z != null and z.estado != "esfregando":
		await _esperar(0.1)
		t += 0.1
	Engine.time_scale = 1.0
	if z != null:
		var alvo := mancha.global_position
		var frente := ((alvo - z.global_position) * Vector3(1, 0, 1)).normalized()
		var perp := frente.cross(Vector3.UP)
		_cam.global_position = z.global_position.lerp(alvo, 0.5) - perp * 2.4 - frente * 0.4 + Vector3(0, 1.3, 0)
		_cam.look_at(z.global_position.lerp(alvo, 0.5) + Vector3(0, 0.45, 0))
	_gravar()
	_letreiro_mostrar("", "Mantenha tudo brilhando")
	await _rodar(3.6)
	_letreiro_some()
	_parar()


func _home_run() -> void:
	_nova_loja()
	loja.ui.visible = true
	loja.tempo_dia = _tempo_da_hora(14.0)
	Jogo.nivel = 5
	Jogo.dinheiro = 5000.0
	Jogo.desbloquear("equipamento", "taco_beisebol")
	await _esperar(0.1)
	var j := loja.jogador
	loja.suporte_vassoura._ganchos["taco_beisebol"].interagir(j)
	loja.abrir_loja()
	loja._proximo_cliente = 999.0
	_pos(j, Vector3(0.5, 0.05, 3.2), PI * 0.5, -0.22)
	await _esperar(0.5)
	var frente := -j.global_transform.basis.z
	frente.y = 0
	var s := Sujeira.new()
	loja.add_child(s)
	s.preparar(loja)
	s.global_position = j.global_position * Vector3(1, 0, 1) + frente.normalized() * 1.7
	loja.sujeiras.append(s)
	_gravar()
	_letreiro_mostrar("", "Do seu jeito")
	await _esperar(1.3)
	s.interagir(j)
	await _esperar(2.6)
	_letreiro_some()
	await _esperar(0.3)
	_parar()


func _entrega() -> void:
	_nova_loja()
	loja.tempo_dia = _tempo_da_hora(15.5)
	Jogo.dinheiro = 400.0
	loja.entregas.encomendar("mesa")
	loja.entregas.a_caminho[0]["t"] = 1.2
	_camera()
	_cam.fov = 60
	_cam.global_position = Vector3(6.5, 1.7, 8.0)
	_cam.look_at(Vector3(-1.5, 0.7, 11.5))
	_gravar()
	_letreiro_mostrar("", "Encomendas chegando... do jeito delas")
	var t := 0.0
	var lento := false
	while t < 8.0:
		var cam_alvo := Vector3(-1.5, 0.7, 11.5)
		if not loja.entregas.caminhoes.is_empty():
			var x: float = -loja.entregas.caminhoes[0]["no"].position.x  # ele vem da direita
			lento = x > Entregas.X_ARREMESSO - 0.6 and x < Entregas.X_ARREMESSO + 4.0
		if not loja.entregas.caixas.is_empty():
			cam_alvo = loja.entregas.caixas[0].global_position
		Engine.time_scale = 0.4 if lento else 1.0
		var olhar := -_cam.global_transform.basis.z
		var desejado := (cam_alvo - _cam.global_position).normalized()
		_cam.look_at(_cam.global_position + olhar.lerp(desejado, 0.06))
		if t > 2.5:
			_letreiro_some()
		await get_tree().process_frame
		t += get_process_delta_time() / maxf(Engine.time_scale, 0.01)
	Engine.time_scale = 1.0
	_parar()


func _final() -> void:
	_nova_loja()
	loja.tempo_dia = _tempo_da_hora(18.4)
	_camera()
	_cam.fov = 50
	var pe := loja.porta_entrada
	_gravar()
	var t := 0.0
	while t < 7.0:
		var k := t / 7.0
		_cam.global_position = pe + Vector3(lerpf(1.5, -1.0, k), lerpf(1.8, 3.6, k), lerpf(6.0, 13.0, k))
		_cam.look_at(pe + Vector3(0, 1.6, -2.0))
		if t > 1.5 and _letreiro.modulate.a == 0.0:
			_letreiro_mostrar("DO BALCÃO AO IMPÉRIO", "em breve")
		await get_tree().process_frame
		t += get_process_delta_time()
	_parar()


# --- ajudantes -----------------------------------------------------------------

func _tempo_da_hora(h: float) -> float:
	var abre := float(Dados.cfg("hora_abre", 8))
	var fecha := float(Dados.cfg("hora_fecha", 20))
	return (h - abre) / (fecha - abre) * float(Dados.cfg("duracao_dia_segundos", 240))


func _manter_clientes() -> void:
	if loja._proximo_cliente > 2.0:
		loja._proximo_cliente = 2.0


func _rodar(s: float) -> void:
	var t := 0.0
	while t < s:
		_manter_clientes()
		await get_tree().process_frame
		t += get_process_delta_time()


func _gravar() -> void:
	_ini = _quadro


func _parar() -> void:
	if _ini >= 0:
		print("TRECHO %d %d" % [_ini, _quadro])
	_ini = -1


func _criar_letreiro() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 50
	add_child(camada)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(caixa)
	_letreiro = Label.new()
	_letreiro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letreiro.add_theme_font_override("font", Tema.fonte(true))
	_letreiro.add_theme_font_size_override("font_size", 78)
	_letreiro.add_theme_color_override("font_color", Color("#FFF1D6"))
	_letreiro.add_theme_color_override("font_outline_color", Color("#7A3B1E"))
	_letreiro.add_theme_constant_override("outline_size", 22)
	caixa.add_child(_letreiro)
	_sub = Label.new()
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.add_theme_font_override("font", Tema.fonte(true))
	_sub.add_theme_font_size_override("font_size", 40)
	_sub.add_theme_color_override("font_color", Color("#FFB340"))
	_sub.add_theme_color_override("font_outline_color", Color("#3B2416"))
	_sub.add_theme_constant_override("outline_size", 14)
	caixa.add_child(_sub)
	_letreiro.modulate.a = 0.0
	_sub.modulate.a = 0.0
	# o _titulo da classe-mãe (faixa de baixo) não aparece no trailer
	_titulo = Label.new()


func _letreiro_mostrar(titulo: String, sub: String) -> void:
	_letreiro.text = titulo
	_sub.text = sub
	_letreiro.visible = titulo != ""
	# legenda sozinha vai pra parte de baixo da tela
	var caixa := _letreiro.get_parent() as VBoxContainer
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER if titulo != "" else BoxContainer.ALIGNMENT_END
	caixa.offset_bottom = 0 if titulo != "" else -60
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_letreiro, "modulate:a", 1.0, 0.5)
	tw.tween_property(_sub, "modulate:a", 1.0, 0.5).set_delay(0.25 if titulo != "" else 0.0)


func _letreiro_some() -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_letreiro, "modulate:a", 0.0, 0.4)
	tw.tween_property(_sub, "modulate:a", 0.0, 0.4)
