class_name ModoObra
extends Node3D
## Modo construção visto de cima, no jeito do The Sims FreePlay (pedido do Diego): sem teto e com as
## paredes baixas, a loja vira uma maquete em cima de uma grade. Um dedo arrasta a vista (ou a peça
## escolhida), dois dedos fazem pinça (zoom) e giram; no PC, roda do mouse e botão direito.
## Ferramentas: Mover (escolhe, arrasta, gira, vende), Comprar, Parede (arrasta na grade), Cômodo
## (retângulo de paredes; liberado na 1ª missão), Apagar parede, Tinta (um lado da parede por vez:
## dá pra ter uma cor de cada lado) e Piso (pinta um retângulo do chão). Missões da Dona Neide liberam
## o resto (pátio, varanda, porão). Tudo vai pro layout e pro save na hora.

const PASSO := 0.25  # grade dos móveis (m)
const PASSO_PISO := 0.5
const ZOOM_MIN := 5.0
const ZOOM_MAX := 34.0
const BAIXA := 0.28  # altura das paredes baixas (fração)
const INCLINADA := 56.0  # graus: as duas vistas do botão de câmera
const DE_CIMA := 85.0

var loja: Loja
var cam: Camera3D
var alvo := Vector3.ZERO  # pra onde a câmera olha
var giro := 0.0
var inclinacao := deg_to_rad(INCLINADA)
var distancia := 17.0
var ferramenta := "mover"
var tinta := ""
var piso := ""
var andar := 0  # 0 térreo, 1 = 2º andar (laje)
var _teto_visto: Node3D = null
var _bt_andar: Button
var lado_todo := false  # tinta: a parede inteira (a fileira toda daquele lado)

var _toques := {}  # índice -> posição
var _arrastou := false
var _inicio_toque := Vector2.ZERO
var _sel: ObjetoLoja = null
var _sel_apoiados: Array = []
var _sel_xf_antes := Transform3D()
var _sel_xf_inicio := Transform3D()  # onde estava quando foi escolhida: o Cancelar volta pra cá
var _pegada: MeshInstance3D  # o quadrado no chão embaixo da peça escolhida
var _aviso_loja: Label
var _bt_confirmar: Button
var _sel_nova := false  # comprada agora: se cancelar, devolve o dinheiro
var _sel_ok := true
var _desloc := Vector3.ZERO
var _arrastando_peca := false
var _inicio_chao := Vector3.ZERO
var _previa: Node3D
var _grade: MeshInstance3D
var _escondidos: Array = []  # [nó, visível antes]
var _baixadas: Array = []  # [visual, escala y antes]

var _ui: CanvasLayer
var _barra: HBoxContainer
var _info: Label
var _painel: PanelContainer  # catálogo / paleta / missões, embaixo
var _acoes_sel: HBoxContainer
var _bt_cores: Button
var _bt_camera: Button
var _tw_camera: Tween
var _mat_ok: StandardMaterial3D
var _mat_ruim: StandardMaterial3D
var _mat_previa: StandardMaterial3D


static func cfg() -> Dictionary:
	return Dados.construcao.get("obra", {})


func abrir(p_loja: Loja) -> void:
	loja = p_loja
	name = "ModoObra"
	loja.add_child(self)
	loja.construcao.sem_jogador = true
	loja.jogador.bloqueado = true
	loja.hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_mat_ok = _material(Color(0.2, 0.55, 1.0, 0.4) if Acesso.cores else Color(0.4, 1.0, 0.5, 0.35))
	_mat_ruim = _material(Color(1.0, 0.45, 0.0, 0.45) if Acesso.cores else Color(1.0, 0.3, 0.3, 0.45))
	_mat_previa = _material(Color(1.0, 1.0, 1.0, 0.55) if Acesso.cores else Color(0.45, 0.85, 1.0, 0.5))
	cam = Camera3D.new()
	cam.fov = 50
	cam.far = 600
	add_child(cam)
	cam.current = true
	var r := loja.retangulo_lote()
	alvo = Vector3(r.get_center().x, 0, r.get_center().y + 1.1)
	distancia = clampf(maxf(r.size.x, r.size.y) * 1.6, ZOOM_MIN, ZOOM_MAX)
	_previa = Node3D.new()
	add_child(_previa)
	_cortar_maquete(true)
	_aplicar_andar()
	_montar_ui()
	_atualizar_camera()
	Visuais.tocar("pop_ui", -4.0)


func fechar() -> void:
	_soltar_selecao(true)
	andar = maxi(1, loja.andares())  # mostra tudo e devolve as colisões
	_aplicar_andar()
	_cortar_maquete(false)
	loja.construcao.sem_jogador = false
	loja.jogador.bloqueado = false
	loja.camera_jogo.retomar()
	loja.hud.visible = true
	loja.hud.mostrar_controles(true)
	loja.layout_mudou()
	_ui.queue_free()
	queue_free()
	loja.modo_obra = null


# --- Maquete: sem teto, paredes baixas -------------------------------------------------

func _cortar_maquete(ligar: bool) -> void:
	if not ligar:
		for e in _escondidos:
			if is_instance_valid(e[0]):
				e[0].visible = e[1]
		for b in _baixadas:
			if is_instance_valid(b[0]):
				b[0].scale.y = b[1]
				b[0].remove_meta("obra_baixa")
		_escondidos.clear()
		_baixadas.clear()
		return
	if loja.teto != null:
		_escondidos.append([loja.teto, loja.teto.visible])
		loja.teto.visible = false
	for o in loja.pecas:
		if not is_instance_valid(o) or o.visual == null:
			continue
		var cat := Dados.peca(o.id_peca)
		if float(cat.get("elevar", 0.0)) >= 1.9:  # luminária pendurada no teto
			_escondidos.append([o, o.visible])
			o.visible = false
		elif _eh_parede(o):
			_baixar(o)


func _baixar(o: ObjetoLoja) -> void:
	if o.visual == null or o.visual.has_meta("obra_baixa"):
		return
	o.visual.set_meta("obra_baixa", true)
	_baixadas.append([o.visual, o.visual.scale.y])
	o.visual.scale.y *= BAIXA


var _conferir := 0.0


## Repintar troca o visual da parede: de tempos em tempos abaixa as que voltaram inteiras.
func _process(delta: float) -> void:
	_conferir -= delta
	if _conferir > 0.0:
		return
	_conferir = 0.25
	_olhar_loja()
	if loja.teto != _teto_visto:
		_aplicar_andar()
	for o in loja.pecas:
		if is_instance_valid(o) and o.visual != null and not o.visual.has_meta("obra_baixa") and _eh_parede(o):
			_baixar(o)


