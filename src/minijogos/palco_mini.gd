class_name PalcoMini
extends Control
## O palco de um MiniJogo: leva a câmera até ele, junta mouse, dedo, teclado e controle num ponteiro só e mostra o
## cartão da etapa (título, dica, barra) no alto e o botão de terminar embaixo. Vive dentro da tela da bancada.

signal acabou(nota: String)

const VEL_CURSOR := 0.42  # m/s do cursor no teclado
const LARGURA := 520.0

var tela: TelaBase
var ui: Dictionary
var mini: MiniJogo
var _cam: Camera3D
var _cam_antiga: Camera3D
var volta: Camera3D  # câmera pra onde sair (null = a que estava valendo)
var _cartao: PanelContainer
var _titulo: Label
var _dica: Label
var _barra: ProgressBar
var _verde: ColorRect
var _bt: Button
var _cursor: MeshInstance3D
var _mouse := Vector2.ZERO
var _por_mouse := true
var _tecla_presa := false
var _saindo := false
var _fantasma: MaoFantasma


func iniciar(p_tela: TelaBase, p_ui: Dictionary, movel: Node3D, p_mini: MiniJogo) -> void:
	tela = p_tela
	ui = p_ui
	mini = p_mini
	name = "PalcoMini"
	mini.movel = movel
	movel.add_child(mini)
	tela.add_child(self)
	add_to_group("palco_mini")
	Eventos.avisos_visiveis.emit(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_montar_cartao()
	_montar_camera(movel)
	mini.acabou.connect(func(nota):
		if is_instance_valid(_fantasma):
			_fantasma.aprendeu()
		acabou.emit(nota))
	_cursor = MiniJogo.anel(0.014, 0.004, Color("#FFD23F"), 10)
	_cursor.visible = false
	mini.add_child(_cursor)
	_mouse = get_viewport().get_mouse_position()
	mini.ponta = Vector3(0, mini.plano(), 0) + Vector3(mini.limites().get_center().x, 0, mini.limites().get_center().y)
	mini.comecar()
	_fantasma = MaoFantasma.new()
	_fantasma.palco = self
	add_child(_fantasma)


func _montar_camera(movel: Node3D) -> void:
	_cam_antiga = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	movel.add_child(_cam)
	var v := mini.vista()
	if _cam_antiga != null:
		_cam.global_transform = _cam_antiga.global_transform
		_cam.fov = _cam_antiga.fov
		_cam.h_offset = _cam_antiga.h_offset
	_cam.current = true
	_cam_antiga = volta if is_instance_valid(volta) else de_verdade(_cam_antiga)
	_cam.set_meta("volta", _cam_antiga)
	var alvo := Transform3D(Basis(), v[0]).looking_at(v[1], Vector3.UP)
	var tw := _cam.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cam, "transform", alvo, 0.4)
	# fov e desvio: _desviar_da_receita


## A câmera pra onde se volta. Fechou uma bancada e abriu outra na hora: a que vale ainda é a de saída do palco
## anterior, que some daqui a pouco; a boa é a que estava antes dela.
static func de_verdade(cam: Camera3D) -> Camera3D:
	while cam != null and cam.has_meta("volta") and is_instance_valid(cam.get_meta("volta")):
		cam = cam.get_meta("volta")
	return cam


func _montar_cartao() -> void:
	_cartao = PanelContainer.new()
	_cartao.add_theme_stylebox_override("panel", Tema.cartao())
	_cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao.custom_minimum_size.x = LARGURA
	add_child(_cartao)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_cartao.add_child(v)
	_titulo = Tema.titulo("", 26)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_titulo)
	_dica = Tema.rotulo("", 19)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.custom_minimum_size.x = LARGURA - 30.0
	v.add_child(_dica)
	_barra = PainelReceita.barra(16)
	_barra.modulate = Color.WHITE
	v.add_child(_barra)
	_verde = ColorRect.new()  # o trecho bom da barra
	_verde.color = Color(Mira.COR_PERFEITO, 0.55)
	_verde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_child(_verde)
	_bt = LayoutBancada.acao("", _confirmar, Tema.SUCESSO.darkened(0.15), null, "certo")
	_bt.focus_mode = Control.FOCUS_NONE
	add_child(_bt)


