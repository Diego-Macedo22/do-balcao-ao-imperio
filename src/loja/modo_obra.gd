class_name ModoObra
extends Node3D
## Modo construção visto de cima, no jeito do The Sims FreePlay (pedido do Diego): sem teto e com as
## paredes baixas, a loja vira uma maquete em cima de uma grade. Um dedo arrasta a vista (ou a peça
## escolhida), dois dedos fazem pinça (zoom) e giram; no PC, roda do mouse e botão direito.
## Ferramentas: Mover (escolhe, arrasta, gira, vende), Comprar, Parede (arrasta na grade), Cômodo
## (retângulo de paredes; liberado na 1ª missão), Porta (escolhe o modelo e a parede), Demolir, Tinta (um lado da
## parede por vez: dá pra ter uma cor de cada lado) e Piso (pinta um retângulo do chão). Missões da Dona Neide
## liberam o resto (pátio, varanda, porão). Tudo vai pro layout e pro save na hora.
##
## Parede, cômodo e porta aparecem primeiro como plano (PlanoObra) e só valem no Confirmar. A geometria é toda de
## Paredes; o Desfazer é do HistoricoObra; as aulas, do TutorialObra.

signal aconteceu(o_que: String)  # ações do jogador, pro tutorial: "ferramenta", "parede", "comodo", "porta", "moveu"...

const PASSO := 0.25  # grade dos móveis (m)
const PASSO_PISO := 0.5
const ZOOM_MIN := 5.0
const ZOOM_MAX := 34.0
const BAIXA := 0.28  # altura das paredes baixas (fração)
const INCLINADA := 56.0  # graus: as duas vistas do botão de câmera
const DE_CIMA := 85.0
const SEGURAR := 0.28  # s com o dedo parado em cima de uma peça: ela vem na mão, sem precisar tocar antes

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
var _embaixo: ObjetoLoja = null  # a peça que estava embaixo do dedo quando ele desceu
var _segurando := 0.0  # s com o dedo parado em cima dela
var _inicio_chao := Vector3.ZERO
var plano: PlanoObra
var historico := HistoricoObra.new()
var tutorial: TutorialObra
var estado := ""  # o que a faixa de cima mostra: "" (dica), "escolhido", "cabe", "erro", "feito", "cancelado"
var _foto_sel := {}  # o layout antes de mexer na peça escolhida
var _valor_sel := 0.0  # quanto ela custou (recém-comprada)
var _mudou_sel := false
var _sel_de_onde := {}  # porta escolhida: o trecho de parede que ela ocupa
var pincel: PincelPiso  # os quadradinhos de chão escolhidos
var pincel_patio: PincelPatio  # estacionamento e faixa do drive-thru, do lado de fora
var _grade: MeshInstance3D
var _escondidos: Array = []  # [nó, visível antes]
var _baixadas: Array = []  # [visual, escala y antes]

var _ui: CanvasLayer
var _barra: HBoxContainer
var _info: Label
var _painel: PanelContainer  # catálogo / paleta / missões, embaixo
var _acoes_sel: HBoxContainer
var _bt_cores: Button
var _bt_trocar: Button
var _bt_vender: Button
var _bt_girar: Button
var _bt_desfazer: Button
var _bt_refazer: Button
var _bt_ajuda: Button
var _bt_giro: Button
var _bt_tudo: Button
var _selo: PanelContainer  # a faixa de cima (cor do estado)
var _selo_icone: TextureRect
var _dica_em := 0.0  # s até o aviso virar a dica da ferramenta de novo
var _fotografo: Vitrine
var _subindo: Array = []
var _sob_mouse: ObjetoLoja = null
var _culpado: ObjetoLoja = null
var _bt_camera: Button
var _tw_camera: Tween
var _mat_ok: StandardMaterial3D
var _mat_ruim: StandardMaterial3D
var _mat_toque: StandardMaterial3D
var _mat_previa: StandardMaterial3D  # as marcas da aula (tutorial_obra.gd)


static func cfg() -> Dictionary:
	return Dados.construcao.get("obra", {})


var _nota_antes := 0.0


func abrir(p_loja: Loja) -> void:
	_nota_antes = float(p_loja.fluxo.get("nota", 0))
	loja = p_loja
	name = "ModoObra"
	loja.add_child(self)
	loja.construcao.sem_jogador = true
	loja.jogador.bloqueado = true
	loja.hud.visible = false
	Graficos.soltar_ritmo(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_mat_ok = _material(Color(0.2, 0.55, 1.0, 0.4) if Acesso.cores else Color(0.4, 1.0, 0.5, 0.35))
	_mat_ruim = _material(Color(1.0, 0.45, 0.0, 0.45) if Acesso.cores else Color(1.0, 0.3, 0.3, 0.45))
	_mat_toque = _material(Color(1.0, 1.0, 1.0, 0.28))
	cam = Camera3D.new()
	cam.fov = 50
	cam.far = 600
	add_child(cam)
	cam.current = true
	_mat_previa = _material(Color(1.0, 1.0, 1.0, 0.55) if Acesso.cores else Color(0.45, 0.85, 1.0, 0.5))
	pincel = PincelPiso.new()
	add_child(pincel)
	pincel.preparar(loja)
	pincel_patio = PincelPatio.new()
	add_child(pincel_patio)
	pincel_patio.preparar(loja)
	plano = PlanoObra.new().montar(self)
	add_child(plano)
	_cortar_maquete(true)
	_aplicar_andar()
	_montar_ui()
	ver_tudo(false)
	Visuais.tocar("pop_ui", -4.0)
	tutorial = TutorialObra.new().montar(self)
	add_child(tutorial)
	_mostrar_comodo_fechado()


## Abriu a obra com um cômodo sem porta: a vista vai até ele e diz o que falta.
func _mostrar_comodo_fechado() -> void:
	var fechados := Comodos.fechados(loja)
	if fechados.is_empty() or (tutorial != null and tutorial.aula != ""):
		return
	var c: Dictionary = fechados[0]
	if int(c["andar"]) != andar:
		andar = int(c["andar"])
		_aplicar_andar()
	var meia := maxf(sqrt(float(c["m2"])), 2.0)
	enquadrar([c["centro"] - Vector3(meia, 0, meia), c["centro"] + Vector3(meia, 0, meia)], 9.0, false)
	_dizer(Dados.t("obra_comodo_fechado"), "erro", 9.0)
	_piscar_botao("F_porta")


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_APPLICATION_FOCUS_OUT or o_que == NOTIFICATION_APPLICATION_PAUSED:
		_toques.clear()  # saiu do jogo com o dedo na tela: ninguém avisa que ele levantou
		_toques_antes.clear()


func _exit_tree() -> void:
	Graficos.soltar_ritmo(false)


func fechar() -> void:
	set_process(false)  # o último quadro dela baixava as paredes de novo, e a loja ficava com elas cortadas
	_soltar_selecao(true)
	plano.limpar()
	pincel_patio.abrir(false)
	for tw: Tween in _subindo:
		tw.kill()
	_marcar(null)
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
	if loja.is_inside_tree():
		loja.avisar_comodo_fechado()
	if loja.is_inside_tree() and Jogo.fase != "balanco" and float(loja.fluxo.get("nota", 0)) != _nota_antes:
		loja.avaliar_fluxo(true)  # a nota do caminho da cozinha sai uma vez, no fim, e só se a obra mexeu nela


# --- Maquete: sem teto, paredes baixas -------------------------------------------------

func _cortar_maquete(ligar: bool) -> void:
	if not ligar:
		for e in _escondidos:
			if is_instance_valid(e[0]):
				e[0].visible = e[1]
				e[0].remove_meta("obra_some")
		for b in _baixadas:
			if is_instance_valid(b[0]):
				b[0].scale.y = b[1]
				b[0].remove_meta("obra_baixa")
			if is_instance_valid(b[2]) and b[2] is PortaParede:
				(b[2] as PortaParede).sem_verga = false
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
		# luminária pendurada no teto e o que fica no alto da frente (letreiro, verga): taparia o chão de perto da porta
		if float(cat.get("elevar", 0.0)) >= 1.9 or (o.position.y > 2.0 and o.position.y < 3.1 and not cat.get("movel", false)):
			_escondidos.append([o, o.visible])
			o.visible = false
			o.set_meta("obra_some", true)
		elif _eh_parede(o):
			_baixar(o)


func _baixar(o: ObjetoLoja) -> void:
	var v := _o_que_abaixa(o)
	if v == null or v.has_meta("obra_baixa"):
		return
	v.set_meta("obra_baixa", true)
	_baixadas.append([v, v.scale.y, o])
	v.scale.y *= BAIXA
	if o is PortaParede:
		(o as PortaParede).sem_verga = true


## Na porta só a parede em volta abaixa: a folha fica em pé, e se vê de longe onde tem passagem.
func _o_que_abaixa(o: ObjetoLoja) -> Node3D:
	return (o as PortaParede).nos_da_parede() if o is PortaParede else o.visual


func _baixar_todas() -> void:
	for o in loja.pecas:
		if is_instance_valid(o) and o.visual != null and _eh_parede(o):
			_baixar(o)


var _conferir := 0.0


## Repintar troca o visual da parede: de tempos em tempos abaixa as que voltaram inteiras.
func _process(delta: float) -> void:
	if _toques.size() >= 2:
		_pincar()
	_andar_no_teclado(delta)
	_segurar_peca(delta)
	if _dica_em > 0.0:
		_dica_em -= delta
		if _dica_em <= 0.0:
			_dizer_dica()
	_conferir -= delta
	if _conferir > 0.0:
		return
	_conferir = 0.25
	_olhar_loja()
	_bt_refazer.disabled = not pode_refazer()
	if loja.teto != _teto_visto:
		_aplicar_andar()
	_baixar_todas()
	if plano.pronto and RegrasObra.loja_viva(loja) and _toques.is_empty():
		plano.avaliar()
		_mostrar_plano()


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
	var r := loja.retangulo_lote().grow(6.0 if ferramenta != "patio" else 11.0)
	alvo.x = clampf(alvo.x, r.position.x, r.end.x)
	alvo.z = clampf(alvo.z, r.position.y, r.end.y + 4.0)
	distancia = clampf(distancia, ZOOM_MIN, ZOOM_MAX)
	var dir := Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, -inclinacao) * Vector3(0, 0, 1)
	cam.global_position = alvo + dir * distancia
	cam.look_at(alvo)


## O pedaço da tela que a interface não cobre: é ali que a loja tem que aparecer.
func area_livre() -> Rect2:
	var t := get_viewport().get_visible_rect().size
	return Rect2(40.0, 92.0, t.x - 80.0 - 80.0, t.y - 92.0 - 146.0)


## Leva a vista até os pontos caberem em `area` (a parte livre da tela), sem chegar mais perto que `perto`.
func enquadrar(pontos: Array, perto := ZOOM_MIN, suave := true, area := Rect2()) -> void:
	if pontos.is_empty():
		return
	if not area.has_area():
		area = area_livre()
	var de := alvo
	var de_d := distancia
	var soma := Vector3.ZERO
	for p: Vector3 in pontos:
		soma += p
	alvo = Vector3(soma.x / pontos.size(), altura(), soma.z / pontos.size())
	for i in 7:  # em perspectiva não tem conta pronta: aproxima em poucos passos
		_atualizar_camera()
		var na_tela := _caixa_na_tela(pontos)
		distancia = clampf(distancia * maxf(na_tela.size.x / area.size.x, na_tela.size.y / area.size.y), perto, ZOOM_MAX)
		_atualizar_camera()
		_segurar_chao(_chao(_caixa_na_tela(pontos).get_center()), _chao(area.get_center()))
	if suave:
		_deslizar_vista(de, de_d, alvo, distancia)


func _caixa_na_tela(pontos: Array) -> Rect2:
	var r := Rect2(cam.unproject_position(pontos[0]), Vector2.ONE)
	for p: Vector3 in pontos:
		r = r.expand(cam.unproject_position(p))
	return r


## Botão de ver tudo (ou Home): a loja inteira na parte livre da tela, do lado em que se está olhando.
func ver_tudo(suave := true) -> void:
	var r := loja.retangulo_lote()
	if loja.tem_patio() and andar == 0:
		r = r.merge(loja.retangulo_patio())
	var y := altura()
	var pontos := []
	for c in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		pontos.append(Vector3(c.x, y, c.y))
		pontos.append(Vector3(c.x, y + 3.0 * BAIXA, c.y))
	enquadrar(pontos, ZOOM_MIN, suave)