static func _eh_parede(o: ObjetoLoja) -> bool:
	if o is Escada or o is Elevador:
		return false
	var cat := Dados.peca(o.id_peca)
	return o.id_peca in Loja.CASCA or o.id_peca == "parede_frente_verga" \
		or (str(cat.get("categoria", "")) == "construcao" and float((cat.get("tamanho", [0, 0, 0]) as Array)[1]) >= 2.0)


func _desenhar_grade() -> void:
	if _grade != null:
		_grade.queue_free()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var areas := [loja.retangulo_lote()]
	var y := altura() + 0.02
	if loja.tem_patio() and andar == 0:
		areas.append(loja.retangulo_patio())
	for a: Rect2 in areas:
		var x := a.position.x
		while x <= a.end.x + 0.01:
			im.surface_add_vertex(Vector3(x, y, a.position.y))
			im.surface_add_vertex(Vector3(x, y, a.end.y))
			x += PASSO_PISO
		var z := a.position.y
		while z <= a.end.y + 0.01:
			im.surface_add_vertex(Vector3(a.position.x, y, z))
			im.surface_add_vertex(Vector3(a.end.x, y, z))
			z += PASSO_PISO
	im.surface_end()
	_grade = MeshInstance3D.new()
	_grade.mesh = im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0.32)
	_grade.material_override = m
	_grade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_grade)


func _material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.no_depth_test = false
	return m


# --- Câmera: pinça, giro e arrastar ------------------------------------------------------

func _atualizar_camera() -> void:
	var r := loja.retangulo_lote().grow(6.0)
	alvo.x = clampf(alvo.x, r.position.x, r.end.x)
	alvo.z = clampf(alvo.z, r.position.y, r.end.y + 4.0)
	distancia = clampf(distancia, ZOOM_MIN, ZOOM_MAX)
	var dir := Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, -inclinacao) * Vector3(0, 0, 1)
	cam.global_position = alvo + dir * distancia
	cam.look_at(alvo)


func _arrastar_vista(delta_px: Vector2) -> void:
	var escala := distancia * 0.0016
	var direita := Vector3(cos(giro), 0, -sin(giro))
	var frente := Vector3(sin(giro), 0, cos(giro))
	alvo -= (direita * delta_px.x + frente * delta_px.y) * escala
	_atualizar_camera()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			_toques[t.index] = t.position
			if _toques.size() == 1:
				_comecar(t.position)
		else:
			if _toques.size() == 1 and _toques.has(t.index):
				_terminar(t.position)
			_toques.erase(t.index)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if not _toques.has(d.index):
			return
		if _toques.size() >= 2:
			_gesto_dois(d.index, d.position)
		else:
			_toques[d.index] = d.position
			_mover(d.position, d.relative)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_WHEEL_UP and b.pressed:
			distancia *= 0.9
			_atualizar_camera()
		elif b.button_index == MOUSE_BUTTON_WHEEL_DOWN and b.pressed:
			distancia *= 1.1
			_atualizar_camera()
		elif b.button_index == MOUSE_BUTTON_LEFT and not DisplayServer.is_touchscreen_available():
			if b.pressed:
				_comecar(b.position)
			else:
				_terminar(b.position)
	elif e is InputEventMouseMotion and not DisplayServer.is_touchscreen_available():
		var mm := e as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_RIGHT or mm.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			giro -= mm.relative.x * 0.008
			inclinacao = clampf(inclinacao + mm.relative.y * 0.005, deg_to_rad(30), deg_to_rad(85))
			_atualizar_camera()
		elif mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_mover(mm.position, mm.relative)
	elif e is InputEventKey and e.pressed and not e.echo:
		match (e as InputEventKey).keycode:
			KEY_Q: _girar_vista(-PI / 4.0)
			KEY_E: _girar_vista(PI / 4.0)
			KEY_R: _girar_selecao()
			KEY_C: alternar_camera()
			KEY_ENTER, KEY_KP_ENTER: confirmar_selecao()
			KEY_BACKSPACE, KEY_DELETE: cancelar_selecao()
			KEY_ESCAPE, KEY_O:
				get_viewport().set_input_as_handled()  # senão a mesma tecla chega na loja: reabria a obra ou abria a pausa
				fechar()


func vista_de_cima() -> bool:
	return inclinacao > deg_to_rad((INCLINADA + DE_CIMA) / 2.0)