func _confirmar() -> void:
	if not _saindo and mini.pode_confirmar():
		mini.confirmar()


## O toque caiu no botão do palco (ou nos cartões da tela)?
func sobre_ui(pos: Vector2) -> bool:
	return (_bt.visible and _bt.get_global_rect().has_point(pos)) or LayoutBancada.sobre_ui(tela, ui, pos)


## A tela passa os eventos pra cá. true = o palco usou.
func entrada(event: InputEvent) -> bool:
	if _saindo or mini == null:
		return false
	if event is InputEventMouseMotion:
		_mouse = event.position
		if event.relative.length() > 0.5 or event.button_mask != 0:
			_por_mouse = true
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and sobre_ui(event.position):
			return false
		_mouse = event.position
		_por_mouse = true
		_seguir_mouse()
		if event.pressed:
			_apertar()
		else:
			_soltar()
		return event.pressed
	if event.is_action("interagir_tecla") and not event.is_echo():
		_por_mouse = false
		if mini.arrasta:
			if event.is_pressed():
				if mini.apertado:
					_soltar()
				else:
					_apertar()
		elif event.is_pressed():
			_apertar()
		else:
			_soltar()
		return true
	if event.is_action_pressed("confirmar") and _bt.visible and not _bt.disabled:
		_confirmar()
		return true
	return false


func _apertar() -> void:
	if not mini.apertado and not mini.terminou:
		mini.apertado = true
		mini.apertar()


func _soltar() -> void:
	if mini.apertado:
		mini.apertado = false
		if not mini.terminou:
			mini.soltar()


func _seguir_mouse() -> void:
	var m := _mouse
	if Jogo.usar_toque() and mini.apertado:
		m.y -= mini.acima_do_dedo()
	var p = Plane(Vector3.UP, mini.to_global(Vector3(0, mini.plano(), 0)).y).intersects_ray(
		_cam.project_ray_origin(m), _cam.project_ray_normal(m))
	if p != null:
		mini.ponta = mini.to_local(p)


func _process(delta: float) -> void:
	if _saindo or mini == null or not is_instance_valid(mini):
		return
	var v := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
	if v.length() > 0.15:
		_por_mouse = false
	mini.por_tecla = not _por_mouse
	if _por_mouse:
		_seguir_mouse()
	elif not mini.terminou and not mini.teclas(v, delta):
		var l := mini.limites()
		mini.ponta.x = clampf(mini.ponta.x + v.x * VEL_CURSOR * delta, l.position.x, l.end.x)
		mini.ponta.z = clampf(mini.ponta.z + v.y * VEL_CURSOR * delta, l.position.y, l.end.y)
		mini.ponta.y = mini.plano()
	_cursor.visible = not _por_mouse
	_cursor.position = mini.ponta + Vector3(0, 0.004, 0)
	_desviar_da_receita(delta)
	_gente_t -= delta
	if _gente_t <= 0.0:
		_gente_t = 0.2
		_tirar_gente_da_frente()
	mini.andar(delta)
	_atualizar_cartao()


const NA_FRENTE := 1.05  # m da câmera: chapéu de colega tapava a bancada
var _gente_t := 0.0
var _escondidos: Array = []


## Colega ou freguês parado entre a câmera e a bancada some enquanto estiver ali.
func _tirar_gente_da_frente() -> void:
	if tela.loja == null or not is_instance_valid(tela.loja):
		return
	var c := _cam.global_position
	var vida: Variant = tela.loja.get("vida")
	if vida != null and is_instance_valid(vida):  # quem passa na calçada também
		vida.sem_gente = [Vector2(c.x, c.z), Vector2(mini.global_position.x, mini.global_position.z)] as Array[Vector2]
	for n in tela.loja.funcionarios_nos + tela.loja.clientes:  # sem tipo: pode ter um que já foi embora
		if is_instance_valid(n) and n.is_inside_tree():
			var perto := Vector2(n.global_position.x - c.x, n.global_position.z - c.z).length() < NA_FRENTE and absf(n.global_position.y - c.y) < 2.5
			if perto and n.visible:
				n.visible = false
				_escondidos.append(n)
			elif not perto and n in _escondidos:
				n.visible = true
				_escondidos.erase(n)