func _parar_camera() -> void:
	if _tw_camera != null and _tw_camera.is_valid():
		_tw_camera.kill()


func _sem_animar() -> bool:
	return Acesso.calma or DisplayServer.get_name() == "headless"


func _deslizar_vista(de: Vector3, de_d: float, para: Vector3, para_d: float) -> void:
	_parar_camera()
	if _sem_animar():
		return
	alvo = de
	distancia = de_d
	_atualizar_camera()
	_tw_camera = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tw_camera.tween_method(func(k: float):
		alvo = de.lerp(para, k)
		distancia = lerpf(de_d, para_d, k)
		_atualizar_camera(), 0.0, 1.0, 0.5)


func _arrastar_vista(delta_px: Vector2) -> void:
	_parar_camera()
	var escala := distancia * 0.0016
	var direita := Vector3(cos(giro), 0, -sin(giro))
	var frente := Vector3(sin(giro), 0, cos(giro))
	alvo -= (direita * delta_px.x + frente * delta_px.y) * escala
	_atualizar_camera()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			_parar_camera()
			_toques[t.index] = t.position
			if _toques.size() == 1:
				_comecar(t.position)
			else:
				_comecar_pinca()
		else:
			if _toques.size() == 1 and _toques.has(t.index):
				_terminar(t.position)
			_toques.erase(t.index)
			_comecar_pinca()
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if not _toques.has(d.index):
			return
		var antes: Vector2 = _toques[d.index]
		_toques[d.index] = d.position
		if _toques.size() == 1:
			_mover(d.position, d.position - antes)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		return  # o dedo já chegou como toque; o mouse de verdade vale até em notebook com tela de toque
	elif e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		_parar_camera()
		if b.button_index == MOUSE_BUTTON_WHEEL_UP and b.pressed:
			distancia *= 0.9
			_atualizar_camera()
			aconteceu.emit("zoom")
		elif b.button_index == MOUSE_BUTTON_WHEEL_DOWN and b.pressed:
			distancia *= 1.1
			_atualizar_camera()
			aconteceu.emit("zoom")
		elif b.button_index == MOUSE_BUTTON_LEFT:
			if b.pressed:
				_comecar(b.position)
			else:
				_terminar(b.position)
	elif e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			_arrastar_vista(mm.relative)
		elif mm.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			aconteceu.emit("giro")
			giro -= mm.relative.x * 0.008
			inclinacao = clampf(inclinacao + mm.relative.y * 0.005, deg_to_rad(30), deg_to_rad(85))
			_atualizar_camera()
		elif mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_mover(mm.position, mm.relative)
		else:
			_passar(mm.position)
	elif e is InputEventKey and e.pressed and not e.echo:
		if (e as InputEventKey).keycode == KEY_Z and (e as InputEventKey).is_command_or_control_pressed():
			if (e as InputEventKey).shift_pressed:
				refazer()
			else:
				desfazer()
			return
		if (e as InputEventKey).keycode == KEY_Y and (e as InputEventKey).is_command_or_control_pressed():
			refazer()
			return
		match (e as InputEventKey).keycode:
			KEY_Q: rodar_vista(-PI / 4.0)
			KEY_E: rodar_vista(PI / 4.0)
			KEY_HOME: ver_tudo()
			KEY_R: _girar_selecao()
			KEY_C: alternar_camera()
			KEY_ENTER, KEY_KP_ENTER: confirmar()
			KEY_BACKSPACE: cancelar()
			KEY_DELETE: _vender_selecao()
			KEY_ESCAPE, KEY_O:
				get_viewport().set_input_as_handled()  # senão a mesma tecla chega na loja: reabria a obra ou abria a pausa
				if (e as InputEventKey).keycode == KEY_ESCAPE and (plano.existe() or pincel.existe() or pincel_patio.existe() or _sel != null):
					cancelar()  # Esc sai primeiro do que está pela metade
				else:
					fechar()


## WASD e setas andam com a vista (o botão do meio arrasta).
func _andar_no_teclado(delta: float) -> void:
	var d := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if d != Vector2.ZERO:
		_arrastar_vista(-d.normalized() * 620.0 * delta)


func vista_de_cima() -> bool:
	return inclinacao > deg_to_rad((INCLINADA + DE_CIMA) / 2.0)