## Inclinada <-> de cima, deslizando. (No computador o botão direito continua inclinando livre.)
func alternar_camera() -> void:
	var para := deg_to_rad(INCLINADA if vista_de_cima() else DE_CIMA)
	if _tw_camera != null and _tw_camera.is_valid():
		_tw_camera.kill()
	_tw_camera = create_tween()
	_tw_camera.tween_method(func(a: float):
		inclinacao = a
		_atualizar_camera(), inclinacao, para, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Tema.por_icone(_bt_camera, "camera_cima" if para > deg_to_rad(70.0) else "camera_inclinada")
	Visuais.tocar("camera_troca")


func _girar_vista(a: float) -> void:
	giro += a
	_atualizar_camera()


## Dois dedos: a distância entre eles é a pinça (zoom), o ângulo gira a vista, o meio arrasta.
func _gesto_dois(indice: int, pos: Vector2) -> void:
	var ids := _toques.keys()
	var outro: int = ids[0] if ids[0] != indice else ids[1]
	var a0: Vector2 = _toques[indice]
	var b: Vector2 = _toques[outro]
	var d0 := a0.distance_to(b)
	var d1 := pos.distance_to(b)
	if d0 > 1.0 and d1 > 1.0:
		distancia *= d0 / d1
	var ang := (a0 - b).angle_to(pos - b)
	giro -= ang
	_arrastar_vista(((pos + b) - (a0 + b)) / 2.0)
	_toques[indice] = pos
	_cancelar_arraste()


func _cancelar_arraste() -> void:
	if _arrastando_peca and _sel != null:
		_levar_sel(_sel_xf_antes)
		_validar_sel()
		_arrastando_peca = false
	_limpar_previa()
	_inicio_chao = Vector3.INF


# --- Toque: começa, arrasta, solta -------------------------------------------------------

func _chao(tela: Vector2) -> Vector3:
	var o := cam.project_ray_origin(tela)
	var n := cam.project_ray_normal(tela)
	if absf(n.y) < 0.001:
		return Vector3.INF
	var t := (altura() - o.y) / n.y
	return o + n * t if t > 0.0 else Vector3.INF


func _raio(tela: Vector2, mascara: int) -> Dictionary:
	var o := cam.project_ray_origin(tela)
	var q := PhysicsRayQueryParameters3D.create(o, o + cam.project_ray_normal(tela) * 200.0, mascara)
	q.exclude = [loja.jogador.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func _peca_no(tela: Vector2) -> ObjetoLoja:
	var hit := _raio(tela, 1 | Construcao.CAMADA_MOVEL)
	var n: Node = hit.get("collider")
	# a parede aparece baixa mas a colisão é inteira: o toque no que está atrás dela passa por cima
	var o0 := cam.project_ray_origin(tela)
	var q0 := PhysicsRayQueryParameters3D.create(o0, o0 + cam.project_ray_normal(tela) * 200.0, 1 | Construcao.CAMADA_MOVEL)
	var fora: Array[RID] = [loja.jogador.get_rid()]
	while n is ObjetoLoja and _eh_parede(n) and (hit["position"] as Vector3).y > altura() + (n as ObjetoLoja).tamanho.y * BAIXA + 0.05:
		fora.append((n as ObjetoLoja).get_rid())
		q0.exclude = fora
		hit = get_world_3d().direct_space_state.intersect_ray(q0)
		n = hit.get("collider")
	while n != null and not n is ObjetoLoja:
		n = n.get_parent()
	# a vassoura e o balde são o que se vê do canto da limpeza: tocar neles escolhe o canto inteiro. A caixa de
	# colisão do vizinho (pia) é mais gorda que o desenho: a ferramenta logo atrás da borda dela ganha.
	q0.collision_mask = 2
	q0.collide_with_areas = true
	q0.collide_with_bodies = false
	var hit_g := get_world_3d().direct_space_state.intersect_ray(q0)
	var g := hit_g.get("collider") as GanchoFerramenta
	if g != null and g.suporte != null and (n == null or not Dados.peca((n as ObjetoLoja).id_peca).get("movel", false) \
			or o0.distance_to(hit_g["position"]) < o0.distance_to(hit["position"]) + 0.6):
		return g.suporte
	return n as ObjetoLoja


func _comecar(tela: Vector2) -> void:
	_arrastou = false
	_inicio_toque = tela
	_inicio_chao = _chao(tela)
	match ferramenta:
		"mover":
			var p := _peca_no(tela)
			if _sel != null and p == _sel:
				_arrastando_peca = true
				_sel_xf_antes = _sel.global_transform
				_desloc = _sel.global_position - _inicio_chao
				_desloc.y = 0.0


func _mover(tela: Vector2, rel: Vector2) -> void:
	if tela.distance_to(_inicio_toque) > 12.0:
		_arrastou = true
	if not _arrastou:
		return
	var chao := _chao(tela)
	match ferramenta:
		"mover":
			if _arrastando_peca and _sel != null and chao != Vector3.INF:
				_arrastar_peca(chao + _desloc)
				return
		"parede":
			if _inicio_chao != Vector3.INF and chao != Vector3.INF:
				_previa_paredes(_linha(_inicio_chao, chao))
				return
		"comodo":
			if _inicio_chao != Vector3.INF and chao != Vector3.INF:
				_previa_paredes(_perimetro(_inicio_chao, chao))
				return
		"piso":
			if _inicio_chao != Vector3.INF and chao != Vector3.INF:
				_previa_retangulo(_ret_piso(_inicio_chao, chao))
				return
	_arrastar_vista(rel)


func _terminar(tela: Vector2) -> void:
	var chao := _chao(tela)
	if not _arrastou:
		_tocar(tela)
	else:
		match ferramenta:
			"mover":
				if _arrastando_peca:
					_arrastando_peca = false  # fica na prévia (verde ou vermelha) até confirmar ou cancelar
			"parede":
				if _inicio_chao != Vector3.INF and chao != Vector3.INF:
					_construir(_linha(_inicio_chao, chao), false)
			"comodo":
				if _inicio_chao != Vector3.INF and chao != Vector3.INF:
					_construir(_perimetro(_inicio_chao, chao), true)
			"piso":
				if _inicio_chao != Vector3.INF and chao != Vector3.INF and piso != "":
					_assentar_piso(_ret_piso(_inicio_chao, chao))
	_limpar_previa()
	_inicio_chao = Vector3.INF


## Toque rápido (sem arrastar): escolhe peça, apaga parede ou pinta.
func _tocar(tela: Vector2) -> void:
	match ferramenta:
		"mover":
			var p := _peca_no(tela)
			if p != null and Dados.peca(p.id_peca).get("movel", false):
				if p != _sel:
					_soltar_selecao(false)
					var uso := RegrasObra.motivo_uso(loja, p)
					if uso != "":
						_avisar_ocupado(p, uso)
					else:
						_selecionar(p, false)
			elif _sel != null and not _sel_nova:
				_soltar_selecao(false)
		"apagar":
			var p2 := _peca_no(tela)
			if p2 != null:
				_apagar_parede(p2)
		"tinta":
			_pintar_no(tela)


# --- Mover: escolher, arrastar, girar, vender ---------------------------------------------

func _selecionar(p: ObjetoLoja, nova: bool) -> void:
	_sel = p
	_sel_nova = nova
	_sel_xf_antes = p.global_transform
	_sel_xf_inicio = p.global_transform
	_sel_apoiados = []
	p.set_meta("em_obra", true)  # cliente nenhum escolhe esse lugar enquanto isso (Loja.reservar_assento)
	if not _eh_parede(p):
		var meia := Vector2(p.tamanho.x, p.tamanho.z) / 2.0
		for o in loja.pecas:
			if o != p and is_instance_valid(o) and o.position.y > 0.05 and o.position.y <= p.tamanho.y + 0.05 \
					and Construcao._dentro(o.global_position, p.global_position, meia, p.rotation.y):
				_sel_apoiados.append(o)
	_validar_sel()
	_bt_cores.visible = not Acabamentos.componentes(p.visual).is_empty()
	_mostrar_acoes(true)


## Pincel: cor e material de cada parte do móvel escolhido. Some o verde de cima pra ver a cor de verdade.
func abrir_cores() -> void:
	if _sel == null:
		return
	if not _sel_ok:
		Eventos.avisar(Dados.t("obra_cor_lugar"))
		return
	_confirmar_peca()
	for g in _sel.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).material_overlay = null
	_mostrar_acoes(false)
	var v := _limpar_painel()
	var p := PainelAcabamento.new().montar(loja, _sel)
	p.fechar.connect(_soltar_selecao.bind(false))
	v.add_child(p)
	_info.text = Dados.t("obra_dica_cor")
	# a peça vem pro meio da parte de cima da tela, de perto
	var frente := Vector3(sin(giro), 0, cos(giro))
	var perto := clampf(maxf(_sel.tamanho.length() * 2.6, 3.6), ZOOM_MIN, ZOOM_MAX)
	var destino := _sel.global_position + frente * perto * 0.13
	var de := alvo
	var de_d := distancia
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(k: float):
		alvo = de.lerp(destino, k)
		distancia = lerpf(de_d, perto, k)
		_atualizar_camera(), 0.0, 1.0, 0.45)