func _devolver_gente() -> void:
	var vida: Variant = tela.loja.get("vida") if is_instance_valid(tela) and tela.get("loja") != null and is_instance_valid(tela.loja) else null
	if vida != null and is_instance_valid(vida):
		vida.sem_gente = [] as Array[Vector2]
	for n in _escondidos:
		if is_instance_valid(n):
			n.visible = true
	_escondidos.clear()


## A receita fica à esquerda e a dica em cima: a imagem anda pro meio do espaço que sobra, e abre
## o quanto precisar pra caber tudo que se pega (tela estreita, tablet).
func _desviar_da_receita(delta: float) -> void:
	var area := get_viewport_rect().size
	var v := mini.vista()
	var meia := tan(deg_to_rad(float(v[2])) / 2.0)
	var alto := 2.0 * (v[0] as Vector3).distance_to(v[1]) * meia
	var esq := 0.0
	var aba: Control = ui.get("aba")
	if aba != null and aba.visible:
		esq = aba.get_global_rect().end.x
	var livre := alto * (area.x - esq) / area.y
	var abre := maxf(1.0, mini.largura() / livre)
	alto *= abre
	var f := 1.0 - exp(-10.0 * delta)
	_cam.fov = lerpf(_cam.fov, rad_to_deg(2.0 * atan(meia * abre)), f)
	_cam.h_offset = lerpf(_cam.h_offset, -alto * (area.x / area.y) * (esq / area.x) * 0.5, f)
	_cam.v_offset = lerpf(_cam.v_offset, alto * (_cartao.size.y / area.y) * 0.5, f)


func _atualizar_cartao() -> void:
	_titulo.text = mini.titulo()
	_dica.text = mini.dica()
	var p := mini.progresso()
	_barra.visible = p >= 0.0
	_barra.value = p
	var f := mini.faixa_boa()
	_verde.visible = f != Vector2.ZERO
	_verde.position = Vector2(_barra.size.x * f.x, 0)
	_verde.size = Vector2(_barra.size.x * (f.y - f.x), _barra.size.y)
	Tema.justo(_cartao)
	var area := get_viewport_rect().size
	# entre a barra do dinheiro e o ✕
	_cartao.position = Vector2(clampf((area.x - _cartao.size.x) / 2.0, 412.0, maxf(area.x - _cartao.size.x - 112.0, 0.0)), 12.0)
	var t := mini.texto_confirmar()
	_bt.visible = t != ""
	_bt.text = t
	_bt.disabled = not mini.pode_confirmar()
	_bt.size = _bt.get_combined_minimum_size()
	_bt.position = Vector2(area.x - _bt.size.x - 16.0, area.y - _bt.size.y - 16.0)


func _devolver_avisos() -> void:
	remove_from_group("palco_mini")
	if get_tree().get_nodes_in_group("palco_mini").is_empty():
		Eventos.avisos_visiveis.emit(true)


## Câmera volta e o minijogo some.
func sair() -> void:
	if _saindo:
		return
	_saindo = true
	_devolver_avisos()
	_devolver_gente()
	if is_instance_valid(mini):
		mini.largar()
		mini.queue_free()
	visible = false
	if _cam != null and is_instance_valid(_cam):
		var antiga := _cam_antiga
		var cam := _cam
		if not cam.current:  # outro palco já assumiu
			cam.queue_free()
		elif antiga != null and is_instance_valid(antiga):
			var tw := cam.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(cam, "global_transform", antiga.global_transform, 0.3)
			tw.tween_property(cam, "fov", antiga.fov, 0.3)
			tw.tween_property(cam, "h_offset", antiga.h_offset, 0.3)  # a bancada também desvia da receita
			tw.tween_property(cam, "v_offset", antiga.v_offset, 0.3)
			tw.chain().tween_callback(func():
				if is_instance_valid(antiga) and cam.current:
					antiga.current = true
				cam.queue_free())
		else:
			cam.queue_free()
	queue_free()


func _exit_tree() -> void:
	_devolver_gente()
	if not _saindo and is_instance_valid(mini):
		_saindo = true
		_devolver_avisos()
		mini.largar()
		mini.queue_free()
		if is_instance_valid(_cam_antiga) and is_instance_valid(_cam) and _cam.current:  # outro palco pode já ter assumido
			_cam_antiga.current = true
		if is_instance_valid(_cam):
			_cam.queue_free()