## Inclinada <-> de cima, deslizando. (No computador o botão direito continua inclinando livre.)
func alternar_camera() -> void:
	var para := deg_to_rad(INCLINADA if vista_de_cima() else DE_CIMA)
	_parar_camera()
	var meio := area_livre().get_center()
	var preso := _chao(meio)
	_tw_camera = create_tween()
	_tw_camera.tween_method(func(a: float):
		inclinacao = a
		_atualizar_camera()
		_segurar_chao(preso, _chao(meio)), inclinacao, para, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Tema.por_icone(_bt_camera, "camera_cima" if para > deg_to_rad(70.0) else "camera_inclinada")
	Visuais.tocar("camera_troca")


func _girar_vista(a: float) -> void:
	giro += a
	_atualizar_camera()
	aconteceu.emit("giro")


var _giro_para := 0.0


## Os botões (e Q/E) giram em volta do que está no meio da parte livre da tela: a loja roda no lugar, sem fugir da vista.
func rodar_vista(a: float) -> void:
	var rodando := _tw_camera != null and _tw_camera.is_valid() and _tw_camera.has_meta("giro")
	_giro_para = (_giro_para if rodando else giro) + a  # dois toques seguidos somam
	_parar_camera()
	var meio := area_livre().get_center()
	var preso := _chao(meio)
	var por := func(g: float):
		giro = g
		_atualizar_camera()
		_segurar_chao(preso, _chao(meio))
	if _sem_animar():
		por.call(_giro_para)
	else:
		_tw_camera = create_tween()
		_tw_camera.set_meta("giro", true)
		_tw_camera.tween_method(por, giro, _giro_para, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	aconteceu.emit("giro")


## Dois dedos: abrir aproxima, fechar afasta, girar os dedos gira a loja, andar com os dois arrasta. O pedaço de chão que
## estava embaixo de cada dedo continua embaixo dele; é daí que saem o zoom, o giro e o arraste, os três juntos.
## Roda uma vez por quadro, com os dois dedos já no lugar novo (o celular manda vários toques por quadro).
func _pincar() -> void:
	var ids := _toques.keys()
	var antes := _toques_antes
	if ids.size() < 2 or not antes.has(ids[0]) or not antes.has(ids[1]):
		_comecar_pinca()
		return
	var a1: Vector2 = _toques[ids[0]]
	var b1: Vector2 = _toques[ids[1]]
	if a1 == antes[ids[0]] and b1 == antes[ids[1]]:
		return
	var a := _chao(antes[ids[0]])
	var b := _chao(antes[ids[1]])
	var na := _chao(a1)
	var nb := _chao(b1)
	_toques_antes = _toques.duplicate()
	if Vector3.INF in [a, b, na, nb] or a1.distance_to(b1) < 20.0:
		return
	var era := Vector2(b.x - a.x, b.z - a.z)
	var ficou := Vector2(nb.x - na.x, nb.z - na.z)
	if era.length() < 0.01 or ficou.length() < 0.01:
		return
	var de := distancia
	distancia = clampf(distancia * clampf(era.length() / ficou.length(), 0.5, 2.0), ZOOM_MIN, ZOOM_MAX)
	# quem só quer aproximar sempre torce um pouco os dedos: a loja só gira depois de uma torcida de verdade
	var torceu := era.angle_to(ficou)
	_torcida += torceu
	if not _girando and absf(_torcida) > TORCIDA:
		_girando = true
		torceu = 0.0
	if _girando:
		giro += torceu
	_atualizar_camera()
	_segurar_chao((a + b) / 2.0, (_chao(a1) + _chao(b1)) / 2.0)
	if _girando and absf(torceu) > 0.001:
		aconteceu.emit("giro")
	elif not is_equal_approx(de, distancia):
		aconteceu.emit("zoom")


const TORCIDA := 0.22  # rad
var _toques_antes := {}  # onde os dedos estavam no quadro passado
var _torcida := 0.0
var _girando := false


## Encostou ou tirou um dedo: a pinça recomeça dali, sem pulo.
func _comecar_pinca() -> void:
	_toques_antes = _toques.duplicate()
	_torcida = 0.0
	_girando = false
	if _toques.size() >= 2:
		_cancelar_arraste()


## Anda com a vista até o ponto `p` do chão aparecer onde agora aparece `q`.
func _segurar_chao(p: Vector3, q: Vector3) -> void:
	if p.is_finite() and q.is_finite():
		alvo += Vector3(p.x - q.x, 0, p.z - q.z).limit_length(8.0)
		_atualizar_camera()


func _cancelar_arraste() -> void:
	if _arrastando_peca and _sel != null:
		_levar_sel(_sel_xf_antes)
		_validar_sel()
		_arrastando_peca = false
	if ferramenta in ["parede", "comodo"] and _inicio_chao != Vector3.INF:
		plano.voltar()
		_mostrar_plano()
	_embaixo = null
	pincel.soltar()
	pincel_patio.soltar()
	_inicio_chao = Vector3.INF
	_arrastou = true  # soltar os dedos depois do gesto não é um toque


# --- Toque: começa, arrasta, solta -------------------------------------------------------

func _chao(tela: Vector2) -> Vector3:
	var o := cam.project_ray_origin(tela)
	var n := cam.project_ray_normal(tela)
	if absf(n.y) < 0.001:
		return Vector3.INF
	var t := (altura() - o.y) / n.y
	return o + n * t if t > 0.0 else Vector3.INF


## O que se vê neste ponto da tela. A parede é desenhada baixa, mas a colisão dela tem 3 m: por isso o raio atravessa a
## colisão e confere com o tamanho que aparece. Sem isto, tocar no topo da parede acertava o ar em cima dela.
func _raio_na_vista(tela: Vector2) -> Dictionary:
	var o := cam.project_ray_origin(tela)
	var ate := o + cam.project_ray_normal(tela) * 200.0
	var q := PhysicsRayQueryParameters3D.create(o, ate, 1 | Construcao.CAMADA_MOVEL)
	var fora: Array[RID] = [loja.jogador.get_rid()]
	var parede := {}  # a parede baixa mais perto que o raio acerta de verdade
	while true:
		q.exclude = fora
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		var n: Node = hit.get("collider")
		if n is ObjetoLoja and (n.has_meta("obra_some") or _eh_parede(n)):
			fora.append((n as ObjetoLoja).get_rid())
			if not n.has_meta("obra_some"):
				var baixo := _na_parede_baixa(n, o, ate)
				if not baixo.is_empty() and (parede.is_empty() or o.distance_squared_to(baixo["position"]) < o.distance_squared_to(parede["position"])):
					parede = baixo
			continue
		if parede.is_empty() or (not hit.is_empty() and o.distance_squared_to(hit["position"]) < o.distance_squared_to(parede["position"])):
			return hit
		return parede
	return {}


## Onde o raio acerta a parede do tamanho que ela aparece (na porta, a folha fica em pé).
func _na_parede_baixa(p: ObjetoLoja, de: Vector3, ate: Vector3) -> Dictionary:
	var xf := p.global_transform
	var alto := 2.4 if p is PortaParede and not p is JanelaParede else p.tamanho.y * BAIXA + 0.02
	var caixa := AABB(Vector3(-p.tamanho.x / 2.0, 0, -p.tamanho.z / 2.0), Vector3(p.tamanho.x, alto, p.tamanho.z))
	var a := xf.affine_inverse() * de
	var onde: Variant = caixa.intersects_segment(a, xf.affine_inverse() * ate)
	if onde == null:
		return {}
	var c: Vector3 = onde
	var normal := Vector3.UP
	if c.y < alto - 0.001:
		normal = Vector3(0, 0, signf(c.z)) if absf(absf(c.z) - p.tamanho.z / 2.0) < 0.001 else Vector3(signf(c.x), 0, 0)
	return {"position": xf * c, "normal": xf.basis.orthonormalized() * normal, "collider": p}


## A peça tocada que serve (`vale`: Callable(peça) -> bool). Parede e porta são finas (de cima, poucos pixels): se o dedo caiu
## do lado, vale a mais perto dele.
func _peca_tocada(tela: Vector2, vale: Callable) -> ObjetoLoja:
	var p := _peca_no(tela)
	if p != null and vale.call(p):
		return p
	var d := 26.0 if Jogo.usar_toque() else 8.0
	for o in loja.pecas:
		if not Paredes.eh(o) or absf(o.position.y - altura()) > 0.3 or not vale.call(o):
			continue
		var lado: Vector3 = o.global_basis.x.normalized() * (o.tamanho.x / 2.0)
		var meio: Vector3 = o.global_position + Vector3(0, 3.0 * BAIXA * 0.8, 0)
		if cam.is_position_behind(meio):
			continue
		var perto := Geometry2D.get_closest_point_to_segment(tela, cam.unproject_position(meio - lado), cam.unproject_position(meio + lado)).distance_to(tela)
		if perto < d:
			d = perto
			p = o
	return p


func _alcas_na_tela() -> Array:
	return plano._pontos().map(func(a): return cam.unproject_position(a[0] + Vector3(0, PlanoObra.ALTO + 0.05, 0)))


## Serve pra ferramenta de agora?
func _serve(p: ObjetoLoja) -> bool:
	match ferramenta:
		"porta": return Paredes.eh_vao(p.id_peca) or (_sel != null and (p.id_peca == "parede" and Paredes.eh(p) or p.id_peca in Loja.CASCA))
		"apagar": return p.id_peca == "parede" or Paredes.eh_vao(p.id_peca)
	return bool(Dados.peca(p.id_peca).get("movel", false))


static func _dono(hit: Dictionary) -> ObjetoLoja:
	var n: Node = hit.get("collider")
	while n != null and not n is ObjetoLoja:
		n = n.get_parent()
	return n as ObjetoLoja


func _peca_no(tela: Vector2) -> ObjetoLoja:
	var hit := _raio_na_vista(tela)
	var n: Node = _dono(hit)
	var o0 := cam.project_ray_origin(tela)
	var q0 := PhysicsRayQueryParameters3D.create(o0, o0 + cam.project_ray_normal(tela) * 200.0, 2)
	# a vassoura e o balde são o que se vê do canto da limpeza: tocar neles escolhe o canto inteiro. A caixa de
	# colisão do vizinho (pia) é mais gorda que o desenho: a ferramenta logo atrás da borda dela ganha.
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
	_embaixo = null
	_segurando = 0.0
	match ferramenta:
		"mover", "porta":
			var p := _peca_tocada(tela, _serve)
			if _sel != null and (p == _sel or _pega_sel(tela)):
				_agarrar()
			elif _da_pra_pegar(p):
				_embaixo = p
		"parede", "comodo":
			plano.guardar()
			_desloc = Vector3.ZERO
			var alca := plano.pegar_alca(tela)
			if not alca.is_empty() and _inicio_chao != Vector3.INF:
				_desloc = alca[0] - _inicio_chao  # a bolinha vai com o dedo, sem pular
				_inicio_chao = alca[1]  # e a ponta oposta fica onde está
				aconteceu.emit("alca")


## A peça escolhida vem com o dedo (ou o mouse) a partir de agora.
func _agarrar() -> void:
	_arrastando_peca = true
	_sel_xf_antes = _sel.global_transform
	_desloc = _sel.global_position - _inicio_chao
	_desloc.y = 0.0


## Dá pra levar esta peça direto, sem escolher antes? Parede não (sairia do lugar sem querer); na ferramenta Portas, só porta.
func _da_pra_pegar(p: ObjetoLoja) -> bool:
	if p == null or p == _sel or p.id_peca == "parede" or not Dados.peca(p.id_peca).get("movel", false) or (_sel != null and _sel.has_meta("provisoria")):
		return false
	return ferramenta == "mover" or Paredes.eh_vao(p.id_peca)


## Escolhe a peça e já sai arrastando.
func _pegar_embaixo() -> void:
	var p := _embaixo
	_embaixo = null
	if is_instance_valid(p) and _escolher_peca(p):
		_agarrar()


## No celular o dedo que arrasta em cima de um móvel anda com a vista. Parou um instante em cima dele, ele vem junto.
func _segurar_peca(delta: float) -> void:
	if _embaixo == null or _arrastou or _toques.size() != 1:
		return
	_segurando += delta
	if _segurando >= SEGURAR:
		_pegar_embaixo()
		_arrastou = true  # soltar sem arrastar deixa a peça escolhida
		Input.vibrate_handheld(25)
		if _sel != null and _sel.visual != null:
			Efeitos.pulinho(_sel.visual, 0.08)


## Começou o arraste em cima da marca da peça escolhida (ou bem perto dela na tela)? Ela vem junto, mesmo que o dedo não
## tenha acertado o desenho: peça fina (porta de lado, luminária) é difícil de pegar no celular.
func _pega_sel(tela: Vector2) -> bool:
	if cam.unproject_position(_sel.global_position + Vector3(0, 0.3, 0)).distance_to(tela) < 40.0:
		return true
	return _inicio_chao != Vector3.INF \
		and Construcao._dentro(_inicio_chao, _sel.global_position, Vector2(_sel.tamanho.x, _sel.tamanho.z) / 2.0 + Vector2.ONE * 0.25, _sel.rotation.y)


func _mover(tela: Vector2, rel: Vector2) -> void:
	if tela.distance_to(_inicio_toque) > 12.0:
		_arrastou = true
	if not _arrastou:
		return
	var chao := _chao(tela)
	if _embaixo != null:  # mouse, ou porta na ferramenta de portas: pegou e arrastou, sem escolher antes
		if _toques.is_empty() or ferramenta == "porta":
			_pegar_embaixo()
		_embaixo = null
	match ferramenta:
		"mover", "porta":
			if _arrastando_peca and _sel != null and chao != Vector3.INF:
				_arrastar_peca(chao + _desloc)
				return
		"parede", "comodo":
			if _inicio_chao != Vector3.INF and chao != Vector3.INF:
				plano.pronto = false
				plano.definir(ferramenta, _inicio_chao, chao + _desloc)
				_mostrar_plano()
				return
		"piso":
			if _inicio_chao != Vector3.INF and chao != Vector3.INF:
				pincel.arrastar(_inicio_chao, chao, piso)
				_mostrar_piso()
				return
		"patio":
			if _inicio_chao != Vector3.INF and chao != Vector3.INF:
				pincel_patio.arrastar(_inicio_chao, chao)
				_mostrar_patio()
				return
	_segurar_chao(_chao(tela - rel), chao)
	aconteceu.emit("vista")


func _terminar(tela: Vector2) -> void:
	var chao := _chao(tela)
	_embaixo = null
	if not _arrastou:
		_tocar(tela)
	else:
		match ferramenta:
			"mover", "porta":
				if _arrastando_peca:
					_arrastando_peca = false  # fica na prévia (verde ou vermelha) até confirmar ou cancelar
					aconteceu.emit("arrastou")
			"parede", "comodo":
				if _inicio_chao != Vector3.INF and plano.existe() and plano.trechos.is_empty():
					var curto := plano.motivo  # arraste curto demais não apaga o que já estava desenhado
					plano.voltar()
					_mostrar_plano()
					_dizer(Dados.t(curto), "erro", 3.0)
					aconteceu.emit("toque")
				elif _inicio_chao != Vector3.INF and plano.existe():
					plano.soltar()  # fica desenhado, com as bolinhas de ajuste, até confirmar ou cancelar
					_mostrar_plano()
					aconteceu.emit("plano")
			"piso":
				if pincel.existe():
					aconteceu.emit("piso_escolhido")
	pincel.soltar()
	_inicio_chao = Vector3.INF


## Toque rápido (sem arrastar): escolhe peça, demole ou pinta. Com uma porta na mão, tocar numa parede leva a porta pra lá.
func _tocar(tela: Vector2) -> void:
	match ferramenta:
		"mover", "porta":
			var p := _peca_tocada(tela, _serve)
			if _sel != null and p != null and p != _sel and (p.id_peca == "parede" or p.id_peca in Loja.CASCA) and Paredes.eh_abertura(_sel.id_peca):
				var t := Paredes.trecho(p) if p.id_peca == "parede" else Paredes.trecho_casca(loja, p.id_peca)
				var c := _chao(tela)
				_arrastar_peca(Paredes.ponto(t, clampf(c.x if t["em_x"] else c.z, t["a"], t["b"])))
				aconteceu.emit("arrastou")
				return
			if p != null and Dados.peca(p.id_peca).get("movel", false):
				if p != _sel:
					_escolher_peca(p)
			elif _sel != null and not _sel_nova:
				_soltar_selecao(false)
		"apagar":
			var p2 := _peca_tocada(tela, _serve)
			if p2 != null:
				_apagar_parede(p2)
		"tinta":
			_pintar_no(tela)
		"piso":
			var c := _chao(tela)
			if c != Vector3.INF and piso != "":
				pincel.tocar(c, piso)
				Visuais.tocar("pop_ui", -10.0)
				_mostrar_piso()
				if pincel.existe():
					aconteceu.emit("piso_escolhido")
		"patio":
			var c := _chao(tela)
			if c != Vector3.INF:
				pincel_patio.tocar(c)
				Visuais.tocar("pop_ui", -10.0)
				_mostrar_patio()
		"parede", "comodo":
			aconteceu.emit("toque")  # tocou sem arrastar: a aula explica


## Escolhe a peça tocada. Falso = não dá agora (e a faixa diz por quê).
func _escolher_peca(p: ObjetoLoja) -> bool:
	if _sel != null and _sel.has_meta("provisoria"):
		return false  # a porta nova ainda está sendo posta: só Confirmar ou Cancelar saem dela
	_soltar_selecao(false)
	if not is_instance_valid(p) or p.is_queued_for_deletion():
		return false  # soltar a de antes emendou a parede que era esta
	var uso := RegrasObra.motivo_uso(loja, p)
	if uso != "":
		_avisar_ocupado(p, uso)
		return false
	if ferramenta == "porta" and not Paredes.eh_vao(p.id_peca):
		_dizer(_dica("obra_dica_porta"))
		return false
	_painel.visible = false
	_selecionar(p, false)
	Visuais.tocar("pop_ui", -8.0)
	aconteceu.emit("escolheu")
	return true


## Mouse em cima (no computador): a peça que o clique vai pegar acende de leve.
func _passar(tela: Vector2) -> void:
	var p: ObjetoLoja = null
	if ferramenta in ["mover", "porta", "apagar"] and _sel == null:
		p = _peca_tocada(tela, _serve)
		if p != null and not _serve(p):
			p = null
	if p == _sob_mouse:
		return
	if is_instance_valid(_sob_mouse) and _sob_mouse != _sel and _sob_mouse != _culpado:
		_cobrir(_sob_mouse, null)
	_sob_mouse = p
	if p != null:
		_cobrir(p, _mat_ruim if ferramenta == "apagar" else _mat_toque)


static func _cobrir(o: ObjetoLoja, mat: Material) -> void:
	for g in o.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).material_overlay = mat


## A peça que está no caminho acende em vermelho enquanto atrapalha.
func _marcar(o: ObjetoLoja) -> void:
	if o == _culpado:
		return
	if is_instance_valid(_culpado) and _culpado != _sel:
		_cobrir(_culpado, null)
	_culpado = o
	if o != null and o != _sel:
		_cobrir(o, _mat_ruim)


# --- Mover: escolher, arrastar, girar, vender ---------------------------------------------

func _selecionar(p: ObjetoLoja, nova: bool) -> void:
	_sob_mouse = null
	_sel = p
	_sel_nova = nova
	_mudou_sel = nova
	if not nova:
		_foto_sel = HistoricoObra.foto(loja)
		_valor_sel = 0.0
	_sel_xf_antes = p.global_transform
	_sel_xf_inicio = p.global_transform
	_sel_apoiados = []
	_sel_de_onde = Paredes.trecho(p) if Paredes.eh_abertura(p.id_peca) and not nova else {}
	p.set_meta("em_obra", true)  # cliente nenhum escolhe esse lugar enquanto isso (Loja.reservar_assento)
	if not _eh_parede(p):
		var meia := Vector2(p.tamanho.x, p.tamanho.z) / 2.0
		for o in loja.pecas:
			if o != p and is_instance_valid(o) and o.position.y > 0.05 and o.position.y <= p.tamanho.y + 0.05 \
					and Construcao._dentro(o.global_position, p.global_position, meia, p.rotation.y):
				_sel_apoiados.append(o)
	_validar_sel()
	_mostrar_acoes(true)


## Pincel: cor e material de cada parte do móvel escolhido. Some o verde de cima pra ver a cor de verdade.
func abrir_cores() -> void:
	if _sel == null:
		return
	if not _sel_ok or _sel.has_meta("provisoria"):
		_dizer(Dados.t("obra_cor_lugar"), "erro", 3.0)
		return
	if _sel_nova or not _sel.global_transform.is_equal_approx(_sel_xf_inicio):
		_confirmar_peca()
	for g in _sel.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).material_overlay = null
	_mostrar_acoes(false)
	var v := _limpar_painel()
	var p := PainelAcabamento.new().montar(loja, _sel)
	p.fechar.connect(_soltar_selecao.bind(false))
	v.add_child(p)
	_dizer(Dados.t("obra_dica_cor"))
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
		var c := loja.construcao
		c.objeto = _sel
		if Paredes.eh_abertura(_sel.id_peca):
			c.tamanho = _sel.tamanho
			c._de_onde = _sel_de_onde
			xf = c.pose_abertura(ponto, _sel.rotation.y, altura())
			c._de_onde = {}
		else:
			xf = Paredes.pose(loja, ponto, _sel.rotation.y, _sel.tamanho.x, altura(), _sel)
			xf.origin.y = altura()
		c.objeto = null
	elif _sel is Escada or _sel is Elevador:
		xf = loja.encaixar_escada(Transform3D(_sel.global_transform.basis, ponto), _sel.id_peca)
	elif Dados.peca(_sel.id_peca).get("na_parede", false):
		var r := loja.retangulo_lote()  # quadro: a parede mais perto do dedo, por dentro
		var dentro := Vector3(clampf(ponto.x, r.position.x, r.end.x), 0, clampf(ponto.z, r.position.y, r.end.y))
		var f := Paredes.face(loja, dentro, _sel.tamanho.x, _sel.tamanho.z, altura())
		if f.is_empty():
			return
		xf = Transform3D(Basis(Vector3.UP, f["giro"]), f["pos"])
	else:
		var emenda := loja.encaixe_da_peca(_sel.id_peca, ponto, _sel.rotation.y, 0.06)
		ponto.x = snappedf(ponto.x, PASSO)
		ponto.z = snappedf(ponto.z, PASSO)
		ponto.y = altura()
		xf = emenda if emenda != Transform3D() else loja.construcao.encostado(_sel.id_peca, _sel.tamanho, ponto, altura(), [_sel] + _sel_apoiados)
		if xf == Transform3D():
			xf = Transform3D(_sel.global_transform.basis, ponto)
		else:
			xf.origin.y = altura()
	if xf.is_equal_approx(antes):
		return
	_levar_sel(xf)
	_validar_sel()
	if _arrastando_peca:
		Visuais.tocar("pop_ui", -18.0)
	_deslizar(antes)