func _arrastar_peca(ponto: Vector3) -> void:
	var antes := _sel.global_transform
	var xf: Transform3D
	if Dados.peca(_sel.id_peca).get("obra", false):
		loja.construcao.objeto = _sel
		xf = loja.construcao._pose_obra(ponto, _sel.rotation.y)
		xf.origin.y = altura()
	elif _sel is Escada or _sel is Elevador:
		xf = loja.encaixar_escada(Transform3D(_sel.global_transform.basis, ponto), _sel.id_peca)
	else:
		ponto.x = snappedf(ponto.x, PASSO)
		ponto.z = snappedf(ponto.z, PASSO)
		ponto.y = altura()
		xf = Transform3D(_sel.global_transform.basis, ponto)
	if xf.is_equal_approx(antes):
		return
	_levar_sel(xf)
	_validar_sel()


## Move a peça escolhida e o que está em cima dela.
func _levar_sel(xf: Transform3D) -> void:
	var antes := _sel.global_transform
	_sel.global_transform = xf
	for o in _sel_apoiados:
		if is_instance_valid(o):
			o.global_transform = xf * (antes.affine_inverse() * o.global_transform)


func _validar_sel() -> void:
	var c := loja.construcao
	c.objeto = _sel
	c.id = _sel.id_peca
	c.tamanho = _sel.tamanho
	c.apoiados = _sel_apoiados
	var motivo := c.validar(_sel.global_transform)
	if not _sel_nova and _sel.global_transform.is_equal_approx(_sel_xf_inicio):
		motivo = ""  # onde já estava, sempre pode ficar
	_sel_ok = motivo == ""
	_info.text = Dados.t(motivo) if not _sel_ok else Dados.t("obra_dica_mover_sel")
	c.objeto = null
	c.id = ""
	c.apoiados = []
	_pintar_sel(_sel_ok)


func _pintar_sel(ok: bool) -> void:
	if _sel == null:
		return
	for g in _sel.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).material_overlay = _mat_ok if ok else _mat_ruim
	if _pegada == null:
		_pegada = MeshInstance3D.new()
		_pegada.mesh = BoxMesh.new()
		_pegada.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_pegada)
	var area: Array = Dados.peca(_sel.id_peca).get("area_obra", [_sel.tamanho.x, 0.0, _sel.tamanho.z])
	(_pegada.mesh as BoxMesh).size = Vector3(float(area[0]) + 0.08, 0.02, float(area[2]) + 0.08)
	_pegada.material_override = _mat_ok if ok else _mat_ruim
	_pegada.global_transform = _sel.global_transform * Transform3D(Basis(), Vector3(0, 0.03, 0))
	_pegada.visible = true
	if _bt_confirmar != null:
		_bt_confirmar.disabled = not ok


## Botão girar: 90° por toque, ainda na prévia.
func _girar_selecao() -> void:
	if _sel == null:
		return
	_levar_sel(Transform3D(_sel.global_transform.basis.rotated(Vector3.UP, PI / 2.0), _sel.global_position))
	_validar_sel()


## Botão Confirmar (ou Enter): a peça fica onde está a prévia e vai pro save.
func confirmar_selecao() -> void:
	if _sel == null:
		return
	_validar_sel()  # confere de novo: alguém pode ter entrado na frente
	if not _sel_ok:
		Visuais.tocar("moveis_ocupado")
		return
	Visuais.tocar("obra_confirma")
	_soltar_selecao(false)


## Botão Cancelar: volta pra onde estava quando foi escolhida (a recém-comprada devolve o dinheiro).
func cancelar_selecao() -> void:
	if _sel == null:
		return
	Visuais.tocar("obra_cancela")
	if _sel_nova:
		_sel_ok = false
	else:
		_levar_sel(_sel_xf_inicio)
		_sel_ok = true
	_soltar_selecao(false)


## Móvel em uso: diz por quê e pisca em vermelho (ele volta a poder quando desocupar).
func _avisar_ocupado(p: ObjetoLoja, motivo: String) -> void:
	_info.text = Dados.t(motivo, {"nome": loja.construcao.nome_peca(p.id_peca)})
	Eventos.avisar(_info.text)
	Visuais.tocar("moveis_ocupado")
	for g in p.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).material_overlay = _mat_ruim
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(p) and p != _sel:
		for g in p.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).material_overlay = null


## A loja continua andando durante a obra: mostra quem espera e confere a prévia com quem está passando.
func _olhar_loja() -> void:
	var viva := RegrasObra.loja_viva(loja)
	if _aviso_loja != null:
		_aviso_loja.get_parent().visible = viva
		_aviso_loja.text = Dados.t("obra_loja_viva", {"n": loja.clientes.size(), "hora": loja.hora_do_dia()})
	if viva and _sel != null and is_instance_valid(_sel) and not _arrastando_peca:
		_validar_sel()


func _confirmar_peca() -> void:
	for o in [_sel] + _sel_apoiados:
		loja._atualizar_dados_peca(o)
	_sel_xf_antes = _sel.global_transform
	_sel_xf_inicio = _sel.global_transform
	_sel_nova = false
	Efeitos.poeira(loja, _sel.global_position)
	loja.layout_mudou()


func _soltar_selecao(fechando: bool) -> void:
	if _sel == null or not is_instance_valid(_sel):
		_sel = null
		return
	_sel.remove_meta("em_obra")
	if _sel_nova and not _sel_ok:
		_desfazer_compra()
	elif not _sel_ok:
		_levar_sel(_sel_xf_inicio)
	elif not _sel.global_transform.is_equal_approx(_sel_xf_inicio):
		_confirmar_peca()  # trocou de peça ou de ferramenta com a prévia verde: vale onde está
	if _pegada != null:
		_pegada.visible = false
	for g in _sel.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).material_overlay = null
	_sel = null
	_sel_apoiados = []
	if not fechando:
		_painel.visible = false
		_mostrar_acoes(false)
		_info.text = Dados.t("obra_dica_" + ferramenta)


