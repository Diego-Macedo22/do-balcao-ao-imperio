extends Node
## Vídeo curto das novidades, em trechos com título (Movie Maker do Godot):
## godot --rendering-method gl_compatibility --write-movie <saida.avi> --fixed-fps 30 res://tests/video_novidades.tscn

var loja: Loja
var _titulo: Label
var _cam: Camera3D


func _ready() -> void:
	Jogo.caminho_save = "user://save_video.json"
	Jogo.controles_toque = 0
	_criar_titulo()
	await _trecho_visao_geral()
	await _trecho_elenco()
	await _trecho_desvio()
	await _trecho_gameplay()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


# --- trechos --------------------------------------------------------------------

func _trecho_visao_geral() -> void:
	_nova_loja()
	_mostrar_titulo("Móveis novos da Marin (estilo Overcooked)")
	loja.abrir_loja()
	loja._proximo_cliente = 0.2
	_camera()
	var t := 0.0
	while t < 6.0:
		var ang := 0.6 + t * 0.12
		_cam.global_position = Vector3(sin(ang) * 11.0, 7.0, cos(ang) * 11.0 + 1.0)
		_cam.look_at(Vector3(-0.8, 0.6, 0.5))
		if loja.clientes.size() < 3 and loja._proximo_cliente > 1.0:
			loja._proximo_cliente = 1.0
		await get_tree().process_frame
		t += get_process_delta_time()
	# de perto: balcão com vitrine e fogão
	_cam.global_position = Vector3(-1.2, 1.5, 3.2)
	_cam.look_at(Vector3(-2.2, 0.8, -0.8))
	await _esperar(2.5)


func _trecho_elenco() -> void:
	_nova_loja()
	_mostrar_titulo("Elenco chibi com animações")
	_camera()
	var ids := ["cliente_normal", "cliente_normal_2", "cliente_normal_3", "cliente_apressado",
		"cliente_exigente", "funcionario_cozinheiro", "seguranca", "vilao"]
	var modelos: Array[Node3D] = []
	for i in ids.size():
		var m := Visuais.modelo("personagem", ids[i], "", Vector3(0.6, 1.6, 0.6))
		loja.add_child(m)
		m.position = Vector3(-3.5 + i * 1.0, 0, 1.6)
		m.rotation.y = 0.0
		modelos.append(m)
	_cam.global_position = Vector3(0, 1.3, 5.6)
	_cam.look_at(Vector3(0, 0.8, 1.6))
	var ciclo := ["feliz", "bravo", "andando", "pegando"]
	for rodada in 3:
		for i in modelos.size():
			Visuais.animar(modelos[i], ciclo[(i + rodada) % ciclo.size()], "parado")
		await _esperar(1.6)


func _trecho_desvio() -> void:
	_nova_loja()
	_mostrar_titulo("Clientes desviam dos móveis (base do sandbox)")
	# duas mesas no caminho entre a porta e o balcão
	for pos in [[-1.6, 0, 4.0], [-0.4, 0, 2.6]]:
		loja.layout["pecas"].append({"id": "mesa", "pos": pos})
		loja.colocar_peca(loja.layout["pecas"][-1])
	loja.reconstruir_navegacao()
	loja.abrir_loja()
	loja._proximo_cliente = 0.1
	_camera()
	_cam.global_position = Vector3(1.5, 10.5, 6.5)
	_cam.look_at(Vector3(-1.0, 0, 2.8))
	Engine.time_scale = 1.6
	var t := 0.0
	while t < 9.0:
		if loja._proximo_cliente > 1.6:
			loja._proximo_cliente = 1.6
		await get_tree().process_frame
		t += get_process_delta_time()
	Engine.time_scale = 1.0


func _trecho_gameplay() -> void:
	_nova_loja()
	_mostrar_titulo("Gameplay: anotar, fritar, montar, entregar, cobrar")
	loja.ui.visible = true
	var j := loja.jogador
	_pos(j, Vector3(-2.0, 0.05, -1.0), PI + 0.3, -0.1)
	loja.abrir_loja()
	loja._proximo_cliente = 0.1
	Engine.time_scale = 2.0  # corte: a entrada do cliente passa rápido
	var c: Cliente = null
	var t := 0.0
	while c == null and t < 20.0:
		c = loja.cliente_aguardando_anotacao()
		await _esperar(0.1)
		t += 0.1
	Engine.time_scale = 1.0
	if c == null:
		return
	await _ir(j, Vector3(-3.1, 0.05, -1.0), PI, -0.15, 0.7)
	await _esperar(1.3)
	c.interagir(j)
	await _esperar(0.7)
	await _ir(j, Vector3(-2.6, 0.05, -1.25), 0.0, -0.6, 0.8)
	var ch := loja.chapa
	var ingredientes: Array = c.pedido.esperado(Dados.ramo(Jogo.ramo))
	if ingredientes.has("carne"):
		ch.colocar_carne()
		await _esperar(1.0)
		ch.tempo_carne = 6.0
	for ing in ingredientes:
		if ing == "carne":
			ch.tirar_carne()
		else:
			ch.adicionar(ing)
		await _esperar(0.35)
	loja.abrir_montagem(ch)
	await _esperar(1.4)
	j.segurar(ch.embrulhar())
	loja.fechar_tela()
	await _ir(j, Vector3(-3.1, 0.05, -1.0), PI, -0.15, 0.8)
	c.interagir(j)
	await _esperar(1.8)
	await _ir(j, Vector3(0.3, 0.05, -1.1), PI + 0.42, -0.12, 0.9)
	t = 0.0
	Engine.time_scale = 2.0
	while loja.cliente_no_caixa() != c and t < 6.0:
		await _esperar(0.1)
		t += 0.1
	Engine.time_scale = 1.0
	await _esperar(0.3)
	loja.caixa.interagir(j)
	await _esperar(2.2)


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