## O desenho escorrega até o encaixe novo em vez de pular (a peça já está lá: é só o visual).
func _deslizar(antes: Transform3D) -> void:
	if Acesso.calma or _sel.visual == null or DisplayServer.get_name() == "headless":
		return
	var v := _sel.visual
	var base: Vector3 = v.get_meta("base_obra", v.position)
	v.set_meta("base_obra", base)
	var velho: Tween = v.get_meta("tween_obra", null)
	if velho != null:
		velho.kill()
	var falta := _sel.global_transform.basis.inverse() * (antes.origin - _sel.global_position)
	v.position = base + (falta + (v.position - base)).limit_length(1.2)
	var tw := v.create_tween()
	v.set_meta("tween_obra", tw)
	tw.tween_property(v, "position", base, 0.1).set_ease(Tween.EASE_OUT)


func _parar_deslize(o: ObjetoLoja) -> void:
	if o.visual == null or not o.visual.has_meta("base_obra"):
		return
	(o.visual.get_meta("tween_obra") as Tween).kill()
	o.visual.position = o.visual.get_meta("base_obra")
	o.visual.remove_meta("base_obra")
	o.visual.remove_meta("tween_obra")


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
	c._de_onde = _sel_de_onde
	c.encaixe = {}
	var motivo := c.validar(_sel.global_transform)
	var parado := not _sel_nova and _sel.global_transform.is_equal_approx(_sel_xf_inicio)
	if parado:
		motivo = ""  # onde já estava, sempre pode ficar
	_sel_ok = motivo == ""
	if Paredes.eh_abertura(_sel.id_peca):
		plano.abertura(c.encaixe, _sel, _sel_de_onde) if not parado else plano.limpar_abertura()
	elif _sel.id_peca == "parede" and not _sel_nova:
		if parado:
			plano.limpar_abertura()
		else:
			plano.vao(Paredes.completar(Paredes.trecho_de(_sel_xf_inicio.origin, _sel_xf_inicio.basis.get_euler().y, _sel.tamanho.x)))
	_marcar(c.culpado if not _sel_ok else null)
	if not _sel_ok:
		_dizer(texto_motivo(motivo, c.culpado), "erro")
	elif parado:
		_dizer(_dica("obra_dica_sel_porta" if Paredes.eh_vao(_sel.id_peca) else "obra_dica_mover_sel"), "escolhido")
	elif Paredes.eh_abertura(_sel.id_peca):
		_dizer(_dica("obra_porta_cabe"), "cabe")
	elif _sel.id_peca == "parede" and not _sel_nova:
		_dizer(Dados.t("obra_deixa_vao"), "cabe")
	else:
		_dizer(_dica("obra_cabe"), "cabe")
	c.objeto = null
	c.id = ""
	c.apoiados = []
	c._de_onde = {}
	_pintar_sel(_sel_ok)


## O motivo com o nome de quem está no caminho.
func texto_motivo(motivo: String, culpado: ObjetoLoja = null) -> String:
	var t := Dados.t(motivo)
	if culpado != null and is_instance_valid(culpado) and Dados.peca(culpado.id_peca).get("movel", false) and not Paredes.eh(culpado):
		t += " · " + Dados.t("obra_tire_antes", {"nome": loja.construcao.nome_peca(culpado.id_peca)})
	return t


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


## Botão girar: 90° por toque, ainda na prévia. A porta vira de lado (180°) e a parede troca de eixo.
func _girar_selecao() -> void:
	if _sel == null:
		return
	if Dados.peca(_sel.id_peca).get("na_parede", false):  # quadro não gira: vai pra outra face, na parede do lado
		_virar_quadro()
		return
	var xf := Transform3D(_sel.global_transform.basis.rotated(Vector3.UP, PI if Paredes.eh_abertura(_sel.id_peca) else PI / 2.0), _sel.global_position)
	if _sel.id_peca == "parede":
		xf = Paredes.pose(loja, xf.origin, xf.basis.get_euler().y, _sel.tamanho.x, altura(), _sel)
		xf.origin.y = altura()
	_levar_sel(xf)
	_validar_sel()
	Visuais.tocar("camera_troca", -8.0)
	aconteceu.emit("girou")


## O quadro escolhido vai pro outro lado da mesma parede; sem outro lado, fica onde está.
func _virar_quadro() -> void:
	var costas := -_sel.global_basis.z
	var f := Paredes.face(loja, _sel.global_position + costas * (_sel.tamanho.z + 0.2), _sel.tamanho.x, _sel.tamanho.z, altura(), 0.4)
	if f.is_empty() or (f["n"] as Vector3).dot(costas) < 0.9:
		_tremer()
		return
	_levar_sel(Transform3D(Basis(Vector3.UP, f["giro"]), f["pos"]))
	_validar_sel()
	Visuais.tocar("camera_troca", -8.0)
	aconteceu.emit("girou")


## Confirmar e Cancelar valem pro que estiver pela metade: o plano de parede/cômodo ou a peça escolhida.
func confirmar() -> void:
	if pincel.existe():
		confirmar_piso()
	elif pincel_patio.existe():
		confirmar_patio()
	elif plano.existe():
		confirmar_plano()
	else:
		confirmar_selecao()


func cancelar() -> void:
	if pincel.existe():
		pincel.limpar()
		_mostrar_acoes(false)
		Visuais.tocar("obra_cancela")
		_dizer(Dados.t("obra_cancelado"), "cancelado")
		aconteceu.emit("cancelou")
	elif pincel_patio.existe():
		pincel_patio.limpar()
		_mostrar_acoes(false)
		Visuais.tocar("obra_cancela")
		_dizer(Dados.t("obra_cancelado"), "cancelado")
		aconteceu.emit("cancelou")
	elif plano.existe():
		plano.limpar()
		_marcar(null)
		_mostrar_acoes(false)
		Visuais.tocar("obra_cancela")
		_dizer(Dados.t("obra_cancelado"), "cancelado")
		aconteceu.emit("cancelou")
	else:
		cancelar_selecao()


## Botão Confirmar (ou Enter): a peça fica onde está a prévia e vai pro save.
func confirmar_selecao() -> void:
	if _sel == null:
		return
	_validar_sel()  # confere de novo: alguém pode ter entrado na frente
	if not _sel_ok:
		Visuais.tocar("moveis_ocupado")
		_tremer()
		return
	var o := _sel
	var nova := _sel_nova
	var andou := nova or _mudou_sel or not o.global_transform.is_equal_approx(_sel_xf_inicio)
	if o.has_meta("provisoria"):
		if _valor_sel > 0.0 and not Jogo.gastar(_valor_sel, "compras"):  # a porta se paga ao instalar
			_dizer(Dados.t("obra_sem_dinheiro"), "erro")
			return
		Visuais.tocar("comprou")
	else:
		Visuais.tocar("obra_confirma")
	if not o.global_transform.is_equal_approx(_sel_xf_inicio) or o.has_meta("provisoria"):
		_confirmar_peca()
	_soltar_selecao(false)
	if o.visual != null and andou:
		Efeitos.pulinho(o.visual, 0.1)
	_dizer(Dados.t("obra_feito_porta" if Paredes.eh_vao(o.id_peca) else "obra_feito"), "feito")
	if andou:
		aconteceu.emit("porta" if Paredes.eh_vao(o.id_peca) and nova else ("moveu_porta" if Paredes.eh_vao(o.id_peca) else ("comprou" if nova else "moveu")))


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
	_dizer(Dados.t("obra_cancelado"), "cancelado")
	aconteceu.emit("cancelou")


## Móvel em uso: diz por quê e pisca em vermelho (ele volta a poder quando desocupar).
func _avisar_ocupado(p: ObjetoLoja, motivo: String) -> void:
	_dizer(Dados.t(motivo, {"nome": loja.construcao.nome_peca(p.id_peca)}), "erro", 4.0)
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
	_parar_deslize(_sel)
	if Paredes.eh_abertura(_sel.id_peca):
		_instalar_sel()
	for o in [_sel] + _sel_apoiados:
		loja._atualizar_dados_peca(o)
	_sel_xf_antes = _sel.global_transform
	_sel_xf_inicio = _sel.global_transform
	_sel_nova = false
	_mudou_sel = true
	Efeitos.poeira(loja, _sel.global_position)
	loja.layout_mudou()


## A porta entra de verdade: a parede abre no lugar novo, fecha no antigo, e a porta pega a cor da parede.
func _instalar_sel() -> void:
	var c := loja.construcao
	plano.limpar_abertura()
	c.objeto = _sel
	c.tamanho = _sel.tamanho
	c._de_onde = _sel_de_onde
	c.pose_abertura(_sel.global_position, _sel.rotation.y, altura())
	if c.encaixe.get("motivo", "x") == "":
		var cor := c.instalar_abertura(c.encaixe)
		if _sel.has_meta("provisoria"):
			_sel.remove_meta("provisoria")
			(loja.layout["pecas"] as Array).append(_sel.get_meta("dados"))
		Paredes.vestir(loja, _sel, cor)
		_sel_de_onde = Paredes.trecho(_sel)
	c.objeto = null
	c._de_onde = {}
	c.encaixe = {}
	_baixar_todas()