func _vender_selecao() -> void:
	if _sel == null:
		return
	var motivo := _motivo_nao_vender(_sel)
	if motivo != "":
		Eventos.avisar(Dados.t(motivo))
		return
	var valor := roundf(float(Dados.peca(_sel.id_peca).get("preco", 0)) * (1.0 if _sel_nova else 0.5))
	_remover(_sel)
	Jogo.receber(valor, "moveis")
	Eventos.avisar(Dados.t("venda_feita", {"nome": loja.construcao.nome_peca(_sel.id_peca), "valor": Dados.reais(valor)}), "bom")
	_sel = null
	_sel_apoiados = []
	if _pegada != null:
		_pegada.visible = false
	_mostrar_acoes(false)
	loja.layout_mudou()


func _motivo_nao_vender(p: ObjetoLoja) -> String:
	if not _sel_apoiados.is_empty():
		return "venda_tem_coisa_em_cima"
	if p in [loja.balcao, loja.chapa, loja.caixa, loja.porta, loja.suporte_vassoura, loja.bancada, loja.lixeira, loja.fritadeira]:
		return "venda_essencial"
	if p.id_peca == "janela_entrega":
		return "venda_essencial"
	if str(Dados.peca(p.id_peca).get("script", "")) in ["geladeira", "computador"]:
		var iguais := 0
		for o in loja.pecas:
			if is_instance_valid(o) and o.id_peca == p.id_peca:
				iguais += 1
		if iguais <= 1:
			return "venda_essencial"
	return ""


func _remover(p: ObjetoLoja) -> void:
	for o in [p] + _em_cima(p):
		loja.pecas.erase(o)
		if o is Expositor:
			Mercadoria.esvaziar(o.get_meta("dados"))
		(loja.layout["pecas"] as Array).erase(o.get_meta("dados", {}))
		o.queue_free()


func _em_cima(p: ObjetoLoja) -> Array:
	var r := []
	for o in loja.pecas:
		if o != p and is_instance_valid(o) and o.position.y > 0.05 \
				and Vector2(o.position.x - p.position.x, o.position.z - p.position.z).length() < 0.05:
			r.append(o)  # a porta presa na parede com porta
	return r


func _desfazer_compra() -> void:
	Jogo.receber(float(Dados.peca(_sel.id_peca).get("preco", 0)), "moveis")
	_remover(_sel)
	loja.layout_mudou()


# --- Comprar ------------------------------------------------------------------------------

func comprar(id: String) -> bool:
	var cat := Dados.peca(id)
	if cat.is_empty() or not Jogo.movel_liberado(id) or not Jogo.gastar(float(cat.get("preco", 0)), "compras"):
		return false
	_soltar_selecao(false)
	var centro := _chao(get_viewport().get_visible_rect().size / 2.0)
	if centro == Vector3.INF:
		centro = alvo
	centro = Vector3(snappedf(centro.x, PASSO), altura(), snappedf(centro.z, PASSO))
	if id == "escada" or id == "elevador":
		if andar >= loja.andares() or (id == "elevador" and andar != 0):
			Jogo.receber(float(cat.get("preco", 0)), "compras")
			Eventos.avisar(Dados.t("motivo_escada_terreo"))
			return false
		centro = loja.encaixar_escada(Transform3D(Basis(), centro), id).origin
	var dados := {"id": id, "pos": [centro.x, centro.y, centro.z], "giro": 0.0}
	(loja.layout["pecas"] as Array).append(dados)
	var obj := loja.colocar_peca(dados)
	if obj == null:
		return false
	var junto: Dictionary = cat.get("junto", {})
	if not junto.is_empty():
		var pj: Array = junto.get("pos", [0, 0, 0])
		var dj := {"id": str(junto["id"]), "pos": [centro.x + float(pj[0]), centro.y + float(pj[1]), centro.z + float(pj[2])], "giro": 0.0}
		(loja.layout["pecas"] as Array).append(dj)
		loja.colocar_peca(dj)
	if _eh_parede(obj):
		_baixar(obj)
	_selecionar(obj, true)
	_arrastar_peca(centro)
	if _sel_ok:
		_confirmar_peca()
		_sel_nova = true  # ainda dá pra desistir com reembolso enquanto estiver escolhida
	Visuais.tocar("comprou")
	return true


# --- Paredes e cômodos --------------------------------------------------------------------

## Ponto da grade de paredes (de 1 em 1 m a partir do canto do lote).
func _no_lattice(p: Vector3) -> Vector2:
	var r := loja.retangulo_lote()
	return Vector2(roundf(p.x - r.position.x) + r.position.x, roundf(p.z - r.position.y) + r.position.y)


## Módulos ({pos, giro}) numa linha reta de a até b (o eixo mais comprido manda).
func _linha(a: Vector3, b: Vector3) -> Array:
	var pa := _no_lattice(a)
	var pb := _no_lattice(b)
	var r := []
	if absf(pb.x - pa.x) >= absf(pb.y - pa.y):
		var x0 := minf(pa.x, pb.x)
		var x1 := maxf(pa.x, pb.x)
		var x := x0
		while x < x1 - 0.01:
			r.append({"pos": Vector3(x + 0.5, altura(), pa.y), "giro": 0.0})
			x += 1.0
	else:
		var z0 := minf(pa.y, pb.y)
		var z1 := maxf(pa.y, pb.y)
		var z := z0
		while z < z1 - 0.01:
			r.append({"pos": Vector3(pa.x, altura(), z + 0.5), "giro": PI / 2.0})
			z += 1.0
	return r


## As quatro paredes de um retângulo (sem as que caem em cima das paredes de fora da loja).
func _perimetro(a: Vector3, b: Vector3) -> Array:
	var pa := _no_lattice(a)
	var pb := _no_lattice(b)
	var x0 := minf(pa.x, pb.x)
	var x1 := maxf(pa.x, pb.x)
	var z0 := minf(pa.y, pb.y)
	var z1 := maxf(pa.y, pb.y)
	if x1 - x0 < 1.0 or z1 - z0 < 1.0:
		return []
	var r := []
	var lote := loja.retangulo_lote()
	for lado in [[Vector3(x0, 0, z0), Vector3(x1, 0, z0)], [Vector3(x0, 0, z1), Vector3(x1, 0, z1)],
			[Vector3(x0, 0, z0), Vector3(x0, 0, z1)], [Vector3(x1, 0, z0), Vector3(x1, 0, z1)]]:
		for m in _linha(lado[0], lado[1]):
			var p: Vector3 = m["pos"]
			var na_borda := absf(p.z - lote.position.y) < 0.05 or absf(p.z - lote.end.y) < 0.05 \
				or absf(p.x - lote.position.x) < 0.05 or absf(p.x - lote.end.x) < 0.05
			if not na_borda:
				r.append(m)
	return r


