class_name CloseUp
extends Control
## Base das telas "de perto" (montagem do lanche, preparo dos pratos). A câmera desce até a estação e o
## mundo continua à vista. O ingrediente escolhido aparece no soltador, deslizando de um lado pro outro
## por cima do ponto de montagem; o jogador solta na hora certa e ele cai, amassa e fica onde caiu
## (inspiração: Papa's Burgeria To Go, onde arrastar com o dedo tampava o lanche). Quanto mais no meio,
## mais caprichado. Subclasses: TelaMontagem (bancada) e TelaPreparo (pratos das cozinhas).

const PERFEITO := 0.012  # desvio (m) até onde é "Perfeito!"
const BOM := 0.03
const TEMPO_CAMERA := 0.35

var loja: Loja
var estacao: Node3D
var foco := Vector3.ZERO  # no espaço da estação: onde as coisas caem
var distancia_camera := Vector2(0.62, 0.5)  # (altura, recuo pra frente) da câmera em relação ao ponto olhado
var olhar = null  # Vector3 (espaço da estação) pra onde a câmera olha; null = o foco
var amplitude := 0.06  # quanto o soltador anda pra cada lado (m)
var velocidade := 2.6  # rad/s
var eixo := Vector3.RIGHT  # direção do vaivém (espaço da estação)
var altura_queda := 0.13  # quanto acima do topo a carga fica balançando
var cam: Camera3D

var barra: HBoxContainer  # caixinhas de ingrediente (embaixo)
var ticket: Label
var dica: Label
var bt_soltar: Button
var lateral: VBoxContainer  # botões da esquerda (lixo, sair...)

var _cam_jogador: Camera3D
var _soltador: Node3D
var _carga: Node3D
var _carga_id := ""
var _ao_cair: Callable
var _t := 0.0
var _caindo := false
var _fechando := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Tema.criar()
	# toque em qualquer lugar fora dos botões = soltar
	var area := Control.new()
	area.name = "AreaToque"
	area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	area.mouse_filter = Control.MOUSE_FILTER_STOP
	area.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) \
				or (ev is InputEventScreenTouch and ev.pressed):
			soltar())
	add_child(area)
	_montar_ui()
	if loja != null and loja.hud != null:
		loja.hud.visible = false  # o ticket e as caixinhas tomam a tela
	_soltador = Node3D.new()
	_soltador.name = "Soltador"
	estacao.add_child(_soltador)
	_entrar_camera()
	montar()


## Sobrescrever: botões, ingredientes, textos.
func montar() -> void:
	pass


## Sobrescrever: altura (no espaço da estação) do topo do que já está montado.
func altura_topo() -> float:
	return foco.y


# --- Câmera ------------------------------------------------------------------------------------