func _soltar_selecao(fechando: bool) -> void:
	_marcar(null)
	plano.limpar_abertura()
	if _sel == null or not is_instance_valid(_sel):
		_sel = null
		return
	_parar_deslize(_sel)
	_sel.remove_meta("em_obra")
	var mexeu := not _sel.global_transform.is_equal_approx(_sel_xf_inicio)
	if _sel.has_meta("provisoria"):  # porta que não foi confirmada: nem chegou a ser paga
		loja.pecas.erase(_sel)
		_sel.queue_free()
		_mudou_sel = false
	elif _sel_nova and not _sel_ok:
		_desfazer_compra()
		_mudou_sel = false
	elif not _sel_ok or (mexeu and Paredes.eh(_sel)):  # parede e porta só mudam no Confirmar: tocar fora não abre vão
		_levar_sel(_sel_xf_inicio)
	elif mexeu:
		_confirmar_peca()  # trocou de peça ou de ferramenta com a prévia verde: vale onde está
	if _mudou_sel and not _foto_sel.is_empty():
		historico.guardar(_foto_sel, _valor_sel)
	_foto_sel = {}
	_mudou_sel = false
	if _pegada != null:
		_pegada.visible = false
	_cobrir(_sel, null)
	_sel = null
	_sel_de_onde = {}
	_sel_apoiados = []
	if not fechando:
		_painel.visible = false
		_mostrar_acoes(false)
		_dizer_dica()


## Quanto volta ao tirar a peça da loja.
func valor_de(p: ObjetoLoja, inteiro := false) -> float:
	if bool((p.get_meta("dados", {}) as Dictionary).get("gratis", false)):
		return 0.0
	var cheio := float(cfg().get("preco_parede", 60)) * p.tamanho.x if p.id_peca == "parede" else float(Dados.peca(p.id_peca).get("preco", 0))
	return roundf(cheio * (1.0 if inteiro else 0.5))


func _vender_selecao() -> void:
	if _sel == null:
		return
	if _sel.has_meta("provisoria"):
		cancelar_selecao()
		return
	var motivo := _motivo_nao_vender(_sel)
	if motivo != "":
		_dizer(Dados.t(motivo), "erro", 3.0)
		_tremer()
		return
	var o := _sel
	var valor := valor_de(o, _sel_nova)
	var antes := _foto_sel
	var nova := _sel_nova
	_levar_sel(_sel_xf_inicio)
	_marcar(null)
	plano.limpar_abertura()
	_tirar(o)
	Jogo.receber(valor, "moveis")
	if not nova:
		historico.guardar(antes, -valor)
	_foto_sel = {}
	_mudou_sel = false
	_sel = null
	_sel_de_onde = {}
	_sel_apoiados = []
	if _pegada != null:
		_pegada.visible = false
	_mostrar_acoes(false)
	loja.layout_mudou()
	Visuais.tocar("caixa_dinheiro", -6.0)
	_dizer(Dados.t("venda_feita", {"nome": loja.construcao.nome_peca(o.id_peca), "valor": Dados.reais(valor)}), "feito")
	aconteceu.emit("tirou")


## Tira a peça. Porta: o lugar dela volta a ser parede, na mesma cor.
func _tirar(o: ObjetoLoja) -> void:
	var abertura := Paredes.eh_abertura(o.id_peca)
	var t := Paredes.trecho(o)
	var cor := Paredes.tintas(o)
	Efeitos.poeira(loja, o.global_position)
	_remover(o)
	if abertura:
		Paredes.fechar_lugar(loja, t, cor)
		_baixar_todas()


# --- Portas -------------------------------------------------------------------------------

## Modelos à venda, do mais barato pro mais caro.
static func modelos_de_porta() -> Array:
	return _modelos(Paredes.eh_porta)


static func modelos_de_janela() -> Array:
	return _modelos(Paredes.eh_janela)


static func _modelos(vale: Callable) -> Array:
	var r := (Dados.construcao["pecas"] as Dictionary).keys().filter(func(id): return vale.call(id) and not Dados.peca(id).get("unica", false))
	r.sort_custom(func(a, b): return float(Dados.peca(a).get("preco", 0)) < float(Dados.peca(b).get("preco", 0)))
	return r


## Escolheu um modelo na prateleira: troca a porta escolhida ou começa a pôr uma nova.
func escolher_porta(id: String) -> void:
	if not Jogo.movel_liberado(id):
		return
	if _sel != null and Paredes.eh_vao(_sel.id_peca) and not _sel.has_meta("provisoria"):
		if trocar_porta(id):
			_painel.visible = false
	else:
		var onde: Variant = _sel.global_position if _sel != null and _sel.has_meta("provisoria") else null
		_soltar_selecao(false)
		if comecar_porta(id, onde):
			_painel.visible = false
			aconteceu.emit("modelo")


## Porta nova na prévia, já no lugar livre mais perto (de `perto` ou do meio da tela). Só paga no Confirmar.
func comecar_porta(id: String, perto: Variant = null) -> bool:
	var preco := float(Dados.peca(id).get("preco", 0))
	var gratis := tutorial != null and tutorial.paga("porta", preco)
	if gratis:
		preco = 0.0
	if Jogo.dinheiro < preco:
		_dizer(Dados.t("obra_sem_dinheiro"), "erro", 3.0)
		return false
	var mira: Vector3 = perto if perto != null else _chao(get_viewport().get_visible_rect().size / 2.0)
	if mira == Vector3.INF:
		mira = alvo
	var lugar := Paredes.melhor_lugar(loja, mira, float(Dados.peca(id)["tamanho"][0]), altura(), giro)
	if lugar.is_empty():
		_dizer(Dados.t("obra_porta_faca_parede"), "erro", 4.0)
		return false
	_foto_sel = HistoricoObra.foto(loja)
	_valor_sel = preco
	var p: Vector3 = lugar["pos"]
	var obj := loja.colocar_peca({"id": id, "pos": [p.x, altura(), p.z], "giro": rad_to_deg(float(lugar["giro"]))})
	obj.set_meta("provisoria", true)
	if gratis:
		obj.get_meta("dados")["gratis"] = true
	_baixar(obj)
	_selecionar(obj, true)
	return true


## Troca o modelo da porta escolhida no mesmo lugar: paga a nova e recebe metade da antiga.
func trocar_porta(id: String) -> bool:
	if _sel == null or not Paredes.eh_vao(_sel.id_peca) or id == _sel.id_peca:
		return false
	_levar_sel(_sel_xf_inicio)
	var velha := _sel
	var antes := HistoricoObra.foto(loja)
	var de := Paredes.trecho(velha)
	var cor := Paredes.tintas(velha)
	var custo := float(Dados.peca(id).get("preco", 0)) - valor_de(velha)
	var enc := Paredes.encaixar(loja, velha.global_position, float(Dados.peca(id)["tamanho"][0]), altura(), velha, de)
	if enc["motivo"] == "" and Vector2(enc["pos"].x - velha.position.x, enc["pos"].z - velha.position.z).length() > 1.05:
		enc["motivo"] = "motivo_parede_curta"
	var na_frente := Paredes.na_frente(loja, enc, [velha]) if enc["motivo"] == "" and Paredes.eh_porta(id) else null
	if enc["motivo"] != "" or na_frente != null:
		_dizer(texto_motivo(enc["motivo"] if na_frente == null else "motivo_porta_bloqueada", na_frente), "erro", 4.0)
		_tremer()
		return false
	if Jogo.dinheiro < custo:
		_dizer(Dados.t("obra_sem_dinheiro"), "erro", 3.0)
		return false
	var virada := cos(velha.rotation.y - float(enc["giro"])) < 0.0
	_soltar_selecao(false)
	if custo >= 0.0:
		Jogo.gastar(custo, "compras")
	else:
		Jogo.receber(-custo, "moveis")
	Paredes.tirar(loja, velha)
	Paredes.fechar_lugar(loja, de, cor)
	cor = Paredes.abrir_lugar(loja, enc)
	var giro := rad_to_deg(float(enc["giro"]) + (PI if virada else 0.0))
	var d := {"id": id, "pos": [snappedf(enc["pos"].x, 0.001), snappedf(enc["pos"].y, 0.001), snappedf(enc["pos"].z, 0.001)], "giro": giro}
	d.merge(Paredes.tintas_da_entrada(cor, giro))
	d.erase("gratis")  # a parede pode ser da aula; a porta foi paga
	(loja.layout["pecas"] as Array).append(d)
	var nova := loja.colocar_peca(d)
	_baixar_todas()
	loja.layout_mudou()
	historico.guardar(antes, custo)
	Efeitos.poeira(loja, nova.global_position)
	Efeitos.pulinho(nova.visual, 0.1)
	Visuais.tocar("comprou")
	_selecionar(nova, false)
	_dizer(Dados.t("obra_trocou"), "feito")
	aconteceu.emit("trocou_porta")
	return true


func _motivo_nao_vender(p: ObjetoLoja) -> String:
	if not _sel_apoiados.is_empty():
		return "venda_tem_coisa_em_cima"
	if loja.essencial(p):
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
	if cat.is_empty() or not Jogo.movel_liberado(id):
		return false
	if Paredes.eh_vao(id):
		_soltar_selecao(false)
		return comecar_porta(id)
	if cat.has("limite") and loja.pecas.filter(func(o): return is_instance_valid(o) and o.id_peca == id).size() >= int(cat["limite"]):
		Eventos.avisar(Dados.t("cor_limite_peca", {"n": int(cat["limite"])}), "ruim")
		return false
	if not Jogo.gastar(float(cat.get("preco", 0)), "compras"):
		return false
	_soltar_selecao(false)
	_foto_sel = HistoricoObra.foto(loja)
	_valor_sel = float(cat.get("preco", 0))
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
	if _eh_parede(obj):
		_baixar(obj)
	_selecionar(obj, true)
	if not _nascer_emendada(id, centro):
		_arrastar_peca(centro)
	if not _sel_ok and id != "escada" and id != "elevador":
		_procurar_lugar(centro)
	if _sel_ok:
		_confirmar_peca()
		_sel_nova = true  # ainda dá pra desistir com reembolso enquanto estiver escolhida
	_mostrar_acoes(true)
	Visuais.tocar("comprou")
	return true


## Peça que se liga em outra (esteira) já nasce ligada, no primeiro lugar em que couber. false = não é dessas, ou nada coube.
func _nascer_emendada(id: String, centro: Vector3) -> bool:
	for xf: Transform3D in loja.lugares_da_nova(id, centro):
		_levar_sel(xf)
		_validar_sel()
		if _sel_ok:
			return true
	return false


## O meio da tela está ocupado: a peça nova vai pro lugar livre mais perto (em voltas de 0,5 m), em vez de nascer vermelha.
func _procurar_lugar(centro: Vector3) -> void:
	for volta in range(1, 13):
		var r := volta * 0.5
		var n := volta * 4
		for k in n:
			var a := TAU * k / n
			_arrastar_peca(centro + Vector3(snappedf(cos(a) * r, PASSO), 0, snappedf(sin(a) * r, PASSO)))
			if _sel_ok:
				return
	_arrastar_peca(centro)


# --- Paredes e cômodos --------------------------------------------------------------------

## Trechos ({em_x, linha, a, b, pos, giro, comp, estado}) de uma parede reta de a até b (o eixo mais comprido manda).
func _linha(a: Vector3, b: Vector3) -> Array:
	return Paredes.linha(loja, a, b, altura())


## As quatro paredes de um retângulo. As que já existem vêm com estado "tem".
func _perimetro(a: Vector3, b: Vector3) -> Array:
	return Paredes.comodo(loja, a, b, altura())


## Por que este trecho não pode ser construído ("" = pode). Quem está no caminho fica em loja.construcao.culpado.
func motivo_do_trecho(m: Dictionary) -> String:
	var c := loja.construcao
	c.objeto = null
	c.id = "parede"
	c.em_plano = true
	var t: Array = Dados.peca("parede")["tamanho"]
	c.tamanho = Vector3(float(m.get("comp", 1.0)), t[1], t[2])
	c.apoiados = []
	var motivo := c.validar(Transform3D(Basis(Vector3.UP, float(m["giro"])), m["pos"]))
	c.id = ""
	c.em_plano = false
	return motivo


func _modulo_cabe(m: Dictionary) -> bool:
	return str(m.get("estado", "nova")) == "tem" or motivo_do_trecho(m) == ""