func _modulo_cabe(m: Dictionary) -> bool:
	var c := loja.construcao
	c.objeto = null
	c.id = "parede"
	var t: Array = Dados.peca("parede")["tamanho"]
	c.tamanho = Vector3(t[0], t[1], t[2])
	c.apoiados = []
	var ok := c.validar(Transform3D(Basis(Vector3.UP, float(m["giro"])), m["pos"])) == ""
	c.id = ""
	return ok


func _previa_paredes(mods: Array) -> void:
	_limpar_previa()
	var custo := 0.0
	for m in mods:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.98, 3.0 * BAIXA, 0.16)
		mi.mesh = bm
		var cabe := _modulo_cabe(m)
		mi.material_override = _mat_previa if cabe else _mat_ruim
		mi.position = (m["pos"] as Vector3) + Vector3(0, 1.5 * BAIXA, 0)
		mi.rotation.y = float(m["giro"])
		_previa.add_child(mi)
		if cabe:
			custo += float(cfg().get("preco_parede", 60))
	_info.text = Dados.t("obra_custo", {"n": mods.size(), "v": "%.0f" % custo})


func _construir(mods: Array, comodo: bool) -> void:
	var feitas := 0
	for m in mods:  # com a loja aberta, o módulo que fecharia a passagem não entra (os outros sim)
		if not _modulo_cabe(m):
			continue
		if not Jogo.gastar(float(cfg().get("preco_parede", 60)), "compras"):
			Eventos.avisar(Dados.t("pc_sem_dinheiro"))
			break
		var p: Vector3 = m["pos"]
		var d := {"id": "parede", "pos": [snappedf(p.x, 0.01), snappedf(p.y, 0.001), snappedf(p.z, 0.01)], "giro": snappedf(rad_to_deg(float(m["giro"])), 0.1)}
		(loja.layout["pecas"] as Array).append(d)
		var obj := loja.colocar_peca(d)
		if obj != null:
			_baixar(obj)
			feitas += 1
			if RegrasObra.loja_viva(loja):
				loja.nav = loja.montar_nav()  # o próximo módulo já conta com este
	if feitas > 0:
		Jogo.contar("paredes_feitas", feitas)
		if comodo:
			Jogo.contar("comodos_feitos")
		Efeitos.poeira(loja, (mods[0]["pos"] as Vector3))
		Visuais.tocar("estrela_charme", -6.0)
		loja.layout_mudou()
	_info.text = Dados.t("obra_dica_" + ferramenta)


func _apagar_parede(p: ObjetoLoja) -> void:
	if not p.id_peca in ["parede", "parede_porta"]:
		Eventos.avisar(Dados.t("obra_so_parede_dentro"))
		return
	var valor := roundf(float(Dados.peca(p.id_peca).get("preco", 60)) * 0.5)
	_remover(p)
	Jogo.receber(valor, "moveis")
	Efeitos.poeira(loja, p.global_position)
	loja.layout_mudou()


# --- Tinta e piso -------------------------------------------------------------------------

func _pintar_no(tela: Vector2) -> void:
	if tinta == "":
		return
	var hit := _raio(tela, 1 | Construcao.CAMADA_MOVEL)
	var n: Node = hit.get("collider")
	while n != null and not n is ObjetoLoja:
		n = n.get_parent()
	var p := n as ObjetoLoja
	if p == null or not str(Dados.peca(p.id_peca).get("ladrilho", "")).begins_with("parede_"):
		return
	var normal: Vector3 = hit["normal"]
	var eixo := p.global_transform.basis.x if p.tamanho.z > p.tamanho.x else p.global_transform.basis.z
	var lado := "frente" if normal.dot(eixo) >= 0.0 else "tras"
	var alvos := [p]
	if lado_todo:
		alvos = _fileira(p)
	var preco := float(cfg().get("preco_tinta", 15))
	var pintou := 0
	for o in alvos:
		if not Jogo.gastar(preco, "compras"):
			break
		if loja.pintar_lado(o, lado, tinta):
			pintou += 1
			_baixar(o)
		else:
			Jogo.receber(preco, "compras")
	if pintou > 0:
		Visuais.tocar("spray", -6.0)
		Jogo.salvar()


## As paredes na mesma linha e encostadas (pra pintar a parede inteira de uma vez).
func _fileira(p: ObjetoLoja) -> Array:
	var em_z := p.tamanho.z > p.tamanho.x
	var r := [p]
	var mudou := true
	while mudou:
		mudou = false
		for o in loja.pecas:
			if r.has(o) or not is_instance_valid(o) or not str(Dados.peca(o.id_peca).get("ladrilho", "")).begins_with("parede_"):
				continue
			if (o.tamanho.z > o.tamanho.x) != em_z:
				continue
			for q in r:
				var mesma: bool = absf(o.position.x - q.position.x) < 0.05 if em_z else absf(o.position.z - q.position.z) < 0.05
				var encosta: bool = absf(o.position.z - q.position.z) <= (o.tamanho.z + q.tamanho.z) / 2.0 + 0.05 if em_z \
					else absf(o.position.x - q.position.x) <= (o.tamanho.x + q.tamanho.x) / 2.0 + 0.05
				if mesma and encosta:
					r.append(o)
					mudou = true
					break
	return r


func _ret_piso(a: Vector3, b: Vector3) -> Rect2:
	var x0 := floorf(minf(a.x, b.x) / PASSO_PISO) * PASSO_PISO
	var z0 := floorf(minf(a.z, b.z) / PASSO_PISO) * PASSO_PISO
	var x1 := ceilf(maxf(a.x, b.x) / PASSO_PISO) * PASSO_PISO
	var z1 := ceilf(maxf(a.z, b.z) / PASSO_PISO) * PASSO_PISO
	return Rect2(x0, z0, maxf(x1 - x0, PASSO_PISO), maxf(z1 - z0, PASSO_PISO))


func _previa_retangulo(r: Rect2) -> void:
	_limpar_previa()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(r.size.x, 0.03, r.size.y)
	mi.mesh = bm
	mi.material_override = _mat_previa
	mi.position = Vector3(r.get_center().x, 0.03, r.get_center().y)
	_previa.add_child(mi)
	_info.text = Dados.t("obra_custo_piso", {"m2": Dados.decimal(r.get_area()),
		"v": "%.0f" % (r.get_area() * float(cfg().get("preco_piso_m2", 8)))})


func _assentar_piso(r: Rect2) -> void:
	var preco := ceilf(r.get_area() * float(cfg().get("preco_piso_m2", 8)))
	if not Jogo.gastar(preco, "compras"):
		Eventos.avisar(Dados.t("pc_sem_dinheiro"))
		return
	if not loja.pintar_piso(r, piso):
		Jogo.receber(preco, "compras")
		return
	Visuais.tocar("estrela_charme", -6.0)
	Jogo.salvar()