func _entrar_camera() -> void:
	_cam_jogador = get_viewport().get_camera_3d()
	cam = Camera3D.new()
	cam.name = "CameraDePerto"
	cam.fov = 52.0
	cam.near = 0.02
	estacao.add_child(cam)
	var centro: Vector3 = foco if olhar == null else olhar
	var alvo_g := estacao.to_global(centro)
	var olho_g := estacao.to_global(centro + Vector3(0, distancia_camera.x, distancia_camera.y))
	var destino := Transform3D(Basis(), olho_g).looking_at(alvo_g, Vector3.UP)
	if _cam_jogador != null:
		cam.global_transform = _cam_jogador.global_transform
	else:
		cam.global_transform = destino
	cam.current = true
	var tw := create_tween()
	tw.tween_property(cam, "global_transform", destino, TEMPO_CAMERA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Volta a câmera pro jogador e fecha a tela.
func fechar() -> void:
	if _fechando:
		return
	_fechando = true
	if cam != null and is_instance_valid(cam) and _cam_jogador != null and is_instance_valid(_cam_jogador) and is_inside_tree():
		var tw := create_tween()
		tw.tween_property(cam, "global_transform", _cam_jogador.global_transform, TEMPO_CAMERA * 0.8).set_trans(Tween.TRANS_SINE)
		await tw.finished
	if loja != null and is_instance_valid(loja):
		loja.fechar_tela()


func _exit_tree() -> void:
	if loja != null and is_instance_valid(loja) and loja.hud != null:
		loja.hud.visible = true
	if _cam_jogador != null and is_instance_valid(_cam_jogador):
		_cam_jogador.current = true
	if cam != null and is_instance_valid(cam):
		cam.queue_free()
	if _soltador != null and is_instance_valid(_soltador):
		_soltador.queue_free()


# --- Soltador ----------------------------------------------------------------------------------

## Põe `visual` balançando por cima; ao cair, chama ao_cair(desvio: Vector2) com onde caiu (x, z).
func carregar(visual: Node3D, id: String, ao_cair: Callable) -> void:
	if _caindo:
		visual.free()
		return
	descarregar()
	_carga = visual
	_carga_id = id
	_ao_cair = ao_cair
	_soltador.add_child(_carga)
	_t = randf_range(0.0, TAU)
	_carga.scale = Vector3.ONE * 0.3
	create_tween().tween_property(_carga, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_posicionar_soltador()


func descarregar() -> void:
	if _carga != null and is_instance_valid(_carga):
		_carga.queue_free()
	_carga = null
	_carga_id = ""


func carregado() -> String:
	return _carga_id


func caindo() -> bool:
	return _caindo


func _process(delta: float) -> void:
	if _carga != null and not _caindo:
		_t += delta * velocidade
		_posicionar_soltador()
	if bt_soltar != null:
		bt_soltar.disabled = _carga == null or _caindo
	atualizar(delta)


## Sobrescrever: atualizar textos e botões a cada quadro.
func atualizar(_delta: float) -> void:
	pass


func _posicionar_soltador() -> void:
	_soltador.position = foco + eixo * amplitude * sin(_t) + Vector3(0, altura_topo() - foco.y + altura_queda, 0)


## Solta o que está balançando: cai em linha reta, amassa e conta o capricho.
func soltar() -> void:
	if _carga == null or _caindo:
		return
	_caindo = true
	_posicionar_soltador()
	var desvio3 := _soltador.position - foco
	var desvio := Vector2(desvio3.x, desvio3.z)
	var chao := altura_topo()
	var tw := create_tween()
	tw.tween_property(_soltador, "position:y", chao + 0.002, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if not is_inside_tree():
		return
	var cb := _ao_cair
	descarregar()
	_caindo = false
	Visuais.tocar("repor")
	_elogio(desvio, chao)
	if cb.is_valid():
		cb.call(desvio)


## "Perfeito!", "Boa!" ou "Torto!" subindo de onde caiu.
func _elogio(desvio: Vector2, chao: float) -> void:
	var r := Label3D.new()
	var d := desvio.length()
	r.text = Dados.t("perto_perfeito") if d <= PERFEITO else (Dados.t("perto_bom") if d <= BOM else Dados.t("perto_torto"))
	r.modulate = Tema.SUCESSO if d <= PERFEITO else (Color("#E8B23A") if d <= BOM else Tema.ALERTA)
	r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	r.no_depth_test = true
	r.pixel_size = 0.0009
	r.font_size = 40
	r.outline_size = 10
	r.position = foco + Vector3(desvio.x, chao - foco.y + 0.06, desvio.y)
	estacao.add_child(r)
	var tw := r.create_tween()
	tw.set_parallel(true)
	tw.tween_property(r, "position:y", r.position.y + 0.09, 0.7)
	tw.tween_property(r, "modulate:a", 0.0, 0.7).set_delay(0.25)
	tw.set_parallel(false)
	tw.tween_callback(r.queue_free)


# --- Interface ---------------------------------------------------------------------------------

func _montar_ui() -> void:
	var topo := PanelContainer.new()
	topo.position = Vector2(16, 16)
	topo.custom_minimum_size = Vector2(380, 0)
	add_child(topo)
	ticket = Tema.rotulo("", 20)
	ticket.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ticket.custom_minimum_size.x = 360
	topo.add_child(ticket)
	dica = Tema.rotulo("", 20, Tema.TEXTO_CLARO)
	dica.add_theme_color_override("font_outline_color", Tema.TEXTO)
	dica.add_theme_constant_override("outline_size", 8)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	dica.offset_left = 420
	dica.offset_right = -20
	dica.offset_top = 24
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dica)
	# caixinhas embaixo, no meio
	var base := PanelContainer.new()
	base.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	base.grow_horizontal = Control.GROW_DIRECTION_BOTH
	base.grow_vertical = Control.GROW_DIRECTION_BEGIN
	base.position.y -= 12
	add_child(base)
	barra = HBoxContainer.new()
	barra.add_theme_constant_override("separation", 8)
	base.add_child(barra)
	# soltar: botão grande à direita (o polegar direito no celular)
	bt_soltar = Tema.botao(Dados.t("perto_soltar"), soltar, Vector2(170, 150))
	bt_soltar.name = "Soltar"
	bt_soltar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	bt_soltar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bt_soltar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bt_soltar.position -= Vector2(20, 130)
	Tema.pintar_botao(bt_soltar, Tema.DESTAQUE)
	bt_soltar.add_theme_color_override("font_color", Tema.TEXTO_CLARO)
	bt_soltar.add_theme_font_size_override("font_size", 30)
	add_child(bt_soltar)
	lateral = VBoxContainer.new()
	lateral.add_theme_constant_override("separation", 8)
	lateral.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	lateral.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lateral.position += Vector2(16, -140)
	add_child(lateral)


## Caixinha de ingrediente: ícone + nome (+ quantidade).
func caixinha(id: String, texto: String, ao_apertar: Callable, cor := Color(0, 0, 0, 0)) -> Button:
	var b := Tema.botao(texto, ao_apertar, Vector2(104, 96))
	b.name = "Caixa_" + id
	b.add_theme_font_size_override("font_size", 15)
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = true
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var icone := Visuais.icone(id)
	if icone != null:
		b.icon = icone
	if cor.a > 0.0:
		Tema.pintar_botao(b, cor)
	barra.add_child(b)
	return b


func limpar_barra() -> void:
	for filho in barra.get_children():
		barra.remove_child(filho)
		filho.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()
	elif event.is_action_pressed("interagir_tecla"):
		get_viewport().set_input_as_handled()
		soltar()