## A faixa de cima e os botões acompanham o plano.
func _mostrar_plano() -> void:
	_mostrar_acoes(plano.pronto)
	_bt_confirmar.disabled = plano.motivo != ""
	_marcar(plano.culpado)
	if not plano.existe():
		_dizer_dica()
		return
	var tem := plano.trechos.any(func(t): return t["estado"] == "tem")
	if plano.motivo != "":
		_dizer(texto_motivo(plano.motivo, plano.culpado), "erro")
		return
	var custo := Dados.t("obra_custo_gratis", {"n": PlanoObra._num(plano.metros)}) if plano.custo <= 0.0 else Dados.t("obra_custo", {"n": PlanoObra._num(plano.metros), "v": "%.0f" % plano.custo})
	_dizer(custo + ("\n" + (Dados.t("obra_aproveita") if tem else _dica("obra_confirme")) if plano.pronto else ""), "cabe")


func confirmar_plano() -> void:
	if not plano.existe():
		return
	plano.avaliar()
	if plano.motivo != "":
		_mostrar_plano()
		Visuais.tocar("moveis_ocupado")
		_tremer()
		return
	var era := plano.tipo
	var mods := plano.trechos.duplicate()
	plano.limpar()
	_mostrar_acoes(false)
	if not _construir(mods, era == "comodo"):
		return
	Visuais.tocar("obra_confirma")
	if era == "comodo" and not mods.any(func(t): return t.has("obj") and is_instance_valid(t["obj"]) and Paredes.eh_vao(t["obj"].id_peca)):
		_dizer(Dados.t("obra_falta_porta"), "feito", 6.0)
		_piscar_botao("F_porta")
	else:
		_dizer(Dados.t("obra_feito_parede"), "feito")
	aconteceu.emit(era)


## Constrói os trechos novos de um plano: todos ou nenhum. Os que já têm parede ficam como estão.
func _construir(mods: Array, comodo: bool) -> bool:
	var novos := mods.filter(func(t): return str(t.get("estado", "nova")) == "nova")
	if novos.is_empty():
		return false
	for t in novos:
		var motivo := motivo_do_trecho(t)
		if motivo != "":
			_dizer(texto_motivo(motivo, loja.construcao.culpado), "erro", 4.0)
			return false
	if RegrasObra.loja_viva(loja) and RegrasObra.fecha_com(loja, novos):
		_dizer(Dados.t("motivo_caminho"), "erro", 4.0)
		return false
	var metros := 0.0
	for t in novos:
		metros += float(t["comp"])
	var gratis := tutorial != null and tutorial.paga("comodo" if comodo else "parede", metros)
	var custo := 0.0 if gratis else roundf(metros * float(cfg().get("preco_parede", 60)))
	if Jogo.dinheiro < custo:
		_dizer(Dados.t("obra_sem_dinheiro"), "erro", 4.0)
		return false
	var antes := HistoricoObra.foto(loja)
	if custo > 0.0:
		Jogo.gastar(custo, "compras")
	var feitas := []
	for t in novos:
		var o := Paredes.por(loja, t)
		if gratis:
			o.get_meta("dados")["gratis"] = true  # demolir não devolve o que não foi pago
		feitas.append(o)
	var contas := {"paredes_feitas": maxi(1, roundi(metros))}
	if comodo:
		contas["comodos_feitos"] = 1
	for k in contas:
		Jogo.contar(k, contas[k])
	historico.guardar(antes, custo, contas)
	loja.layout_mudou()
	for i in feitas.size():
		_baixar(feitas[i])
		_subir(feitas[i], i)
	return true