func _limpar_previa() -> void:
	for f in _previa.get_children():
		f.queue_free()


# --- Interface ----------------------------------------------------------------------------

const FERRAMENTAS := ["mover", "comprar", "parede", "comodo", "apagar", "tinta", "piso", "missoes"]


func _montar_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5
	loja.add_child(_ui)
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = Tema.criar()
	_ui.add_child(raiz)
	# topo: dinheiro + dica; à direita, girar a vista e sair
	var topo := HBoxContainer.new()
	topo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	topo.offset_left = 24
	topo.offset_right = -24
	topo.offset_top = 16
	topo.add_theme_constant_override("separation", 12)
	raiz.add_child(topo)
	var escritos := VBoxContainer.new()  # a dica em cima e o aviso da loja aberta embaixo: lado a lado, a dica virava uma tripa
	escritos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	escritos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(escritos)
	var fundo_info := PanelContainer.new()
	escritos.add_child(fundo_info)
	_info = Tema.rotulo("", 22, Tema.TEXTO)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fundo_info.add_child(_info)
	var fundo_loja := PanelContainer.new()
	fundo_loja.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	escritos.add_child(fundo_loja)
	_aviso_loja = Tema.rotulo("", 20, Tema.DESTAQUE)
	_aviso_loja.autowrap_mode = TextServer.AUTOWRAP_OFF
	fundo_loja.add_child(_aviso_loja)
	fundo_loja.visible = false
	_bt_camera = Tema.botao_icone("camera_inclinada", alternar_camera, 92.0)
	_bt_camera.name = "BotaoCameraObra"
	topo.add_child(_bt_camera)
	topo.add_child(Tema.botao_icone("girar_esq", _girar_vista.bind(-PI / 4.0)))
	topo.add_child(Tema.botao_icone("girar", _girar_vista.bind(PI / 4.0)))
	_bt_andar = Tema.botao(Dados.t("obra_andar_cima"), trocar_andar, Vector2(170, 64))
	_bt_andar.name = "Andar"
	_bt_andar.visible = loja.tem_andar2()
	topo.add_child(_bt_andar)
	var sair := Tema.botao(Dados.t("obra_sair"), fechar, Vector2(150, 64))
	sair.name = "Sair"
	topo.add_child(sair)
	for b in topo.get_children():
		if b is Button:
			b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	# ações da peça escolhida (girar, vender, pronto), logo acima da barra
	_acoes_sel = HBoxContainer.new()
	_acoes_sel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_acoes_sel.offset_top = -200
	_acoes_sel.offset_bottom = -130
	_acoes_sel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_acoes_sel.add_theme_constant_override("separation", 12)
	_bt_cores = Tema.botao(Dados.t("obra_cores"), abrir_cores, Vector2(170, 60))
	Tema.por_icone(_bt_cores, "paleta", 40)
	_acoes_sel.add_child(_bt_cores)
	_acoes_sel.add_child(Tema.botao(Dados.t("obra_girar"), _girar_selecao, Vector2(170, 60)))
	_acoes_sel.add_child(Tema.botao(Dados.t("acao_vender"), _vender_selecao, Vector2(170, 60)))
	_acoes_sel.add_child(Tema.botao(Dados.t("obra_cancelar"), cancelar_selecao, Vector2(170, 60)))
	_acoes_sel.get_child(-1).name = "CancelarPeca"
	_bt_confirmar = Tema.botao(Dados.t("obra_confirmar"), confirmar_selecao, Vector2(190, 60))
	Tema.por_icone(_bt_confirmar, "certo", 34)
	_bt_confirmar.name = "ConfirmarPeca"
	_acoes_sel.add_child(_bt_confirmar)
	_acoes_sel.visible = false
	raiz.add_child(_acoes_sel)
	# painel de baixo (catálogo, cores, missões), em cima da barra
	_painel = PanelContainer.new()
	_painel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_painel.offset_top = -340
	_painel.offset_bottom = -116
	_painel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_painel.offset_left = 24
	_painel.offset_right = -24
	_painel.visible = false
	raiz.add_child(_painel)
	# barra de ferramentas
	var fundo := PanelContainer.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fundo.offset_top = -96
	fundo.offset_bottom = -10
	fundo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fundo.offset_left = 24
	fundo.offset_right = -24
	raiz.add_child(fundo)
	_barra = HBoxContainer.new()
	_barra.alignment = BoxContainer.ALIGNMENT_CENTER
	_barra.add_theme_constant_override("separation", 8)
	fundo.add_child(_barra)
	for f in FERRAMENTAS:
		var b := Tema.botao(Dados.t("obra_f_" + f), escolher.bind(f), Vector2(138, 72))
		b.name = "F_" + f
		b.toggle_mode = f != "comprar" and f != "missoes"
		_barra.add_child(b)
	escolher("mover")


func escolher(f: String) -> void:
	if f == "comodo" and not Obra.liberado("comodo"):
		Eventos.avisar(Dados.t("obra_comodo_trancado"))
		f = "parede"
	if f != "mover":
		_soltar_selecao(false)
	_painel.visible = false
	match f:
		"comprar":
			_catalogo("salao")
			return
		"missoes":
			_missoes()
			return
		"tinta":
			_paleta("pinturas")
		"piso":
			if andar != 0:
				Eventos.avisar(Dados.t("obra_piso_terreo"))
				return
			_paleta("pisos")
	ferramenta = f
	for b in _barra.get_children():
		(b as Button).button_pressed = b.name == "F_" + f
	_info.text = Dados.t("obra_dica_" + f)


func _mostrar_acoes(sim: bool) -> void:
	_acoes_sel.visible = sim


func _limpar_painel() -> VBoxContainer:
	for c in _painel.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_painel.add_child(v)
	_painel.visible = true
	return v