## A parede nova cresce do chão, uma depois da outra.
func _subir(o: ObjetoLoja, i: int) -> void:
	if o.visual == null:
		return
	if Acesso.calma or DisplayServer.get_name() == "headless":
		Efeitos.poeira(loja, o.global_position)
		return
	var v := o.visual
	var fim := v.scale.y
	v.scale.y = 0.02
	var tw := create_tween()
	_subindo.append(tw)
	tw.tween_interval(i * 0.045)
	tw.tween_callback(func():
		if is_instance_valid(o):
			Efeitos.poeira(loja, o.global_position)
			Visuais.tocar("encaixe_bom", -16.0))
	tw.tween_method(func(k: float):
		if is_instance_valid(v):
			v.scale.y = k, 0.02, fim, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Demolir: a parede sai (volta metade); a porta sai e a parede fecha no lugar dela. Móvel: escolhe, pra vender.
func _apagar_parede(p: ObjetoLoja) -> void:
	if Paredes.eh_vao(p.id_peca) or p.id_peca == "parede":
		var antes := HistoricoObra.foto(loja)
		var valor := valor_de(p)
		_tirar(p)
		Jogo.receber(valor, "moveis")
		historico.guardar(antes, -valor)
		loja.layout_mudou()
		Visuais.tocar("moveis_ocupado", -6.0)
		_dizer(Dados.t("obra_tirou_porta" if Paredes.eh_vao(p.id_peca) else "obra_tirou_parede", {"v": "%.0f" % valor}), "feito")
		aconteceu.emit("tirou")
	elif Dados.peca(p.id_peca).get("movel", false):
		escolher("mover")
		var uso := RegrasObra.motivo_uso(loja, p)
		if uso != "":
			_avisar_ocupado(p, uso)
			return
		_selecionar(p, false)
		_dizer(Dados.t("obra_vender_aqui"), "escolhido")
		aconteceu.emit("escolheu")
	else:
		_dizer(Dados.t("obra_so_parede_dentro"), "erro", 3.0)


func desfazer() -> void:
	if plano.existe() or pincel.existe() or pincel_patio.existe() or (_sel != null and _sel_nova):
		cancelar()
		return
	_soltar_selecao(false)
	var motivo := historico.desfazer(loja)
	if motivo != "":
		_dizer(Dados.t(motivo), "erro", 3.0)
		return
	_baixar_todas()
	_aplicar_andar()
	pincel_patio.limpar()
	Visuais.tocar("obra_cancela")
	_dizer(Dados.t("obra_desfeito"), "cancelado")
	aconteceu.emit("desfez")


## Pela metade (plano ou compra sem confirmar) não refaz: a prévia do jogador não some por engano.
func pode_refazer() -> bool:
	return historico.tem_desfeito() and not plano.existe() and not pincel.existe() and not pincel_patio.existe() and not (_sel != null and _sel_nova)


## Faz de novo o que acabou de ser desfeito.
func refazer() -> void:
	if plano.existe() or (_sel != null and _sel_nova):
		_tremer()
		return
	_soltar_selecao(false)
	var motivo := historico.refazer(loja)
	if motivo != "":
		_dizer(Dados.t(motivo), "erro", 3.0)
		return
	_baixar_todas()
	_aplicar_andar()
	pincel_patio.limpar()
	Visuais.tocar("obra_confirma")
	_dizer(Dados.t("obra_refeito"), "feito")
	aconteceu.emit("refez")


# --- Tinta e piso -------------------------------------------------------------------------

func _pintar_no(tela: Vector2) -> void:
	if tinta == "":
		return
	var hit := _raio_na_vista(tela)
	var p := _dono(hit)
	if p == null or not str(Dados.peca(p.id_peca).get("ladrilho", "")).begins_with("parede_"):
		return
	var normal: Vector3 = hit["normal"]
	var eixo := p.global_transform.basis.x if p.tamanho.z > p.tamanho.x else p.global_transform.basis.z
	if normal.y > 0.5:  # tocou no topo: vale a face que se vê
		normal = cam.global_position - p.global_position
	var lado := "frente" if normal.dot(eixo) >= 0.0 else "tras"
	var alvos := [p]
	if lado_todo:
		alvos = _fileira(p)
	var preco := float(cfg().get("preco_tinta", 15))
	var pintou := 0
	var antes := HistoricoObra.foto(loja)
	for o in alvos:
		if not Jogo.gastar(preco, "compras"):
			break
		if loja.pintar_lado(o, lado, tinta):
			pintou += 1
			_baixar(o)
		else:
			Jogo.receber(preco, "compras")
	if pintou > 0:
		historico.guardar(antes, preco * pintou)
		aconteceu.emit("pintou")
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


## O que está escolhido no chão, com o preço, esperando o Confirmar.
func _mostrar_piso() -> void:
	if not pincel.existe():
		_mostrar_acoes(false)
		_dizer_dica()
		return
	_mostrar_acoes(true)
	var m2 := pincel.area_m2(piso)
	if m2 <= 0.0:
		_dizer(Dados.t("obra_piso_igual"), "escolhido")
	elif pincel.jeito == "tirar":
		_dizer(Dados.t("obra_piso_volta", {"m2": Dados.decimal(m2)}), "cabe")
	else:
		_dizer(Dados.t("obra_custo_piso", {"m2": Dados.decimal(m2), "v": "%.0f" % pincel.preco(piso)}), "cabe")


func confirmar_piso() -> void:
	var preco := pincel.preco(piso)
	if pincel.area_m2(piso) <= 0.0:
		pincel.limpar()
		_mostrar_piso()
		return
	if Jogo.dinheiro < preco:
		_dizer(Dados.t("obra_sem_dinheiro"), "erro", 3.0)
		_tremer()
		return
	var antes := HistoricoObra.foto(loja)
	if preco > 0.0:
		Jogo.gastar(preco, "compras")
	PisosLoja.pintar(loja, pincel.celulas.keys(), pincel.alvo(piso))
	historico.guardar(antes, preco)
	pincel.limpar()
	_mostrar_acoes(false)
	_dizer(Dados.t("obra_feito"), "feito")
	aconteceu.emit("piso")
	Visuais.tocar("estrela_charme", -6.0)
	Jogo.salvar()


## Assenta um retângulo de uma vez, sem prévia.
func _assentar_piso(r: Rect2) -> void:
	pincel.jeito = "area"
	pincel.limpar()
	for c in PisosLoja.do_retangulo(r):
		pincel.celulas[c] = true
	confirmar_piso()


# --- Pátio: estacionamento e drive-thru ----------------------------------------------------

## A vista abre pra caber o terreno inteiro.
func _ver_patio() -> void:
	var t := GradePatio.terreno()
	var pontos := []
	for c in [Vector2(t.position.x, t.position.y), Vector2(t.end.x, t.position.y), Vector2(t.position.x, 14.5), Vector2(t.end.x, 14.5)]:
		pontos.append(Vector3(c.x, 0, c.y))
	var livre := area_livre()
	livre.size.y -= 200.0  # a prateleira fica aberta
	enquadrar(pontos, ZOOM_MIN, true, livre)


func _prateleira_patio() -> void:
	var v := _limpar_painel()
	var cab := HBoxContainer.new()
	cab.name = "Modelos"
	cab.add_theme_constant_override("separation", 8)
	v.add_child(cab)
	var tit := Tema.rotulo(Dados.t("pt_modelos"), 20, Tema.TEXTO)
	tit.autowrap_mode = TextServer.AUTOWRAP_OFF
	cab.add_child(tit)
	var cozinha := DriveThru.serve_pro_ramo()
	for m: String in ["estacionamento"] + (["volta", "volta_comprida"] if cozinha else []):
		var b := Tema.botao(Dados.t("pt_modelo_" + m), func():
			var ruim := pincel_patio.modelo(m)
			if ruim != "":
				_dizer(Dados.t(ruim), "erro", 3.0)
				_tremer()
			else:
				Visuais.tocar("pop_ui", -8.0)
				_mostrar_patio(), Vector2(0, 48))
		b.name = "Modelo_" + m
		b.disabled = not _patio_liberado("vaga" if m == "estacionamento" else "faixa")
		cab.add_child(b)
	if cozinha and not loja.drive.tem():  # a faixa só funciona com a janela
		var j := Tema.botao(Dados.t("pt_janela", {"v": "%.0f" % DriveThru.preco()}), func():
			var falta := loja.drive.motivo_instalar()
			if falta != "" or not loja.drive.instalar():
				_dizer(Dados.t(falta if falta != "" else "obra_sem_dinheiro"), "erro", 3.5)
				_tremer()
				return
			historico.limpar()
			_baixar_todas()
			pincel_patio.limpar()
			_prateleira_patio(), Vector2(0, 48))
		j.name = "InstalarJanela"
		j.disabled = not Jogo.movel_liberado(DriveThru.ID)
		cab.add_child(j)
	var fila := _rolo(128)
	fila.name = "Pecas"
	v.add_child(fila.get_parent())
	for id: String in PincelPatio.PECAS:
		if id in ["faixa", "totem_digital", "painel_menu"] and not cozinha:
			continue
		var b := Tema.botao("", func():
			pincel_patio.peca = id
			for o in fila.get_children():
				(o as Button).button_pressed = o.name == "Pt_" + id
			_dizer(Dados.t("pt_dica_" + id), "")
			aconteceu.emit("patio_" + id), Vector2(132, 108))
		b.name = "Pt_" + id
		b.toggle_mode = true
		b.button_pressed = pincel_patio.peca == id
		var c := VBoxContainer.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := PainelReceita.imagem("obra_apagar" if id == "apagar" else "patio_" + id, 42)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(ic)
		var livre := id == "apagar" or _patio_liberado(id)
		var nome := Tema.rotulo(Dados.t("pt_" + id), 16, Tema.TEXTO)
		var preco := Tema.rotulo("" if id == "apagar" else ("R$ %.0f" % GradePatio.preco_de(id) if livre else Dados.t("pt_nivel", {"n": GradePatio.nivel_de(id)})), 15, Tema.fraco(0.7))
		for r: Label in [nome, preco]:
			r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			r.autowrap_mode = TextServer.AUTOWRAP_OFF
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_child(r)
		b.add_child(c)
		b.custom_minimum_size.x = maxf(132.0, nome.get_minimum_size().x + 22.0)
		b.disabled = not livre
		fila.add_child(b)


func _patio_liberado(id: String) -> bool:
	return Progressao.nivel_rede() >= GradePatio.nivel_de(id)


func _mostrar_patio() -> void:
	var ruim := pincel_patio.motivo
	if not pincel_patio.existe():
		_mostrar_acoes(false)
		if ruim != "":
			_dizer(Dados.t(ruim), "erro", 3.0)
		else:
			_dizer(Dados.t("pt_dica_" + pincel_patio.peca))
		return
	_mostrar_acoes(true)
	var falta := pincel_patio.problema()
	var v := pincel_patio.custo()
	var g := pincel_patio.novo
	if ruim != "":
		_dizer(Dados.t(ruim), "erro")
	elif falta != "":
		_dizer(Dados.t(falta), "escolhido")
		pincel_patio.ver_problema()
	elif v < 0.0:
		_dizer(Dados.t("pt_devolve", {"v": "%.0f" % -v}), "cabe")
	elif not g.faixa.is_empty() and g.faixa != pincel_patio.antes.faixa:
		var p := PistaDrive.new()
		var era := loja.patio.grade
		loja.patio.grade = g
		p._tracar(loja)
		loja.patio.grade = era
		var j: JanelaDrive = loja.drive.janela if loja.drive.tem() else null
		var s := p.mais_perto(j.global_position) if j != null else (p.s_entra + p.s_sai) * 0.6
		var m := DriveThru.motivo_na_pista(p, j.global_position) if j != null else ""
		var n := 2 + maxi(int((s - DriveThru.ATE_O_TOTEM - p.s_entra - 2.0) / 4.2), 0)
		p.free()
		if m != "":
			_dizer(Dados.t(m) + " " + Dados.t("pt_ainda_vale", {"v": "%.0f" % v}), "escolhido")
		else:
			_dizer(Dados.t("pt_custo_faixa", {"v": "%.0f" % v, "n": mini(n, int(DriveThru.cfg("max_carros", 6)))}), "cabe")
	else:
		_dizer(Dados.t("pt_custo", {"v": "%.0f" % v, "n": g.vagas().size()}), "cabe")


func confirmar_patio() -> void:
	var falta := pincel_patio.problema()
	if falta != "":
		_dizer(Dados.t(falta), "erro", 3.5)
		pincel_patio.ver_problema()
		_tremer()
		return
	var preco := pincel_patio.custo()
	if preco > 0.0 and Jogo.dinheiro < preco:
		_dizer(Dados.t("obra_sem_dinheiro"), "erro", 3.0)
		_tremer()
		return
	var antes := HistoricoObra.foto(loja)
	if preco > 0.0:
		Jogo.gastar(preco, "compras")
	elif preco < 0.0:
		Jogo.receber(-preco, "moveis")
	var g := pincel_patio.novo
	loja.layout[GradePatio.CHAVE] = g.gravar()
	historico.guardar(antes, preco)
	loja.layout_mudou()
	pincel_patio.limpar()
	_mostrar_acoes(false)
	var aviso := ""
	if not g.faixa.is_empty():
		aviso = "pt_falta_janela" if not loja.drive.tem() else loja.drive.motivo_da_faixa()
	_dizer(Dados.t("obra_feito") if aviso == "" else Dados.t(aviso), "feito" if aviso == "" else "escolhido", 0.0 if aviso == "" else 5.0)
	aconteceu.emit("patio")
	Visuais.tocar("estrela_charme", -6.0)
	if g.vagas().size() > 0:
		Progressao.ganhar("obra_patio")
	Jogo.salvar()


# --- Interface ----------------------------------------------------------------------------

const FERRAMENTAS := ["mover", "comprar", "parede", "comodo", "porta", "apagar", "tinta", "piso", "patio", "missoes"]
const ICONES := {"mover": "obra_mover", "comprar": "grupo_moveis", "parede": "obra_parede", "comodo": "obra_comodo", "porta": "obra_porta",
	"apagar": "obra_apagar", "tinta": "obra_tinta", "piso": "obra_piso", "patio": "obra_patio", "missoes": "bloquinho"}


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
	_selo = PanelContainer.new()
	_selo.name = "Faixa"
	escritos.add_child(_selo)
	var dentro := HBoxContainer.new()
	dentro.add_theme_constant_override("separation", 12)
	_selo.add_child(dentro)
	_selo_icone = PainelReceita.imagem("grupo_obra", 40)
	_selo_icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dentro.add_child(_selo_icone)
	_info = Tema.rotulo("", 22, Tema.TEXTO)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dentro.add_child(_info)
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
	topo.add_child(Tema.botao_icone("girar_esq", rodar_vista.bind(-PI / 4.0)))
	_bt_giro = Tema.botao_icone("girar", rodar_vista.bind(PI / 4.0))
	topo.add_child(_bt_giro)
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
	# na direita, embaixo dos botões da vista: desfazer e as aulas
	var lateral := VBoxContainer.new()
	lateral.name = "Lateral"
	lateral.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	lateral.offset_left = -88
	lateral.offset_right = -24
	lateral.offset_top = 122
	lateral.add_theme_constant_override("separation", 6)
	raiz.add_child(lateral)
	_bt_tudo = Tema.botao_icone("obra_ver_tudo", ver_tudo, 58.0)
	_bt_tudo.name = "VerTudo"
	_bt_tudo.tooltip_text = Dados.t("obra_ver_tudo")
	lateral.add_child(_bt_tudo)
	_bt_desfazer = Tema.botao_icone("obra_desfazer", desfazer, 58.0)
	_bt_desfazer.name = "Desfazer"
	_bt_desfazer.tooltip_text = Dados.t("obra_desfazer")
	lateral.add_child(_bt_desfazer)
	_bt_refazer = Tema.botao_icone("obra_refazer", refazer, 58.0)
	_bt_refazer.name = "Refazer"
	_bt_refazer.tooltip_text = Dados.t("obra_refazer")
	lateral.add_child(_bt_refazer)
	_bt_ajuda = Tema.botao_icone("obra_aulas", func(): tutorial.abrir_lista(), 58.0)
	_bt_ajuda.name = "Aulas"
	_bt_ajuda.tooltip_text = Dados.t("aula_titulo")
	lateral.add_child(_bt_ajuda)
	# ações da peça escolhida (girar, vender, pronto), logo acima da barra
	_acoes_sel = HBoxContainer.new()
	_acoes_sel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_acoes_sel.offset_top = -202
	_acoes_sel.offset_bottom = -132
	_acoes_sel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_acoes_sel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_acoes_sel.add_theme_constant_override("separation", 12)
	_bt_cores = _bt_acao("obra_cores", "paleta", abrir_cores, "CoresPeca")
	_bt_trocar = _bt_acao("obra_trocar", "obra_porta", func(): _prateleira_portas(), "TrocarPorta")
	_bt_girar = _bt_acao("obra_girar", "girar", _girar_selecao, "GirarPeca")
	_bt_vender = _bt_acao("acao_vender", "moeda", _vender_selecao, "VenderPeca")
	_bt_acao("obra_cancelar", "recusar", cancelar, "CancelarPeca")
	_bt_confirmar = _bt_acao("obra_confirmar", "certo", confirmar, "ConfirmarPeca")
	Tema.pintar_botao(_bt_confirmar, Tema.SUCESSO.lightened(0.35))  # é o botão que chama
	_acoes_sel.visible = false
	raiz.add_child(_acoes_sel)
	# painel de baixo (catálogo, cores, missões), em cima da barra
	_painel = PanelContainer.new()
	_painel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_painel.offset_top = -340
	_painel.offset_bottom = -128
	_painel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_painel.offset_left = 24
	_painel.offset_right = -24
	_painel.visible = false
	raiz.add_child(_painel)
	# barra de ferramentas
	var fundo := PanelContainer.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fundo.offset_top = -120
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
		var b := Tema.botao("", escolher.bind(f), Vector2(0, 88))
		b.name = "F_" + f
		b.tooltip_text = Dados.t("obra_f_" + f)
		b.toggle_mode = f != "comprar" and f != "missoes"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()  # o desenho em cima do nome
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
		v.offset_bottom = -10
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", -2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := PainelReceita.imagem(ICONES[f], 50)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var nome := Tema.rotulo(Dados.t("obra_f_" + f), 17, Tema.TEXTO)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome.autowrap_mode = TextServer.AUTOWRAP_OFF
		nome.clip_text = true
		nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(nome)
		b.add_child(v)
		_barra.add_child(b)
	escolher("mover")


func _bt_acao(texto: String, icone: String, faz: Callable, nome: String) -> Button:
	var b := Tema.botao(Dados.t(texto), faz, Vector2(0, 64))
	Tema.por_icone(b, icone, 36)
	b.expand_icon = false
	b.name = nome
	_acoes_sel.add_child(b)
	return b


func escolher(f: String) -> void:
	if f == "comodo" and not Obra.liberado("comodo"):
		_dizer(Dados.t("obra_comodo_trancado"), "erro", 3.5)
		f = "parede"
	if f != "mover" and not (f == "porta" and _sel != null and Paredes.eh_vao(_sel.id_peca)):
		_soltar_selecao(false)
	if plano.existe():
		plano.limpar()
		_marcar(null)
		_mostrar_acoes(false)
	if pincel.existe():
		pincel.limpar()
		_mostrar_acoes(false)
	if pincel_patio.existe():
		_mostrar_acoes(false)
	pincel_patio.abrir(false)
	_painel.visible = false
	_passar(Vector2(-1, -1))
	match f:
		"comprar":
			_catalogo("varejo" if Negocio.atual().eh_varejo() else "salao")
			aconteceu.emit("ferramenta")
			return
		"missoes":
			_missoes()
			return
		"tinta":
			_paleta("pinturas")
		"porta":
			_prateleira_portas()
		"piso":
			if andar != 0:
				_dizer(Dados.t("obra_piso_terreo"), "erro", 3.0)
				return
			_paleta("pisos")
		"patio":
			if andar != 0:
				_dizer(Dados.t("obra_piso_terreo"), "erro", 3.0)
				return
			ferramenta = f
			pincel_patio.abrir(true)
			_prateleira_patio()
			_ver_patio()
	ferramenta = f
	for b in _barra.get_children():
		(b as Button).button_pressed = b.name == "F_" + f
	if _dica_em <= 0.0 or estado != "erro":
		_dizer_dica()
	aconteceu.emit("ferramenta")


# --- O que a faixa de cima diz ------------------------------------------------------------

const TONS := {"": "#FFF1D6", "escolhido": "#FFE3A8", "cabe": "#D3EFCB", "erro": "#FFD0C4", "feito": "#BFE8C4", "cancelado": "#E6E1D8"}
const TONS_SEM_VERDE := {"cabe": "#CFE4FF", "erro": "#FFDDB0", "feito": "#BBD8FF"}
const SELOS := {"escolhido": "mao_gesto", "cabe": "certo", "erro": "alerta", "feito": "certo", "cancelado": "obra_desfazer"}


## Mostra um texto curto com a cor e o desenho do estado. Com `segundos`, depois volta a dica da ferramenta.
func _dizer(texto: String, p_estado := "", segundos := 0.0) -> void:
	if segundos <= 0.0 and p_estado in ["feito", "cancelado"]:
		segundos = 2.6
	_dica_em = segundos
	_info.text = texto
	if p_estado == estado and _selo.has_theme_stylebox_override("panel"):
		return
	estado = p_estado
	var tom := str(TONS_SEM_VERDE.get(estado, TONS[estado]) if Acesso.cores else TONS[estado])
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tom)
	sb.border_color = Color(tom).darkened(0.35)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	_selo.add_theme_stylebox_override("panel", sb)
	_selo_icone.texture = Visuais.icone(SELOS.get(estado, ICONES.get(ferramenta, "grupo_obra")))
	if estado in ["feito", "escolhido"] and not Acesso.calma:
		_selo.pivot_offset = _selo.size / 2.0
		_selo.scale = Vector2.ONE * 0.96
		_selo.create_tween().tween_property(_selo, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _dizer_dica() -> void:
	if _sel != null and is_instance_valid(_sel):
		_validar_sel()
	elif plano.existe():
		_mostrar_plano()
	else:
		estado = "-"  # troca de ferramenta: o desenho muda junto
		_dizer(_dica("obra_dica_" + ferramenta))


## O texto pro jeito de jogar: `_toque` no celular, o outro no teclado e mouse.
static func _dica(chave: String) -> String:
	return Dados.t(chave + "_toque") if Jogo.usar_toque() and Dados.textos.has(chave + "_toque") else Dados.t(chave)


## Com uma aula na tela, a dica comum da ferramenta fica de fora; medida, erro e aviso continuam aparecendo.
func calar_dica(sim: bool) -> void:
	_selo.visible = not (sim and estado == "")


## "Não dá": a faixa balança.
func _tremer() -> void:
	if Acesso.calma:
		return
	var x := _selo.position.x
	var tw := _selo.create_tween()
	for d in [9.0, -7.0, 4.0, 0.0]:
		tw.tween_property(_selo, "position:x", x + d, 0.05)


func _piscar_botao(nome: String) -> void:
	var b := _barra.get_node_or_null(nome) as Button
	if b == null or Acesso.calma:
		return
	var tw := b.create_tween().set_loops(4)
	tw.tween_property(b, "modulate", Color(1.35, 1.25, 0.8), 0.25)
	tw.tween_property(b, "modulate", Color.WHITE, 0.25)


func _mostrar_acoes(sim: bool) -> void:
	_acoes_sel.visible = sim
	if not sim:
		return
	var peca := _sel if not plano.existe() and not pincel.existe() and not pincel_patio.existe() else null
	var so_previa := peca != null and peca.has_meta("provisoria")
	_bt_cores.visible = peca != null and not so_previa and not Acabamentos.componentes(peca.visual).is_empty()
	_bt_trocar.visible = peca != null and Paredes.eh_vao(peca.id_peca) and not Dados.peca(peca.id_peca).get("unica", false)
	_bt_girar.visible = peca != null
	_bt_vender.visible = peca != null and not so_previa
	if _bt_vender.visible:
		_bt_vender.text = Dados.t("obra_vender_por", {"v": "%.0f" % valor_de(peca, _sel_nova)})
	for b: Button in [_bt_cores, _bt_trocar, _bt_girar]:  # letra grande: os que o desenho já explica ficam só com ele
		if not b.has_meta("texto"):
			b.set_meta("texto", b.text)
		b.text = b.get_meta("texto")
	if _acoes_sel.get_combined_minimum_size().x > get_viewport().get_visible_rect().size.x - 60.0:
		for b: Button in [_bt_cores, _bt_trocar, _bt_girar]:
			b.text = ""
			b.tooltip_text = b.get_meta("texto")
	_acoes_sel.size = Vector2.ZERO
	# com o mostruário de piso aberto, os botões sobem pra cima dele
	var sobe := _painel.size.y + 10.0 if (pincel.existe() or pincel_patio.existe()) and _painel.visible else 0.0
	_acoes_sel.offset_bottom = -132.0 - sobe
	_acoes_sel.offset_top = -202.0 - sobe


## Um item da prateleira: foto do modelo, nome e preço (ou o nível que libera).
func _cartao_peca(id: String, ao_escolher: Callable, marcado := false) -> Button:
	var b := Button.new()
	b.name = "Peca_" + id
	b.custom_minimum_size = Vector2(150, _alto_cartao())
	b.toggle_mode = marcado
	b.button_pressed = marcado
	b.pressed.connect(ao_escolher)
	Tema.apertadinha(b)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	b.add_child(v)
	var foto := PainelReceita.imagem("grupo_obra", 78)
	foto.name = "Foto"
	foto.texture = Vitrine.fotos.get(id, Visuais.icone("grupo_tudo"))
	foto.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(foto)
	var nome := Tema.rotulo(loja.construcao.nome_peca(id), 16, Tema.TEXTO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nome.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nome.max_lines_visible = 2
	nome.add_theme_constant_override("line_spacing", -4)
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nome)
	var preco := float(Dados.peca(id).get("preco", 0))
	var liberado := Jogo.movel_liberado(id)
	var p := Tema.rotulo("R$ %.0f" % preco if liberado else Dados.t("pc_nivel_x", {"n": Jogo.nivel_movel_visto(id)}), 18,
		Tema.ALERTA if liberado and Jogo.dinheiro < preco else Tema.SUCESSO.darkened(0.35))
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(p)
	if not liberado:
		foto.modulate = Color(1, 1, 1, 0.4)
		foto.texture = Visuais.icone("cadeado")
		b.disabled = true
	return b


## Pede as fotos que faltam; cada uma entra no cartão quando fica pronta.
func _fotografar(ids: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _fotografo == null:
		_fotografo = Vitrine.new()
		add_child(_fotografo)
		_fotografo.foto_pronta.connect(func(id: String, tex: Texture2D):
			var c := _painel.find_child("Peca_" + id, true, false)
			if c != null:
				(c.find_child("Foto", true, false) as TextureRect).texture = tex)
	_fotografo.fotografar(ids.filter(func(id): return Jogo.movel_liberado(id)))


## Letra maior pede cartão mais alto, senão o preço fica cortado.
static func _alto_cartao() -> float:
	return 156.0 + 90.0 * (Acesso.escala_texto - 1.0)


func _rolo(alto: float) -> HBoxContainer:
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(0, alto)
	rol.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	rol.add_child(fila)
	return fila


## A prateleira de portas: põe uma nova ou, com uma porta escolhida, troca o modelo dela.
func _prateleira_portas(janelas := false) -> void:
	if _sel != null and Paredes.eh_vao(_sel.id_peca) and not _sel.has_meta("provisoria"):
		janelas = Paredes.eh_janela(_sel.id_peca)  # porta troca por porta, janela por janela
	var trocando := _sel != null and Paredes.eh_vao(_sel.id_peca) and not _sel.has_meta("provisoria")
	var v := _limpar_painel()
	var cab := HBoxContainer.new()
	v.add_child(cab)
	cab.add_theme_constant_override("separation", 8)
	if trocando:
		var tit := Tema.rotulo(Dados.t("obra_troque_porta"), 22, Tema.TEXTO)
		tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cab.add_child(tit)
	else:
		for k in [["obra_aba_portas", false], ["obra_aba_janelas", true]]:
			var b := Tema.botao(Dados.t(k[0]), _prateleira_portas.bind(k[1]), Vector2(200, 52))
			b.name = "Aba_" + ("janelas" if k[1] else "portas")
			b.toggle_mode = true
			b.button_pressed = k[1] == janelas
			cab.add_child(b)
	cab.add_child(Tema.botao_icone("recusar", func(): _painel.visible = false, 52.0))
	var fila := _rolo(_alto_cartao() + 12.0)
	v.add_child(fila.get_parent())
	var ids := modelos_de_janela() if janelas else modelos_de_porta()
	for id in ids:
		fila.add_child(_cartao_peca(id, escolher_porta.bind(id), trocando and _sel.id_peca == id))
	_fotografar(ids)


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
	var fora: Array = Negocio.atual().dados.get("fora_grupos", [])
	var grupos := ["varejo", "cozinha", "salao", "decoracao", "obra"].filter(func(g): return not fora.has(g))
	if not TelaComputador.pecas_do_grupo("esteiras").is_empty():
		grupos.insert(1, "esteiras")
	if Obra.liberado("varanda"):
		grupos.append("varanda")
	for g in grupos:
		var b := Tema.botao(Dados.t("pc_grupo_" + g), _catalogo.bind(g), Vector2(150, 52))
		b.toggle_mode = true
		b.button_pressed = g == grupo
		abas.add_child(b)
	abas.add_child(Tema.botao_icone("recusar", func(): _painel.visible = false, 52.0))
	var fila := _rolo(_alto_cartao() + 12.0)
	v.add_child(fila.get_parent())
	var ids := TelaComputador.pecas_do_grupo(grupo)
	for id in ids:
		var c := _cartao_peca(str(id), _pegar_do_catalogo.bind(str(id)))
		c.disabled = c.disabled or (Jogo.dinheiro < float(Dados.peca(str(id)).get("preco", 0)) and id != "parede")
		fila.add_child(c)
	_fotografar(ids)


func _pegar_do_catalogo(id: String) -> void:
	if id == "parede":  # parede se desenha arrastando, não vem da caixa
		escolher("parede")
	elif comprar(id):
		_painel.visible = false
		ferramenta = "mover"
		for b in _barra.get_children():
			(b as Button).button_pressed = b.name == "F_mover"
		aconteceu.emit("modelo" if Paredes.eh_vao(id) else "pegou")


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
	else:
		cab.add_theme_constant_override("separation", 8)
		for j in PincelPiso.JEITOS:
			var bj := Tema.botao(Dados.t("obra_piso_" + j), func():
				pincel.jeito = j
				pincel.trocar(piso)
				_mostrar_piso()
				for o in cab.get_children():
					if o is Button:
						(o as Button).button_pressed = o.name == "Jeito_" + j, Vector2(150, 48))
			bj.name = "Jeito_" + j
			bj.toggle_mode = true
			bj.button_pressed = pincel.jeito == j
			cab.add_child(bj)
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(0, 134 if tabela == "pinturas" else 104)
	rol.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rol)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	rol.add_child(fila)
	var lista: Dictionary = Dados.construcao.get("reforma", {}).get(tabela, {})
	for id in lista:
		var b := Button.new()
		b.custom_minimum_size = Vector2(120, 120) if tabela == "pinturas" else Vector2(92, 92)
		b.toggle_mode = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		b.name = "Cor_" + str(id)
		b.tooltip_text = Dados.t("reforma_" + str(id))
		var amostra := TelaComputador.amostra_reforma("pintura" if tabela == "pinturas" else "piso", str(id))
		if amostra != null:
			b.icon = amostra
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 100 if tabela == "pinturas" else 76)
		else:
			b.text = b.tooltip_text
		b.pressed.connect(func():
			if tabela == "pinturas":
				tinta = str(id)
			else:
				piso = str(id)
				pincel.jeito = "area" if pincel.jeito == "tirar" else pincel.jeito
				for bj in cab.get_children():
					if bj is Button:
						(bj as Button).button_pressed = bj.name == "Jeito_" + pincel.jeito
				pincel.trocar(piso)
				if pincel.existe():
					_mostrar_piso()
				tit.text = "%s · R$ %.0f/m²" % [Dados.t("reforma_" + piso), PisosLoja.preco_m2(piso)]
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
		v.add_child(Tema.rotulo(Dados.t("pc_ampliar_nivel", {"n": Obra.nivel_da_missao(m)}), 20, Tema.ALERTA))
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
			historico.limpar()  # a obra mudou a loja: não dá pra voltar pra antes dela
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
	if plano.existe():
		cancelar()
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
		o.visible = cima and not o.has_meta("obra_some")
		o.collision_layer = int(o.get_meta("obra_camada")) if cima else 0
		if cima:
			o.remove_meta("obra_camada")
	alvo.y = altura()
	if _bt_andar != null:
		_bt_andar.text = Dados.t("obra_andar_baixo" if andar >= loja.andares() else "obra_andar_cima")
	_desenhar_grade()
	_atualizar_camera()