func _catalogo(grupo: String) -> void:
	var v := _limpar_painel()
	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 8)
	v.add_child(abas)
	var grupos := ["cozinha", "salao", "decoracao", "obra"]
	if Obra.liberado("varanda"):
		grupos.append("varanda")
	for g in grupos:
		var b := Tema.botao(Dados.t("pc_grupo_" + g), _catalogo.bind(g), Vector2(150, 52))
		b.toggle_mode = true
		b.button_pressed = g == grupo
		abas.add_child(b)
	abas.add_child(Tema.botao_icone("recusar", func(): _painel.visible = false, 52.0))
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(0, 130)
	rol.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	rol.add_child(fila)
	for id in TelaComputador.pecas_do_grupo(grupo):
		var cat := Dados.peca(str(id))
		var b := Tema.botao("%s\nR$ %.0f" % [loja.construcao.nome_peca(str(id)), float(cat.get("preco", 0))],
			func():
				if comprar(str(id)):
					_painel.visible = false, Vector2(200, 110))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not Jogo.movel_liberado(str(id)):
			b.disabled = true
			b.text = "%s\n%s" % [loja.construcao.nome_peca(str(id)), Dados.t("pc_ampliar_nivel", {"n": Jogo.nivel_movel(str(id))})]
		elif Jogo.dinheiro < float(cat.get("preco", 0)):
			b.disabled = true
		fila.add_child(b)


func _paleta(tabela: String) -> void:
	var v := _limpar_painel()
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 12)
	v.add_child(cab)
	var tit := Tema.rotulo(Dados.t("obra_escolha_" + tabela), 22, Tema.TEXTO)
	tit.autowrap_mode = TextServer.AUTOWRAP_OFF
	cab.add_child(tit)
	if tabela == "pinturas":
		var todo := CheckBox.new()
		todo.text = Dados.t("obra_parede_toda")
		todo.button_pressed = lado_todo
		todo.toggled.connect(func(s): lado_todo = s)
		cab.add_child(todo)
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(0, 134)
	rol.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	rol.add_child(fila)
	var lista: Dictionary = Dados.construcao.get("reforma", {}).get(tabela, {})
	for id in lista:
		var b := Button.new()
		b.custom_minimum_size = Vector2(120, 120)
		b.toggle_mode = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		b.tooltip_text = Dados.t(("pintura_" if tabela == "pinturas" else "piso_") + str(id))
		var amostra := TelaComputador.amostra_reforma("pintura" if tabela == "pinturas" else "piso", str(id))
		if amostra != null:
			b.icon = amostra
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 100)
		else:
			b.text = b.tooltip_text
		b.pressed.connect(func():
			if tabela == "pinturas":
				tinta = str(id)
			else:
				piso = str(id)
			for o in fila.get_children():
				(o as Button).button_pressed = o == b)
		fila.add_child(b)
		if (tabela == "pinturas" and tinta == str(id)) or (tabela == "pisos" and piso == str(id)):
			b.button_pressed = true
	if tabela == "pinturas" and tinta == "" and not lista.is_empty():
		tinta = str(lista.keys()[0])
		(fila.get_child(0) as Button).button_pressed = true
	if tabela == "pisos" and piso == "" and not lista.is_empty():
		piso = str(lista.keys()[0])
		(fila.get_child(0) as Button).button_pressed = true


## Painel da Dona Neide, a mestre de obras: a missão da vez, as tarefas e o que ela libera.
func _missoes() -> void:
	var v := _limpar_painel()
	var m := Obra.atual()
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 12)
	v.add_child(cab)
	var titulo := Tema.rotulo(Dados.t("obra_neide"), 24, Tema.DESTAQUE)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(titulo)
	cab.add_child(Tema.botao_icone("recusar", func(): _painel.visible = false, 52.0))
	if m.is_empty():
		v.add_child(Tema.rotulo(Dados.t("obra_missoes_fim"), 20, Tema.TEXTO))
		return
	var id := str(m["id"])
	v.add_child(Tema.rotulo(Dados.t("obra_m_" + id + "_titulo") + "  ·  " + Dados.t("obra_libera",
		{"funcao": Dados.t("obra_funcao_" + str(m.get("libera", "")))}), 22, Tema.TEXTO))
	var fala := Tema.rotulo("“" + Dados.t("obra_m_" + id + "_fala") + "”", 18, Tema.fraco(0.75))
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(fala)
	if Obra.trancada(m):
		v.add_child(Tema.rotulo(Dados.t("pc_ampliar_nivel", {"n": int(m.get("nivel", 1))}), 20, Tema.ALERTA))
		return
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 24)
	v.add_child(linha)
	for t in m.get("tarefas", []):
		var p := Obra.progresso(loja, t)
		var ok: bool = p[0] >= p[1]
		linha.add_child(Tema.rotulo(("✔ " if ok else "• ") + Dados.t("obra_t_" + str(t["tipo"]), {"n": p[1]}) + "  %d/%d" % [p[0], p[1]],
			20, Tema.SUCESSO.darkened(0.35) if ok else Tema.TEXTO))
	if bool(m.get("em_breve", false)):
		v.add_child(Tema.rotulo(Dados.t("obra_em_breve"), 18, Tema.fraco(0.6)))
		return
	var b := Tema.botao(Dados.t("obra_concluir", {"v": "%.0f" % float(m.get("recompensa", 0))}), func():
		if Obra.concluir(loja, m):
			_desenhar_grade()
			_missoes(), Vector2(320, 56))
	b.disabled = not Obra.pronta(loja, m)
	v.add_child(b)


# --- Andares ------------------------------------------------------------------------------

func altura() -> float:
	return Loja.ALTURA_ANDAR * andar


## Térreo ⇄ 2º andar: no térreo a laje e o que está em cima somem (e não pegam toque); no 2º andar a
## laje aparece e vira o chão da grade.
func trocar_andar() -> void:
	if not loja.tem_andar2():
		return
	_soltar_selecao(false)
	andar = (andar + 1) % (loja.andares() + 1)
	_aplicar_andar()
	if andar > 0 and loja.passagens(andar).is_empty():
		Eventos.avisar(Dados.t("obra_andar2_sem_escada"))
	if ferramenta == "piso" and andar != 0:
		escolher("mover")


func _aplicar_andar() -> void:
	_teto_visto = loja.teto
	if is_instance_valid(loja.teto):
		loja.teto.visible = andar > 0
		for laje in loja.teto.get_children():
			if laje.has_meta("andar"):  # só até o andar em obra
				laje.visible = int(laje.get_meta("andar")) <= andar
				(laje as StaticBody3D).collision_layer = 1 if laje.visible else 0
	for o in loja.pecas:
		if not is_instance_valid(o) or o.position.y < 2.5:
			continue
		var cima := loja.andar_de(o.position.y) <= andar
		if not o.has_meta("obra_camada"):
			o.set_meta("obra_camada", o.collision_layer)
		o.visible = cima
		o.collision_layer = int(o.get_meta("obra_camada")) if cima else 0
		if cima:
			o.remove_meta("obra_camada")
	alvo.y = altura()
	if _bt_andar != null:
		_bt_andar.text = Dados.t("obra_andar_baixo" if andar >= loja.andares() else "obra_andar_cima")
	_desenhar_grade()
	_atualizar_camera()
