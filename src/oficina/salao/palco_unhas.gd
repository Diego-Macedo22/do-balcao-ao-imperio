class_name PalcoUnhas
extends Control
## A mesa da manicure e da pedicure: a mão (ou os pés) do freguês vista de cima e a câmera em cima de uma unha por vez. Dá pra ir e
## voltar entre as unhas e usar qualquer ferramenta a qualquer hora; cada uma responde no ponto em que passa (UnhaViva). O pedido, o
## que falta e a nota vêm do PedidoUnhas. A mesa é um mundinho próprio (SubViewport): a luz é sempre a mesma, de dia ou de noite.

signal acabou(nota: String)

const DA_MAO := ["esponja", "cuticula", "lixa", "alongar", "esmalte", "francesa", "enfeite", "gel", "cabine", "algodao"]  # e a lixadeira, se o salão tem
const DO_PE := ["esponja", "lixa_pe", "cuticula", "lixa", "esmalte", "francesa", "enfeite", "gel", "cabine", "algodao"]
const RAIO := {"esponja": 0.42, "esmalte": 0.175, "francesa": 0.13, "gel": 0.24, "algodao": 0.28}  # em larguras de unha
const SONS := {"esponja": "esfregar", "lixa": "vassoura", "lixa_pe": "vassoura", "esmalte": "pegar", "francesa": "pegar", "gel": "pegar", "algodao": "esfregar", "cuticula": "esfregar", "lixadeira": "liquidificador"}
const ROSADO := Color("#F7C4CC")  # a resina do alongamento e o gel
const BRANCO := Color("#FFFFFF")
const ABERTURA := 40.0
const DE_LONGE := ["esponja", "lixa_pe"]  # as que trabalham na mão inteira

static var aberto := false  # quem espera lê uma revista: a paciência anda mais devagar (ClienteServico)

var tela: TelaBase
var bancada: Node3D
var pedido: Dictionary
var unhas: Array = []
var manchas: Array = []
var ferramentas: Array = []
var ferramenta := "esponja"
var opcoes := {"cuticula": 0, "lixa": 0, "esmalte": 0, "francesa": 0, "enfeite": 0, "alongar": 0, "tecnica": 0, "lixadeira": 0}
var atual := -1  # a unha na câmera; -1 = a mão inteira
var terminou := false
var nivel := 0
var tempo := 0.0

var _vp: SubViewport
var _quadro: TextureRect
var _mundo: Node3D
var _mao_dele: MaoViva
var _cam: Camera3D
var _cabine: CabineLuz
var _luz := {}  # a cabine ligada: {total, falta, rapidez, unhas, avisou}
var _bt_tirar: Button
var _spa: SpaPes  # o escalda-pés, antes das unhas do pé
var _toalha: Node3D
var _molde: Node3D  # o papel embaixo da unha que está sendo alongada
var _coletor: Node3D
var _helice: Node3D
var _avisou_calor := false
var _calor := 0.0  # da lixadeira parada no lugar
var _broca: Node3D
var _sol: DirectionalLight3D
var _esc := 1.0  # pontos da mesa por ponto da tela
var _ocupado := false  # a cabine está trabalhando
var _mao: Node3D
var _mao_modelo := "-"
var _ponta := Vector2(700, 360)
var _ant := Vector2.ZERO
var _apertado := false
var _desliza := Vector2.INF  # arrastando fora da unha: passa pra próxima
var _puxando := -1
var _por_tecla := false
var _som_t := 0.0
var _mexida := {}  # unhas que mudaram desde a última conta
var _falta_de: Array = []
var _notas_de: Array = []
var _notas := {}
var _falta := {}
var _falta_t := 0.0
var _dica_t := 0.0
var _feitas := {}
var _avisou := false
var _comp := 1.0  # o comprimento que a câmera enquadra
var _pontos: MultiMeshInstance3D
var _gotas: CPUParticles3D
var _balao: PanelContainer
var _fala: Label
var _balao_t := 0.0

var _ui: Control
var _botoes := {}
var _minis: Array[Button] = []
var _bt_inteira: Button
var _op_linha: HFlowContainer
var _dica: Label
var _dica_caixa: PanelContainer
var _fila: HBoxContainer
var _ficha: PanelContainer
var _lista := {}
var _mao_guia: TextureRect
var _bt_volta: Button
var _bt_vai: Button
var _bt_pronto: Button


func iniciar(p_tela: TelaBase, p_bancada: Node3D, p_pedido: Dictionary) -> void:
	tela = p_tela
	bancada = p_bancada
	pedido = p_pedido
	unhas = (pedido["inicio"] as Array).map(func(u): return u.copiar())
	manchas = (pedido["manchas"] as Array).duplicate(true)
	ferramentas = (DO_PE if pedido["parte"] == "pes" else DA_MAO).duplicate()
	pedido["lixadeira"] = MaterialUnha.tem_no_salao(tela.loja, "carrinho_lixadeira")
	if pedido["lixadeira"]:
		ferramentas.append("lixadeira")
	nivel = PedidoUnhas.nivel()
	name = "PalcoUnhas"
	aberto = true
	add_to_group("palco_mini")
	Eventos.avisos_visiveis.emit(false)
	tela.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_montar_cena()
	_montar_ui()
	_topo(false)
	for k in unhas.size():
		_falta_de.append({})
		_notas_de.append({})
		_mexida[k] = true
	_contar()
	for k in unhas.size():
		_feitas[k] = (_falta_de[k] as Dictionary).is_empty()
	escolher("esponja" if pedido["quesitos"].has("limpo") else ("cuticula" if pedido["quesitos"].has("cuticula") else "lixa"))
	_ponta = get_viewport_rect().size * Vector2(0.62, 0.45)
	_ver_o_que_falta()
	_arrumar()
	_camera(99.0)
	dizer(Dados.t("sv_%s_fala" % pedido["id"]), 4.5)
	if pedido["quesitos"].has("molho") and not pedido["spa"]["feito"]:
		_abrir_spa()


# --- O escalda-pés ------------------------------------------------------------------------------------

const DA_MESA := ["Ferramentas", "Opcoes", "Unhas", "Anterior", "Proxima", "Pronto"]


func _abrir_spa() -> void:
	_spa = SpaPes.new()
	_mundo.add_child(_spa)
	_toalha.visible = false
	for n: String in DA_MESA:
		(_ui.get_node(n) as Control).visible = false
	_spa.iniciar(self, _mao_dele)
	_spa.acabou.connect(_fechou_spa)
	_camera(99.0)


func _fechou_spa() -> void:
	_spa = null
	_toalha.visible = true
	_apertado = false
	for n: String in DA_MESA:
		(_ui.get_node(n) as Control).visible = true
	_trocar_mao()
	for k in unhas.size():
		_mexida[k] = true
	_falta_t = 0.0


# --- A cena -------------------------------------------------------------------------------------------

func _montar_cena() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X if Graficos.qualidade != "desempenho" else Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_quadro = TextureRect.new()
	_quadro.texture = _vp.get_texture()
	_quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_quadro)
	_quadro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mundo = Node3D.new()
	_vp.add_child(_mundo)
	_sol = RetratoUnhas.luzes(_mundo, true)
	var mesa := MeshInstance3D.new()
	mesa.mesh = PlaneMesh.new()
	(mesa.mesh as PlaneMesh).size = Vector2(6, 6)
	mesa.material_override = Forma.material(Color("#5E9A93"), 0.1)
	mesa.position.y = -0.012
	_mundo.add_child(mesa)
	var pes: bool = pedido["parte"] == "pes"
	_mao_dele = MaoViva.criar(pedido["parte"], unhas, pedido["pele"], manchas)
	manchas = _mao_dele.manchas
	_mundo.add_child(_mao_dele)
	_toalha = _peca("unhas_toalha", Vector3(0, -0.013, 0.16 if pes else 0.20))
	for mi: MeshInstance3D in _toalha.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():  # felpuda como o punho
			var m := mi.mesh.surface_get_material(s).duplicate() as StandardMaterial3D
			m.albedo_texture = load("res://assets/modelos/oficina/mao_chibi_mao_chibi_punho.jpg")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 5.0
			m.roughness = 1.0
			mi.set_surface_override_material(s, m)
	_toalha.scale = Vector3(0.74 if pes else 0.46, 0.6, 0.46 if pes else 0.42)
	# em volta, o que toda manicure tem à mão
	_peca("tigela_manicure", Vector3(0.40 if pes else 0.30, -0.012, -0.20 if pes else -0.155)).scale = Vector3.ONE * 0.9
	for k in 3:
		var cores := PedidoUnhas.cores_do_pedido(pedido)
		var c: String = cores[k] if k < cores.size() else ["coral", "turquesa", "dourado"][k]
		var v := Forma.peca("tipo:esmalte_vidro", Color(PedidoUnhas.CORES[c]), Color("#FFF3E6"))
		_mundo.add_child(v)
		v.position = Vector3((-0.405 if pes else -0.275) - 0.03 * (k % 2), -0.012, (0.115 if pes else 0.022) + 0.054 * k)
		v.rotation.y = 0.5 * k
	if pes:
		for lado in ["pe_e", "pe_d"]:
			var s := Visuais.modelo("oficina", "separador_chibi", "", Vector3(0.1, 0.03, 0.05), {"cru": true})
			(_mao_dele.find_child(lado, true, false) as Node3D).add_child(s)
			if lado == "pe_e":
				s.scale.x = -1.0
	_cabine = CabineLuz.criar(1.62 if pes else 1.0)
	_mundo.add_child(_cabine)
	_cabine.visible = false
	_molde = _peca("molde_unha", Vector3.ZERO)
	_molde.visible = false
	if MaterialUnha.tem_no_salao(tela.loja, "coletor_coluna"):
		_coletor = _peca("coletor_po", Vector3(0.325 if pes else 0.215, -0.012, 0.13 if pes else 0.085))
		_coletor.scale = Vector3.ONE * (0.9 if pes else 0.72)
		_coletor.rotation.y = -0.35
		_helice = _coletor.find_child("helice", true, false)
	_cam = Camera3D.new()
	_cam.near = 0.01
	_cam.far = 8.0
	_cam.fov = ABERTURA
	_mundo.add_child(_cam)
	var bola := SphereMesh.new()
	bola.radial_segments = 10
	bola.rings = 5
	_pontos = MultiMeshInstance3D.new()
	_pontos.multimesh = MultiMesh.new()
	_pontos.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_pontos.multimesh.mesh = bola
	_pontos.multimesh.instance_count = 80
	_pontos.multimesh.visible_instance_count = 0
	var mp := StandardMaterial3D.new()
	mp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pontos.material_override = mp
	_pontos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pontos.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	_mundo.add_child(_pontos)
	_gotas = CPUParticles3D.new()
	_gotas.emitting = false
	_gotas.amount = 26
	_gotas.lifetime = 0.5
	_gotas.local_coords = false
	_gotas.mesh = bola.duplicate()
	_gotas.material_override = StandardMaterial3D.new()
	_gotas.direction = Vector3.UP
	_gotas.spread = 75.0
	_gotas.gravity = Vector3(0, -0.5, 0)
	_mundo.add_child(_gotas)
	_mao = Node3D.new()
	_mundo.add_child(_mao)
	get_viewport().disable_3d = true  # a loja não precisa ser desenhada por baixo da mesa


func _peca(id: String, onde: Vector3) -> Node3D:
	var v := Visuais.modelo("oficina", id, "", Vector3(0.1, 0.05, 0.1), {"cru": true})
	_mundo.add_child(v)
	v.position = onde
	return v


func _topo(sim: bool) -> void:
	if is_instance_valid(tela) and is_instance_valid(tela.loja) and tela.loja.hud != null and tela.loja.hud.has_method("mostrar_topo"):
		tela.loja.hud.mostrar_topo(sim)


# --- A tela -------------------------------------------------------------------------------------------

func _montar_ui() -> void:
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	# o pedido: a foto que ele trouxe e o que pediu
	_ficha = PanelContainer.new()
	_ficha.name = "Ficha"
	_ficha.add_theme_stylebox_override("panel", Tema.cartao())
	_ficha.position = Vector2(14, 14)
	_ui.add_child(_ficha)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_ficha.add_child(v)
	var t := Tema.titulo(Dados.t("cab_pedido"), 22)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var foto := RetratoUnhas.criar(pedido["parte"], pedido["alvo"], pedido["pele"], Vector2(212, 150))
	foto.name = "Referencia"
	v.add_child(foto)
	for q: String in pedido["quesitos"]:
		var h := HBoxContainer.new()
		v.add_child(h)
		var c := Tema.rotulo("○", 20, Tema.fraco(0.6))
		c.custom_minimum_size.x = 26
		h.add_child(c)
		if q in ["cor", "ponta"]:
			for nome: String in (PedidoUnhas.cores_do_pedido(pedido) if q == "cor" else [pedido["ponta"]]):
				var bola := Panel.new()
				bola.custom_minimum_size = Vector2(20, 20)
				bola.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				bola.add_theme_stylebox_override("panel", _disco(Color(PedidoUnhas.CORES[nome]), false))
				h.add_child(bola)
		var l := Tema.rotulo(PedidoUnhas.desejo(pedido, q), 19)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		h.add_child(l)
		_lista[q] = c
	# as unhas em miniatura: onde estou e quais já ficaram prontas
	_fila = HBoxContainer.new()
	_fila.name = "Unhas"
	_fila.add_theme_constant_override("separation", 5)
	_fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fila)
	_bt_inteira = _botao_icone("un_pes_inteiros" if pedido["parte"] == "pes" else "un_mao_inteira", ir_para.bind(-1), 58.0)
	_bt_inteira.name = "Inteira"
	_bt_inteira.tooltip_text = Dados.t("un_ver_tudo")
	_fila.add_child(_bt_inteira)
	for k in unhas.size():
		if k == 5:
			var vao := Control.new()
			vao.custom_minimum_size.x = 8
			_fila.add_child(vao)
		var b := Tema.botao("", ir_para.bind(k), Vector2(44, 52))
		b.focus_mode = Control.FOCUS_NONE
		b.name = "Unha_%d" % k
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Tema.letra(b, 20)
		_fila.add_child(b)
		_minis.append(b)
	# a dica
	_dica_caixa = PanelContainer.new()
	_dica_caixa.add_theme_stylebox_override("panel", Tema.cartao(7.0))
	_dica_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_dica_caixa)
	_dica = Tema.rotulo("", 20)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.custom_minimum_size.x = 520
	_dica_caixa.add_child(_dica)
	# o que o freguês fala
	_balao = PanelContainer.new()
	_balao.name = "Fala"
	var fundo := Tema.cartao(12.0)
	fundo.bg_color = BRANCO
	_balao.add_theme_stylebox_override("panel", fundo)
	_balao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_balao)
	_fala = Tema.rotulo("", 20, Tema.DESTAQUE)
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fala.custom_minimum_size.x = 210
	_balao.add_child(_fala)
	# as ferramentas
	var barra := HBoxContainer.new()
	barra.name = "Ferramentas"
	barra.add_theme_constant_override("separation", 8)
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	barra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	barra.offset_left = 10
	barra.offset_right = -230
	barra.offset_bottom = -12
	barra.grow_vertical = Control.GROW_DIRECTION_BEGIN
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(barra)
	for f: String in ferramentas:
		var b := _botao_icone("un_" + f, escolher.bind(f), 84.0)
		b.name = "F_" + f
		b.tooltip_text = Dados.t("un_f_" + f)
		barra.add_child(b)
		_botoes[f] = b
	_op_linha = HFlowContainer.new()
	_op_linha.name = "Opcoes"
	_op_linha.alignment = FlowContainer.ALIGNMENT_CENTER
	_op_linha.add_theme_constant_override("h_separation", 6)
	_op_linha.add_theme_constant_override("v_separation", 6)
	_op_linha.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_op_linha.offset_left = 10
	_op_linha.offset_right = -230
	_op_linha.offset_bottom = -110
	_op_linha.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_op_linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_op_linha)
	# passar de unha
	_bt_volta = _botao_icone("un_volta", passar.bind(-1), 88.0)
	_bt_vai = _botao_icone("un_vai", passar.bind(1), 88.0)
	_bt_volta.name = "Anterior"
	_bt_vai.name = "Proxima"
	_bt_volta.tooltip_text = Dados.t("un_anterior")
	_bt_vai.tooltip_text = Dados.t("un_proxima")
	_ui.add_child(_bt_volta)
	_ui.add_child(_bt_vai)
	_bt_pronto = Tema.botao(Dados.t("cab_pronto"), _pronto, Vector2(206, 84))
	_bt_pronto.name = "Pronto"
	_bt_pronto.focus_mode = Control.FOCUS_NONE
	Tema.letra(_bt_pronto, 24)
	Tema.pintar_botao(_bt_pronto, Tema.SUCESSO)
	_ui.add_child(_bt_pronto)
	_bt_tirar = Tema.botao(Dados.t("un_tirar_ja"), func(): _luz["tirar"] = true, Vector2(240, 72))
	_bt_tirar.name = "Tirar"
	_bt_tirar.focus_mode = Control.FOCUS_NONE
	_bt_tirar.visible = false
	Tema.letra(_bt_tirar, 21)
	_ui.add_child(_bt_tirar)
	var lamp := _botao_icone("cab_olho_dica", func():
		_dica_t = 6.0
		_falta_t = 0.0, 72.0)
	lamp.name = "Dica"
	lamp.tooltip_text = Dados.t("cab_dica")
	lamp.visible = nivel >= 1
	_ui.add_child(lamp)
	_botoes["_dica"] = lamp
	_mao_guia = TextureRect.new()
	_mao_guia.texture = Visuais.icone("mao_gesto")
	_mao_guia.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mao_guia.size = Vector2(84, 84)
	_mao_guia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mao_guia.visible = false
	_ui.add_child(_mao_guia)
	if tela.bt_x != null:
		tela.bt_x.move_to_front()


func _botao_icone(icone: String, f: Callable, lado: float) -> Button:
	var b := Tema.botao("", f, Vector2(lado, lado))
	b.focus_mode = Control.FOCUS_NONE
	b.icon = Visuais.icone(icone)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


func _disco(cor: Color, marcado: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(40)
	s.border_color = BRANCO if marcado else cor.darkened(0.35)
	s.set_border_width_all(5 if marcado else 3)
	return s


## Onde a unha (ou a mão) pode aparecer sem nada por cima.
func _area() -> Rect2:
	var a := get_viewport_rect().size
	if terminou:
		return Rect2(40, 40, a.x - 80, a.y - 80)
	return Rect2(262, 132, a.x - 262.0 - 118.0, a.y - 132.0 - 186.0)


func _arrumar() -> void:
	var a := get_viewport_rect().size
	_esc = clampf(get_viewport().get_final_transform().get_scale().x, 0.5, 1.0 if Graficos.qualidade == "desempenho" else 2.0)
	var quer := Vector2i((a * _esc).round())
	if _vp.size != quer:
		_vp.size = quer
	var r := _area()
	var meio := r.get_center().x
	_bt_volta.position = Vector2(r.position.x + 10.0, r.get_center().y - 40.0)
	_bt_vai.position = Vector2(r.end.x - 78.0, r.get_center().y - 40.0)
	_bt_pronto.position = a - _bt_pronto.size - Vector2(14, 12)
	(_botoes["_dica"] as Control).position = Vector2(a.x - 88.0, a.y - 184.0)
	_bt_tirar.position = Vector2(meio - _bt_tirar.size.x / 2.0, a.y - 190.0)
	if _spa != null:
		_spa.arrumar(a, r)
	for c: Control in [_dica_caixa, _balao, _fila]:
		Tema.justo(c)
	_fila.position = Vector2(meio - _fila.size.x / 2.0, 12.0)
	_dica_caixa.position = Vector2(clampf(meio - _dica_caixa.size.x / 2.0, 262.0, a.x - _dica_caixa.size.x - 104.0), 78.0)
	_balao.position = Vector2(a.x - _balao.size.x - 14.0, 104.0)


func _opcoes_de(f: String) -> Array:  # [chave do texto, ícone ou cor]
	match f:
		"cuticula": return [["un_op_palito", "un_palito"], ["un_op_alicate", "un_alicate"]]
		"lixa": return UnhaViva.FORMAS.map(func(k): return ["un_forma_" + k, "un_forma_" + k])
		"esmalte": return PedidoUnhas.CORES.keys().map(func(k): return ["un_cor_" + k, Color(PedidoUnhas.CORES[k])])
		"francesa": return PedidoUnhas.PONTAS.map(func(k): return ["un_cor_" + k, Color(PedidoUnhas.CORES[k])])
		"alongar": return MaterialUnha.ORDEM.map(func(k): return ["un_mat_" + k, "un_mat_" + k]) + MaterialUnha.TECNICAS.map(func(k): return ["un_tec_" + k, "un_tec_" + k])
		"lixadeira": return MaterialUnha.BROCAS.map(func(k): return ["un_broca_" + k, "un_broca_" + k])
		"cabine": return MaterialUnha.TEMPOS.map(func(k): return ["un_luz_%d" % k, "un_luz_%d" % k])
		"enfeite": return UnhaViva.ENFEITES.map(func(k): return ["un_enf_" + k, "un_enf_" + k]) + [["un_enf_", "un_enf_nada"]]
	return []


func escolher(f: String) -> void:
	if terminou or _ocupado:
		return
	_soltar()
	_completar()
	if _spa != null:
		return
	if f == "cabine" and not unhas.any(MaterialUnha.tem_gel):
		Visuais.tocar("encaixe_torto", -6.0)
		dizer(Dados.t("un_sem_gel"))
		return
	ferramenta = f
	_mostrar_opcoes()
	_trocar_mao()
	_falta_t = 0.0
	if f == "lixa_pe" and atual >= 0:
		ir_para(-1)


func _mostrar_opcoes() -> void:
	Forma.remover_filhos(_op_linha)
	var ops := _opcoes_de(ferramenta)
	for i in ops.size():
		var b: Button
		var marcado: bool = int(opcoes.get(ferramenta, -1)) == i or (ferramenta == "alongar" and i - 3 == int(opcoes["tecnica"]))
		if ops[i][1] is Color:
			b = Tema.botao("", opcao.bind(i), Vector2(52, 52))
			for e in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(e, _disco(ops[i][1], marcado))
		elif ferramenta == "enfeite":
			b = _botao_icone(ops[i][1], opcao.bind(i), 62.0)
			Tema.pintar_botao(b, Tema.DESTAQUE if marcado else Tema.CREME)
		else:
			b = Tema.botao(Dados.t(ops[i][0]), opcao.bind(i), Vector2(0, 58))
			Tema.letra(b, 18)
			b.icon = Visuais.icone(ops[i][1])
			b.add_theme_constant_override("icon_max_width", 42)
			Tema.pintar_botao(b, Tema.DESTAQUE if marcado else Tema.CREME)
		b.tooltip_text = Dados.t(ops[i][0])
		b.focus_mode = Control.FOCUS_NONE
		b.name = "Op_%d" % i
		_op_linha.add_child(b)


func opcao(i: int) -> void:
	if terminou or _ocupado:
		return
	if ferramenta == "cabine":
		_secar(i)
		return
	if ferramenta == "alongar" and i >= 3:
		opcoes["tecnica"] = i - 3
	else:
		opcoes[ferramenta] = i
	Visuais.tocar("pop_ui", -10.0)
	_mostrar_opcoes()
	_trocar_mao()


func cor_na_mao() -> Color:
	match ferramenta:
		"esmalte": return Color(PedidoUnhas.CORES.values()[int(opcoes["esmalte"])])
		"francesa": return Color(PedidoUnhas.CORES[PedidoUnhas.PONTAS[int(opcoes["francesa"])]])
	return ROSADO


func _trocar_mao() -> void:
	var m: String = {"esponja": "unhas_esponja", "cuticula": ["palito_cuticula", "alicate_cuticula"][int(opcoes["cuticula"])], "lixa": "lixa_unha", "lixa_pe": "lixa_pe",
		"algodao": "unhas_algodao", "enfeite": "", "lixadeira": "lixadeira", "cabine": ""}.get(ferramenta, "pincel_esmalte")
	if m != _mao_modelo or m == "":
		_mao_modelo = m
		Forma.remover_filhos(_mao)
		_broca = null
		if m != "":
			_mao.add_child(Visuais.modelo("oficina", m, "", Vector3(0.05, 0.05, 0.1), {"cru": true}))
	if ferramenta == "enfeite":
		var i := int(opcoes["enfeite"])
		if i < UnhaViva.ENFEITES.size():
			var mi := MeshInstance3D.new()
			mi.mesh = UnhaViva.malha_enfeite(UnhaViva.ENFEITES[i])
			_mao.add_child(mi)
	elif m == "lixadeira":
		for b: String in MaterialUnha.BROCAS:
			var no := _mao.find_child("broca_" + b, true, false) as Node3D
			no.visible = b == MaterialUnha.BROCAS[int(opcoes["lixadeira"])]
			if no.visible:
				_broca = no
	elif m == "pincel_esmalte":
		(_mao.find_child("esmalte", true, false) as MeshInstance3D).material_override = Forma.material(cor_na_mao(), 0.85)


# --- Ir de uma unha pra outra ------------------------------------------------------------------------------

func ir_para(k: int) -> void:
	if terminou or _ocupado or _spa != null:
		return
	_soltar()
	_completar()
	if k != atual:
		Visuais.tocar("whoosh", -16.0, 1.5)
	atual = k
	if k >= 0:
		_comp = maxf((unhas[k] as UnhaViva).comprimento(), 1.0)
	_falta_t = 0.0


## A próxima (ou a anterior). Da mão inteira, entra pela ponta.
func passar(lado: int) -> void:
	if atual < 0:
		ir_para(0 if lado > 0 else unhas.size() - 1)
	elif atual + lado < 0 or atual + lado >= unhas.size():
		ir_para(-1)
	else:
		ir_para(atual + lado)


# --- Ponteiro -----------------------------------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if terminou or _ocupado:
		return
	if e is InputEventMouseMotion:
		_por_tecla = false
		_ponta = _com_dedo(e.position)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_por_tecla = false
			_ponta = _com_dedo(e.position)
			if e.pressed:
				_apertar()
			else:
				_soltar()
			accept_event()
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			passar(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			accept_event()


## No celular o dedo tapa a ferramenta: ela trabalha um pouco acima dele.
func _com_dedo(p: Vector2) -> Vector2:
	return p + Vector2(0, -44) if Jogo.usar_toque() else p


func _apertar() -> void:
	_ant = _ponta
	if _spa != null:
		_apertado = true
		return
	if ferramenta == "cabine":
		return
	var h := _unha_em(_ponta)
	if h.is_empty() and not ferramenta in DE_LONGE:
		_desliza = _ponta
		return
	if atual < 0 and not ferramenta in DE_LONGE:  # de longe não dá pra trabalhar: chega perto
		ir_para(h["i"])
		return
	_apertado = true
	if ferramenta == "alongar":
		if int(opcoes["tecnica"]) == 1:
			_colar_tip(h["i"])
		else:
			_puxando = h["i"]
	elif ferramenta == "enfeite":
		_grudar(h)
	elif ferramenta == "cuticula" and int(opcoes["cuticula"]) == 1:
		if (unhas[h["i"]] as UnhaViva).tirar_pele(h["x"]):
			Visuais.tocar("cortar", -6.0, 1.5)
			_mexeu(h["i"])
			_mao_dele.atualizar()
			_faiscar(_ponto_no_mundo(_ponta), 8)


func _soltar() -> void:
	var de := _desliza
	_desliza = Vector2.INF
	if _apertado and ferramenta == "alongar" and _puxando >= 0:
		_comp = maxf((unhas[_puxando] as UnhaViva).comprimento(), 1.0)
	_puxando = -1
	_apertado = false
	if _gotas != null:
		_gotas.emitting = false
	if de != Vector2.INF and absf(_ponta.x - de.x) > 90.0:
		passar(1 if _ponta.x < de.x else -1)


func _unhandled_key_input(e: InputEvent) -> void:
	if terminou or _ocupado or not e is InputEventKey or not e.pressed or e.echo:
		return
	var n: int = e.keycode - KEY_1 if e.keycode >= KEY_1 and e.keycode <= KEY_9 else (9 if e.keycode == KEY_0 else -1)
	if e.keycode == KEY_MINUS:
		n = 10
	if _spa != null:
		if n >= 0 and n < SpaPes.FERRAMENTAS.size():
			_spa.escolher(SpaPes.FERRAMENTAS[n])
		elif e.keycode in [KEY_Q, KEY_E]:
			_spa.pegar_sal(SpaPes.ESSENCIAS.keys()[posmod(SpaPes.ESSENCIAS.keys().find(_spa.essencia) + (1 if e.keycode == KEY_E else -1), 3)])
		else:
			return
	elif n >= 0:
		if n < ferramentas.size():
			escolher(ferramentas[n])
	elif ferramenta == "cabine" and e.keycode in [KEY_Z, KEY_X, KEY_C]:
		opcao([KEY_Z, KEY_X, KEY_C].find(e.keycode))
	elif e.keycode in [KEY_Q, KEY_E]:
		passar(-1 if e.keycode == KEY_Q else 1)
	else:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if terminou or _ocupado:
		return
	if e.is_action("interagir_tecla") and not e.is_echo():
		if e is InputEventKey and e.keycode == KEY_E:  # o E aqui passa de unha; quem usa a ferramenta é o espaço ou o controle
			return
		_por_tecla = true
		if e.is_pressed():
			_apertar()
		else:
			_soltar()
		get_viewport().set_input_as_handled()
	elif e is InputEventJoypadButton and e.pressed and _spa != null:
		if not e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			return
		var todas := SpaPes.FERRAMENTAS
		_spa.escolher(todas[posmod(todas.find(_spa.ferramenta) + (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), todas.size())])
		get_viewport().set_input_as_handled()
	elif e is InputEventJoypadButton and e.pressed:
		if e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			var lista := ferramentas.filter(func(f): return f != "cabine")
			escolher(lista[posmod(lista.find(ferramenta) + (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), lista.size())])
		elif e.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
			passar(1 if e.button_index == JOY_BUTTON_DPAD_RIGHT else -1)
		else:
			return
		get_viewport().set_input_as_handled()


func _teclas(delta: float) -> void:
	var v := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
	if v.length() > 0.15:
		_por_tecla = true
		_ponta = (_ponta + v * 430.0 * delta).clamp(Vector2(40, 40), get_viewport_rect().size - Vector2(40, 120))


# --- Da tela pra unha e de volta ------------------------------------------------------------------------

func na_tela(p: Vector3) -> Vector2:
	return _cam.unproject_position(p) / _esc


## Um ponto (u, t) da unha `k` na tela.
func ponto_da_unha(k: int, u: float, t: float, sobe := 0.03) -> Vector2:
	return na_tela(_mao_dele.nos[k].global_transform * (unhas[k] as UnhaViva).lugar(u, t, sobe))


func _xz(k: int, p: Vector2) -> Vector2:
	var inv := _mao_dele.nos[k].global_transform.affine_inverse()
	return UnhaViva.raio(inv * _cam.project_ray_origin(p * _esc), (inv.basis * _cam.project_ray_normal(p * _esc)).normalized())


## A unha embaixo de `p`: {i, x, z, u, t}. A da câmera vale também um pouco em volta.
func _unha_em(p: Vector2) -> Dictionary:
	var ordem := range(unhas.size())
	if atual >= 0:
		ordem.erase(atual)
		ordem.push_front(atual)
	for k: int in ordem:
		var q := _xz(k, p)
		var u: UnhaViva = unhas[k]
		var folga := 0.34 if k == atual else 0.04
		if absf(q.x) < 0.5 + folga and q.y > -folga and q.y < u.comprimento() + folga * (2.0 if ferramenta == "alongar" else 1.0):
			var d := u.uv_de(q.x, q.y)
			return {"i": k, "x": q.x, "z": q.y, "u": d.x, "t": d.y}
	return {}


## Onde a ferramenta encosta: na unha, na pele ou na mesa.
func _ponto_no_mundo(p: Vector2) -> Vector3:
	var h := _unha_em(p)
	if not h.is_empty():
		var u: UnhaViva = unhas[h["i"]]
		return _mao_dele.nos[h["i"]].global_transform * (Vector3(h["x"], UnhaViva.alto(clampf(h["x"], -0.5, 0.5), clampf(h["z"], 0.0, u.comprimento())) + 0.04, -float(h["z"])))
	var alto := _mao_dele.nos[maxi(atual, 0)].global_position.y * (1.0 if atual >= 0 else 1.25)
	var de := _cam.project_ray_origin(p * _esc)
	var dir := _cam.project_ray_normal(p * _esc)
	return de + dir * ((alto - de.y) / dir.y)


func raio_px() -> float:  # do toque da ferramenta, na unha da câmera (ou na mão inteira)
	var no := _mao_dele.nos[maxi(atual, 0)]
	var e := no.global_transform.basis.get_scale().x
	return float(RAIO.get(ferramenta, 0.2)) * na_tela(no.global_position).distance_to(na_tela(no.global_position + _cam.global_basis.x * e))


# --- Usar a ferramenta -------------------------------------------------------------------------------------

func _usar(delta: float) -> void:
	var passos := clampi(ceili(_ant.distance_to(_ponta) / maxf(raio_px() * 0.55, 5.0)), 1, 6)
	if ferramenta == "lixadeira":
		_esquentar(delta, _ant.distance_to(_ponta))
		if not _apertado:
			return
	for k in passos:
		_passar(_ant.lerp(_ponta, (k + 1.0) / passos), _ant.lerp(_ponta, float(k) / passos), delta / passos)
	_ant = _ponta
	_mao_dele.atualizar()
	_som_t -= delta
	if _som_t <= 0.0 and SONS.has(ferramenta) and not (ferramenta == "cuticula" and int(opcoes["cuticula"]) == 1):
		_som_t = 0.24 if ferramenta in ["lixa", "lixa_pe"] else 0.34
		Visuais.tocar(SONS[ferramenta], -13.0, {"lixa": 1.9, "lixa_pe": 1.3, "esmalte": 0.7, "gel": 0.6, "francesa": 0.8, "cuticula": 1.5, "lixadeira": 1.7}.get(ferramenta, 1.1))


func _passar(p: Vector2, antes: Vector2, dt: float) -> void:
	if ferramenta in DE_LONGE:
		_na_pele(p, p.distance_to(antes), dt)
		if ferramenta == "lixa_pe":
			return
	if ferramenta == "alongar":
		if _puxando >= 0:
			var feito: UnhaViva = unhas[_puxando]
			var mat: String = MaterialUnha.ORDEM[int(opcoes["alongar"])]
			if feito.esticar(minf(_xz(_puxando, p).y, feito.comprimento() + dt * float(MaterialUnha.MATERIAIS[mat]["puxa"]))):
				feito.material = mat
				feito.relevo = maxf(feito.relevo, float(MaterialUnha.MATERIAIS[mat]["relevo"]) * smoothstep(0.9, 1.15, feito.comprimento()))
				_mexeu(_puxando)
		return
	var h := _unha_em(p)
	if h.is_empty():
		return
	var k: int = h["i"]
	var u: UnhaViva = unhas[k]
	var x: float = h["x"]
	var z: float = h["z"]
	match ferramenta:
		"esponja":
			if u.limpar(x, z, RAIO["esponja"], dt * 3.2 + 0.02) > 0.0:
				_mexeu(k)
		"cuticula":
			if int(opcoes["cuticula"]) == 0 and z < UnhaViva.AVANCO + 0.42 and u.empurrar(x, dt * 2.6) > 0.0:
				_mexeu(k)
		"lixa":
			var q := _xz(k, antes)
			var anda := minf(absf(x - q.x) + absf(z - q.y) * 0.4, 0.5)
			if u.relevo > 0.0 and z > 0.25 and z < u.comprimento() - 0.20:  # no corpo da unha a lixa alisa, devagar
				u.alisar(anda * 0.085)
				_levantar_po(u, anda * 0.008)
				_mexeu(k)
			elif u.lixar(x, z, anda * 0.55, UnhaViva.FORMAS[int(opcoes["lixa"])]) > 0.0005:
				_mexeu(k)
		"esmalte":
			u.pintar(x, z, RAIO["esmalte"], cor_na_mao())
			_mexeu(k)
		"francesa":
			u.marcar(0, x, z, RAIO["francesa"], cor_na_mao())
			_mexeu(k)
		"gel":
			u.marcar(1, x, z, RAIO["gel"])
			_mexeu(k)
		"algodao":
			u.apagar(x, z, RAIO["algodao"], dt * 7.0 + 0.04)
			_mexeu(k)
		"lixadeira": _com_a_broca(k, u, x, z, dt)
		"enfeite": _grudar(h)


## A ponta postiça dá o comprimento na hora; a emenda fica pra lixa.
func _colar_tip(k: int) -> void:
	var u: UnhaViva = unhas[k]
	if u.comprimento() > 1.45:
		return
	for n in 14:
		u.esticar(1.50 + n * 0.005)
	u.material = MaterialUnha.ORDEM[int(opcoes["alongar"])]
	u.relevo = MaterialUnha.EMENDA
	u.emenda = true
	_comp = u.comprimento()
	_apertado = false
	Visuais.tocar("encaixe_bom", -5.0)
	_faiscar(_mao_dele.nos[k].global_position + Vector3(0, 0.02, 0), 8)
	_mexeu(k)
	_mao_dele.atualizar()


## Cada broca tem um serviço: o cone alisa, a bolinha limpa a cutícula, o cilindro gasta a ponta e o feltro dá brilho.
func _com_a_broca(k: int, u: UnhaViva, x: float, z: float, dt: float) -> void:
	match MaterialUnha.BROCAS[int(opcoes["lixadeira"])]:
		"cone":
			if u.relevo > 0.0 and z > 0.20:
				u.alisar(dt * 0.85)
				_levantar_po(u, dt * 0.055)
			elif z > 0.1 and u.media(1) > 0.0:  # em cima de gel pronto, tira o gel
				u.apagar(x, z, 0.20, dt * 5.0)
				_levantar_po(u, dt * 0.04)
		"bola":
			if z < UnhaViva.AVANCO + 0.42:
				u.empurrar(x, dt * 3.6)
				if absf(x) > 0.24 and not u.peles.is_empty() and u.tirar_pele(x):
					Visuais.tocar("cortar", -8.0, 1.7)
		"lixa":
			if z > u.comprimento() - 0.42:
				u.lixar(x, z, dt * 2.1, UnhaViva.FORMAS[int(opcoes["lixa"])])
				_levantar_po(u, dt * 0.035)
		"feltro":
			if u.passou > 0.0:
				u.passou = maxf(u.passou - dt * 0.55, 0.0)
				u.cura = minf(u.cura, MaterialUnha.QUEIMA + u.passou * 1.6)
				if u.passou == 0.0:
					Visuais.tocar("brilho", -6.0)
	_mexeu(k)


## Pó de lixa: o coletor engole; sem ele, assenta na unha e a esponja tem que passar antes do esmalte.
func _levantar_po(u: UnhaViva, f: float) -> void:
	if _coletor == null:
		u.empoeirar(f)


## Broca parada no mesmo lugar esquenta: ele avisa, e depois puxa a mão.
func _esquentar(delta: float, andou: float) -> void:
	var em_cima := not _unha_em(_ponta).is_empty()
	_calor += delta * ((0.62 if andou < 1.2 else 0.05) if em_cima else -0.4)
	_calor = maxf(_calor, 0.0)
	if _calor > 0.55 and not _avisou_calor:
		_avisou_calor = true
		dizer(Dados.t("un_esquentando"), 2.0, "medio")
	if _calor > 1.0:
		_calor = 0.0
		_avisou_calor = false
		pedido["sustos"] = int(pedido["sustos"]) + 1
		dizer(Dados.t("un_esquentou"), 2.6, "bravo")
		_soltar()


func _mexeu(k: int) -> void:
	_mexida[k] = true


func _grudar(h: Dictionary) -> void:
	var u: UnhaViva = unhas[h["i"]]
	var i := int(opcoes["enfeite"])
	var antes := u.enfeite
	u.enfeite = UnhaViva.ENFEITES[i] if i < UnhaViva.ENFEITES.size() else ""
	u.onde = _cabe_enfeite(u, h)
	if u.enfeite != antes:
		Visuais.tocar("encaixe_bom" if u.enfeite != "" else "pop_ui", -6.0)
	_mao_dele.atualizar()
	_mexeu(h["i"])


func _cabe_enfeite(u: UnhaViva, h: Dictionary) -> Vector2:  # longe das beiradas: enfeite pendurado parece solto
	var c := u.comprimento()
	return Vector2(clampf(h["u"], -0.42, 0.42), clampf(h["t"], 0.40 / c, maxf(1.0 - 0.34 / c, 0.42 / c)))


## Esponja tira o pó, lixa de pé tira a pele seca: o que estiver embaixo dela na mão ou no pé.
func _na_pele(p: Vector2, andou: float, dt: float) -> void:
	var tipo := "po" if ferramenta == "esponja" else "seca"
	var mudou := false
	var rende := 1.0
	if tipo == "seca" and pedido.has("spa"):  # pele amolecida sai fácil; seca, arranha
		rende = lerpf(0.42, 2.3, float(pedido["spa"]["maciez"]))
	for m: Dictionary in manchas:
		if m["tipo"] == tipo and float(m["q"]) > 0.0:
			var c := na_tela(_mao_dele.global_transform * (m["p"] as Vector3))
			if c.distance_to(p) < (62.0 if atual < 0 else 150.0):
				m["q"] = maxf(float(m["q"]) - (minf(andou * 0.006, 0.20) + dt * 0.4) * rende, 0.0)
				mudou = true
	if mudou:
		_mao_dele.pintar_manchas()


## Gel só endurece na luz: a mão entra na cabine, o sensor acende e o visor conta. O botão é o tempo (MaterialUnha.TEMPOS).
func _secar(botao: int) -> void:
	var com_gel := unhas.filter(MaterialUnha.tem_gel)
	if com_gel.is_empty():
		Visuais.tocar("encaixe_torto", -6.0)
		dizer(Dados.t("un_sem_gel"))
		return
	var volta := atual
	ir_para(-1)
	_ocupado = true
	_op_linha.visible = false
	var pes: bool = pedido["parte"] == "pes"
	var longe := Vector3(0.0 if pes else 0.030, -0.012, -1.5)
	var perto := Vector3(longe.x, -0.012, -0.60 if pes else -0.43)
	var total: int = MaterialUnha.TEMPOS[botao]
	_cabine.position = longe
	_cabine.visible = true
	_cabine.apertar(botao)
	_cabine.sensor(false)
	_cabine.acender(0.0)
	_cabine.mostrar(str(total))
	_luz = {"total": float(total), "falta": float(total), "rapidez": total / float(MaterialUnha.SEGUNDO[total]), "unhas": com_gel, "ligada": false, "volta": volta, "longe": longe, "avisou": false}
	Visuais.tocar("bip_caixa", -8.0, 1.2)
	var tw := create_tween()
	tw.tween_property(_cabine, "position", perto, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_mao_dele, "position", Vector3(0, 0.030 if not pes else 0.034, -0.345 if pes else -0.250), 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():  # o sensor viu a mão: liga sozinha
		_cabine.sensor(true)
		Visuais.tocar("brilho", -6.0, 0.7)
		_luz["ligada"] = true
		_bt_tirar.visible = true)


## A luz ligada, quadro a quadro: o gel endurece (ou queima) na frente de quem olha.
func _iluminar(delta: float) -> void:
	var seg := minf(delta * float(_luz["rapidez"]), float(_luz["falta"]))
	_luz["falta"] = float(_luz["falta"]) - seg
	var acesa := minf((float(_luz["total"]) - float(_luz["falta"])) / 6.0, 1.0)
	_cabine.acender(acesa * (0.92 + 0.08 * sin(tempo * 9.0)))
	for u: UnhaViva in _luz["unhas"]:
		MaterialUnha.iluminar(u, seg)
		var k := unhas.find(u)
		_mao_dele.clarao(k, acesa * 0.25)
		_mexeu(k)
	_mao_dele.atualizar()
	_cabine.mostrar(str(ceili(float(_luz["falta"]))))
	if not _luz["avisou"] and (_luz["unhas"] as Array).any(func(u): return u.passou > 0.10):
		_luz["avisou"] = true
		dizer(Dados.t("un_luz_quente"), 2.4, "bravo")
	if float(_luz["falta"]) <= 0.01 or _luz.has("tirar"):
		_luz["ligada"] = false
		_sair_da_luz()


func _sair_da_luz() -> void:
	_bt_tirar.visible = false
	_cabine.sensor(false)
	_cabine.mostrar("OK" if not _luz.has("tirar") else "--")
	Visuais.tocar("bip_caixa", -8.0, 1.5)
	var tw := create_tween()
	tw.tween_method(func(v: float):
		_cabine.acender(v)
		for u in _luz["unhas"]:
			_mao_dele.clarao(unhas.find(u), v * 0.25), 1.0, 0.0, 0.35)
	tw.tween_property(_mao_dele, "position", Vector3.ZERO, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(_cabine, "position", _luz["longe"] as Vector3, 0.55).set_delay(0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_cabine.visible = false
		_ocupado = false
		_op_linha.visible = true
		_contar()
		_falta_t = 0.0
		var mole: bool = (_luz["unhas"] as Array).any(func(u): return not u.curado)
		var queimou: bool = (_luz["unhas"] as Array).any(func(u): return u.passou > 0.20)
		if queimou:
			pedido["sustos"] = int(pedido["sustos"]) + 1
			dizer(Dados.t("un_amarelou"), 3.4, "medio")
		elif mole:
			Visuais.tocar("encaixe_torto", -8.0)
			dizer(Dados.t("un_grudando"), 3.4, "medio")
		else:
			Visuais.tocar("estrela_charme", -6.0)
			for u in _luz["unhas"]:
				_faiscar(_mao_dele.nos[unhas.find(u)].global_position, 6)
		if int(_luz["volta"]) >= 0 and not _falta_geral().is_empty():
			ir_para(int(_luz["volta"])))


# --- Quadro a quadro ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _cam == null:
		return
	tempo += delta
	_sol.directional_shadow_max_distance = 1.6  # o Graficos estica a sombra pro tamanho da loja
	if not terminou and not _ocupado:
		_teclas(delta)
	_arrumar()
	_camera(delta)
	if _spa != null:
		_spa.andar(delta, _ponta, _apertado, _ant.distance_to(_ponta) if _apertado else 0.0)
		_ant = _ponta
	elif _apertado and not terminou and not _ocupado:
		_usar(delta)
	elif _calor > 0.0:
		_calor = maxf(_calor - delta * 0.5, 0.0)
		_avisou_calor = _avisou_calor and _calor > 0.2
	if _ocupado and _luz.get("ligada", false):
		_iluminar(delta)
	if _broca != null and _apertado and not Acesso.calma:
		_broca.rotate_z(delta * 47.0)
	if _helice != null:
		_helice.rotate_y(delta * (26.0 if _apertado and ferramenta in ["lixa", "lixadeira", "lixa_pe"] else 4.0))
	_por_molde()
	_segurar()
	_falta_t -= delta
	_dica_t -= delta
	if _falta_t <= 0.0 and not terminou:
		_falta_t = 0.2
		_completar()
		_contar()
		_ver_o_que_falta()
	_guiar()
	_balao_t -= delta
	_balao.visible = _balao_t > 0.0
	_balao.modulate.a = clampf(_balao_t * 2.0, 0.0, 1.0)


## Enquadra um pedaço da mesa (`meio`, `largo` × `alto` em metros) no retângulo livre da tela, olhando de `dir`.
func _enquadrar(meio: Vector3, largo: float, alto: float, dir: Vector3, cima: Vector3) -> Transform3D:
	var tam := get_viewport_rect().size
	var r := _area()
	var mpp := maxf(alto / r.size.y, largo / r.size.x)
	var dist := mpp * tam.y / (2.0 * tan(deg_to_rad(ABERTURA / 2.0)))
	var b := Basis.looking_at(-dir, cima)
	var fora := (r.get_center() - tam / 2.0) * mpp
	return Transform3D(b, meio + dir * dist - b.x * fora.x + b.y * fora.y)


func _camera(delta: float) -> void:
	var alvo: Transform3D
	var pes: bool = pedido["parte"] == "pes"
	if atual < 0:
		var dir := Vector3(0, 1.0, 0.62 if terminou else 0.42).normalized()
		alvo = _enquadrar(Vector3(0, 0.05, 0.060 if terminou else 0.035) if pes else Vector3(0.022, 0.05, -0.005), 0.56 if pes else 0.36, (0.44 if terminou else 0.34) if pes else (0.36 if terminou else 0.30), dir, Vector3.FORWARD)
		if _spa != null:
			alvo = _enquadrar(Vector3(0, 0.06, 0.055), 1.02, 0.74, Vector3(0, 1.0, 0.66).normalized(), Vector3.FORWARD)
		elif _ocupado:  # baixa um pouco, pra ver a mão entrando pela boca da cabine
			var e := 1.5 if pes else 1.0
			alvo = _enquadrar(Vector3(0.015, 0.06 * e, -0.285 * e), 0.68 * e, 0.44 * e, Vector3(0.10, 0.80, 0.72).normalized(), Vector3.UP)
	else:
		var no := _mao_dele.nos[atual]
		var e := no.global_transform.basis.get_scale()
		var ponta := -no.global_basis.z
		ponta = Vector3(ponta.x, 0, ponta.z).normalized()
		var comp := _comp * e.z
		var meio := no.global_position + ponta * comp * 0.44 + Vector3(0, 0.1 * e.x, 0)
		alvo = _enquadrar(meio, e.x * 2.4, maxf(comp, e.z * 1.05) * 1.30, (Vector3.UP - ponta * 0.25).normalized(), ponta)
	_cam.global_transform = alvo if delta > 50.0 else _cam.global_transform.interpolate_with(alvo, 1.0 - exp(-8.0 * delta))


## A ferramenta na ponta do dedo, com o cabo pra direita de quem joga.
func _segurar() -> void:
	if _spa != null:
		_mao.visible = (_apertado or not Jogo.usar_toque()) and not _em_botao()
		_gotas.emitting = false
		if _mao.visible:
			_mao.visible = _spa.segurar(_mao, _spa_ponto(), _cam.global_basis.x, _cam.global_basis.y, _cam.global_basis.z, _apertado)
		return
	_mao.visible = not terminou and not _ocupado and _desliza == Vector2.INF and _mao.get_child_count() > 0 and (_apertado or not Jogo.usar_toque()) and not _em_botao()
	if not _mao.visible:
		_gotas.emitting = false
		return
	var p := _ponto_no_mundo(_ponta)
	var perto := atual >= 0
	var x := _cam.global_basis.x
	var y := _cam.global_basis.y
	var z := _cam.global_basis.z
	var treme := sin(tempo * 21.0) if _apertado and not Acesso.calma else 0.0
	match _mao_modelo:
		"pincel_esmalte":
			var cabo := (x * 0.62 - y * 0.40 + z * 0.68).normalized()
			var lado := cabo.cross(z).normalized()
			_mao.global_transform = Transform3D(Basis(lado, cabo, lado.cross(cabo)).scaled(Vector3.ONE * (0.62 if ferramenta != "francesa" else 0.50)), p)
		"lixa_unha":
			var eixo := (x * 0.97 - y * 0.16 + z * 0.14).normalized()
			var cara := z * 0.80 - y * 0.55
			cara = (cara - eixo * cara.dot(eixo)).normalized()
			_mao.global_transform = Transform3D(Basis(eixo, cara, eixo.cross(cara)).scaled(Vector3.ONE * 0.72), p + eixo * (0.030 + treme * 0.002) + y * 0.004)
		"palito_cuticula", "alicate_cuticula":
			var eixo := (x * 0.70 - y * 0.42 + z * 0.56).normalized()
			var cara := (z - eixo * z.dot(eixo)).normalized()
			var palito := _mao_modelo == "palito_cuticula"
			var e := 0.85 if palito else 0.70
			_mao.global_transform = Transform3D(Basis(eixo, cara, eixo.cross(cara)).scaled(Vector3.ONE * e), p + eixo * (0.095 if palito else 0.034) * e)
		"lixa_pe":
			var eixo := (-x * 0.92 + y * 0.30 - z * 0.14).normalized()
			var cara := -(z - eixo * z.dot(eixo)).normalized()
			_mao.global_transform = Transform3D(Basis(eixo, cara, eixo.cross(cara)), p - eixo * 0.060 + z * 0.014)
		"lixadeira":  # a ponta do modelo é o -Z; encosta o lado da broca
			var cabo := (x * 0.66 - y * 0.44 + z * 0.60).normalized()
			var cara := (z - cabo * z.dot(cabo)).normalized()
			var e := 1.15 if perto else 1.5
			_mao.global_transform = Transform3D(Basis(cara.cross(cabo), cara, cabo).scaled(Vector3.ONE * e), p + cabo * 0.066 * e + z * 0.003)
		"unhas_esponja", "unhas_algodao":
			var e := (0.46 if perto else 0.95) if _mao_modelo == "unhas_esponja" else 0.55
			_mao.global_transform = Transform3D((Basis(z, treme * 0.10) * Basis(x, z, -y)).scaled(Vector3.ONE * e), p)
		_:  # o enfeite já se mostra deitado na unha
			var h := _unha_em(_ponta)
			if h.is_empty():
				_mao.global_transform = Transform3D(Basis(x, z, -y).scaled(Vector3.ONE * 0.05), p)
			elif _apertado:
				_mao.visible = false
			else:
				var u: UnhaViva = unhas[h["i"]]
				_mao.global_transform = _mao_dele.nos[h["i"]].global_transform * MaoViva.lugar_do_enfeite(u, _cabe_enfeite(u, h)).translated_local(Vector3(0, 0.05, 0))
	var jato: Array = {"esponja": [Color("#E9FAFF"), 0.0022 if perto else 0.0042, 0.16], "lixa": [Color("#FFF1E8"), 0.0009, 0.10], "lixa_pe": [Color("#FFF1E8"), 0.0016, 0.14], "algodao": [Color("#F3E6FF"), 0.0012, 0.08], "lixadeira": [Color("#FBEDE4"), 0.0008, 0.19]}.get(ferramenta, [])
	_gotas.emitting = _apertado and not jato.is_empty()
	if not jato.is_empty():
		(_gotas.material_override as StandardMaterial3D).albedo_color = jato[0]
		(_gotas.mesh as SphereMesh).radius = jato[1]
		(_gotas.mesh as SphereMesh).height = jato[1] * 2.0
		_gotas.initial_velocity_min = jato[2] * 0.5
		_gotas.initial_velocity_max = jato[2]
		_gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_gotas.emission_sphere_radius = 0.008 if perto else 0.024
		_gotas.global_position = p
		_gotas.gravity = (_coletor.global_position - p) * 7.0 if _coletor != null and ferramenta in ["lixa", "lixadeira"] else Vector3(0, -0.5, 0)


## Onde a colher e a toalha estão: em cima da água, ou no pé que já saiu.
func _spa_ponto() -> Vector3:
	var alto := 0.16 if _spa.ferramenta == "sais" else 0.36
	var de := _cam.project_ray_origin(_ponta * _esc)
	var dir := _cam.project_ray_normal(_ponta * _esc)
	return de + dir * ((alto - de.y) / dir.y)


## O molde de papel abraça o dedo enquanto a unha é puxada.
func _por_molde() -> void:
	_molde.visible = atual >= 0 and ferramenta == "alongar" and int(opcoes["tecnica"]) == 0 and not terminou and not _ocupado
	if _molde.visible:
		_molde.global_transform = _mao_dele.nos[atual].global_transform * Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, -0.05, 0))


func _em_botao() -> bool:
	return not _apertado and get_viewport().gui_get_hovered_control() is BaseButton


# --- Ajuda ------------------------------------------------------------------------------------------------

func ajuda_acesa() -> bool:
	return nivel <= 1 or _dica_t > 0.0


## Refaz a conta só das unhas que mudaram: as dez de uma vez engasgariam o celular.
func _contar() -> void:
	for k: int in _mexida.keys():
		_falta_de[k] = PedidoUnhas.falta_da_unha(unhas[k], pedido["alvo"][k], pedido)
		_notas_de[k] = PedidoUnhas.notas_da_unha(unhas[k], pedido["alvo"][k], pedido)
	_mexida.clear()
	_notas = PedidoUnhas.notas(unhas, manchas, pedido, _notas_de)


func _falta_geral() -> Dictionary:
	return PedidoUnhas.falta(unhas, manchas, pedido, atual, _falta_de)


func _ver_o_que_falta() -> void:
	if _spa != null:
		_dica.text = _spa.dica() if ajuda_acesa() else Dados.t("spa_passo_livre")
		_dica_caixa.visible = (nivel < 3 or _dica_t > 0.0) and _dica.text != ""
		return
	_falta = _falta_geral()
	for q: String in _lista:
		var ok := float(_notas.get(q, 0.0)) >= PedidoUnhas.PASSA
		var c: Label = _lista[q]
		c.text = "✔" if ok and nivel < 3 else "○"
		c.add_theme_color_override("font_color", AppKit.VERDE if ok and nivel < 3 else Tema.fraco(0.6))
	for k in unhas.size():
		var pronta: bool = (_falta_de[k] as Dictionary).is_empty()
		if pronta and not _feitas[k] and not _apertado:
			_feitas[k] = true
			Visuais.tocar("estrela_charme", -6.0)
			_faiscar(_mao_dele.nos[k].global_position + Vector3(0, 0.02, 0), 14)
			if randf() < 0.45 and _balao_t <= 0.0:
				dizer(Dados.t("un_gostou_%d" % (1 + randi() % 4)), 2.2, "feliz")
		elif not pronta:
			_feitas[k] = false
		_pintar_mini(k, pronta)
	if _falta.is_empty():
		_dica.text = Dados.t("cab_tudo_certo")
	elif ajuda_acesa():
		if int(_falta["unha"]) != atual:
			_dica.text = Dados.t("un_passo_inteira" if int(_falta["unha"]) < 0 else ("un_passo_chegar" if atual < 0 else "un_passo_proxima"))
		else:
			_dica.text = Dados.t("un_passo_" + str(_falta["passo"]), {"cor": Dados.t("un_cor_" + str(_falta.get("cor", "branco"))), "forma": Dados.t("un_forma_" + str(pedido["forma"])),
				"enfeite": Dados.t("un_enf_" + str(_falta.get("enfeite", ""))), "mat": Dados.t("un_mat_" + str(_falta.get("material", "construtor"))), "seg": MaterialUnha.TEMPOS[int(_falta.get("op", 0)) % 3]})
	else:
		_dica.text = Dados.t("cab_a_vontade")
	_dica_caixa.visible = nivel < 3 or _dica_t > 0.0 or _falta.is_empty()


func _pintar_mini(k: int, pronta: bool) -> void:
	var b := _minis[k]
	var s := StyleBoxFlat.new()
	s.bg_color = (unhas[k] as UnhaViva).cor_media()
	s.corner_radius_top_left = 20
	s.corner_radius_top_right = 20
	s.corner_radius_bottom_left = 11
	s.corner_radius_bottom_right = 11
	s.border_color = BRANCO if k == atual else s.bg_color.darkened(0.35)
	s.set_border_width_all(5 if k == atual else 3)
	if k == atual:
		s.shadow_color = Color(Tema.DESTAQUE, 0.9)
		s.shadow_size = 4
	for e in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(e, s)
	b.text = "✔" if pronta and nivel < 3 else ""
	for e in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(e, BRANCO if s.bg_color.get_luminance() < 0.5 else Tema.TEXTO)


## Faltou um cantinho: a ferramenta que fez quase tudo termina o resto. Ninguém caça pixel.
func _completar() -> void:
	if _spa != null or atual < 0 and ferramenta != "esponja":
		return
	var mudou := false
	for k: int in _mexida.keys():
		var u: UnhaViva = unhas[k]
		var fez := false
		match ferramenta:
			"esmalte": fez = u.cobertura() > 0.93 and u.completar("tinta", 3, 0, 255)
			"francesa": fez = u.cobriu_ponta() > 0.90 and u.completar("mapa", 0, int(UnhaViva.H * 0.62), 255)
			"gel": fez = u.media(1) > 0.84 and u.completar("mapa", 1, 0, 255)
			"esponja": fez = u.media(2) < 0.012 and u.completar("mapa", 2, 0, 0)
			"lixa":
				fez = not _apertado and u.acabar_forma(UnhaViva.FORMAS[int(opcoes["lixa"])])
			"cuticula":
				var c := u.nota_cuticula()
				if u.peles.is_empty() and c > 0.88 and c < 0.999:
					u.cuticula.fill(0.0)
					u.tudo_sujo()
					fez = true
		if fez:
			mudou = true
			if atual >= 0:
				Visuais.tocar("brilho", -6.0)
				_faiscar(_mao_dele.nos[k].global_position + Vector3(0, 0.02, 0))
	if mudou:
		_mao_dele.atualizar()


func _faiscar(onde: Vector3, n := 12) -> void:
	var p := Efeitos.rajada(_mundo, onde, Efeitos.COR_BRILHO, n, 0.0042 if atual >= 0 else 0.008, 0.20, 0.0, 0.6)
	if p != null:
		p.spread = 180.0


## Linha pontilhada, contorno branco na ferramenta e a mão que mostra o gesto.
func _guiar() -> void:
	if _spa != null:
		_pontos.multimesh.visible_instance_count = 0
		_mao_guia.visible = nivel == 0 and not _apertado
		_spa.guiar(ajuda_acesa(), 0.5 + 0.5 * sin(tempo * 5.0), _mao_guia)
		return
	var on := ajuda_acesa() and not _falta.is_empty() and not terminou and not _ocupado
	var pulsa := 0.5 + 0.5 * sin(tempo * 5.0)
	var aqui: bool = on and (int(_falta["unha"]) == atual or _falta["passo"] == "cabine")
	var certa: String = _falta.get("ferramenta", "") if aqui else ""
	for f: String in ferramentas:
		PalcoCabelo.contornar(_botoes[f], f == certa and f != ferramenta, pulsa, f == ferramenta)
	var op_certa: int = _falta.get("op", -1) if aqui and certa == ferramenta else -1
	var op_falta := op_certa >= 0 and int(opcoes.get(ferramenta, op_certa if ferramenta != "cabine" else -1)) != op_certa and op_certa < _op_linha.get_child_count()
	for k in _op_linha.get_child_count():
		PalcoCabelo.contornar(_op_linha.get_child(k), op_falta and k == op_certa, pulsa, false)
	var lado := 0
	if on and not aqui and int(_falta["unha"]) >= 0:
		lado = 1 if atual < 0 or int(_falta["unha"]) > atual else -1
	PalcoCabelo.contornar(_bt_inteira, on and not aqui and lado == 0, pulsa, atual < 0)
	PalcoCabelo.contornar(_bt_volta, lado < 0, pulsa, false)
	PalcoCabelo.contornar(_bt_vai, lado > 0, pulsa, false)
	if not terminou:
		PalcoCabelo.contornar(_bt_pronto, _falta.is_empty(), pulsa, false)
	_pontilhar(aqui and certa == ferramenta and not op_falta, pulsa)
	_mao_guia.visible = on and nivel == 0 and not _apertado
	if not _mao_guia.visible:
		return
	if not aqui:
		_apontar(_bt_inteira if lado == 0 else (_bt_vai if lado > 0 else _bt_volta), pulsa)
	elif certa != ferramenta:
		_apontar(_botoes[certa], pulsa)
	elif op_falta:
		_apontar(_op_linha.get_child(op_certa) as Control, pulsa)
	else:
		_mao_guia.position = _gesto(sin(tempo * 2.6)) - Vector2(34, 8)


func _apontar(c: Control, pulsa: float) -> void:
	_mao_guia.position = c.global_position + Vector2(c.size.x * 0.5 - 30.0, c.size.y * 0.45 + 14.0 * pulsa)


## Por onde a mãozinha anda em cada passo (-1 a 1, vai e volta).
func _gesto(v: float) -> Vector2:
	if atual < 0:
		var s := Vector2.ZERO
		var n := 0
		for m: Dictionary in manchas:
			if float(m["q"]) > 0.2 and m["tipo"] == ("po" if _falta["passo"] == "limpar_pele" else "seca"):
				s += na_tela(_mao_dele.global_transform * (m["p"] as Vector3))
				n += 1
		return s / maxi(n, 1) + Vector2(70.0 * v, 0)
	var u: UnhaViva = unhas[atual]
	match str(_falta["passo"]):
		"alisar": return ponto_da_unha(atual, 0.7 * v, 0.55)
		"lixar": return ponto_da_unha(atual, 0.75 * v, 1.0)
		"cuticula": return ponto_da_unha(atual, 0.7 * v, 0.14)
		"pele_solta": return ponto_da_unha(atual, u.peles[0] if not u.peles.is_empty() else 0.0, 0.05) + Vector2(0, 6.0 * v)
		"alongar": return ponto_da_unha(atual, 0.0, 0.9).lerp(na_tela(_mao_dele.nos[atual].global_transform * (pedido["alvo"][atual] as UnhaViva).lugar(0, 1.02)), 0.5 + 0.5 * v)
		"francesinha": return ponto_da_unha(atual, 0.8 * v, 0.88)
		"enfeite": return ponto_da_unha(atual, 0.0, 0.55) + Vector2(0, 8.0 * v)
	return ponto_da_unha(atual, 0.45 * sin(tempo * 1.1), 0.52 + 0.36 * v)


func _pontilhar(on: bool, pulsa: float) -> void:
	var mm := _pontos.multimesh
	mm.visible_instance_count = 0
	if not on or atual < 0:
		return
	var u: UnhaViva = unhas[atual]
	var a: UnhaViva = pedido["alvo"][atual]
	var pts := PackedVector3Array()
	match str(_falta["passo"]):
		"lixar", "alongar":
			var f: String = a.forma
			var cabe := 1.0 if _falta["passo"] == "alongar" else minf(1.0, u.comprimento() / UnhaViva.contorno(f, 0.0))
			for lado in [-1.0, 1.0]:  # os lados afinam antes da ponta
				for k in 6:
					var t := 0.52 + k * 0.08
					var z := lerpf(UnhaViva.inicio_z(1.0), UnhaViva.contorno(f, 1.0) * cabe, t)
					pts.append(Vector3(lado * 0.5 * UnhaViva.afinado(f, t), 0, -z))
			var n := 9 if f != "stiletto" else 3
			for k in n:
				var v := k / (n - 1.0) * 2.0 - 1.0
				pts.append(Vector3(v * 0.5 * UnhaViva.afinado(f, 1.0), 0, -UnhaViva.contorno(f, v) * cabe))
			for k in pts.size():
				pts[k].y = UnhaViva.alto(pts[k].x, -pts[k].z) + 0.07
		"cuticula":
			for k in 11:
				var v := k / 5.0 - 1.0
				pts.append(u.lugar(v * 0.96, (0.27 - 0.06 * v * v) / u.comprimento(), 0.06))
		"pele_solta":
			for l in u.peles:
				for k in 9:
					var g := TAU * k / 9.0 + tempo
					pts.append(Vector3(l * 0.50 + cos(g) * 0.15, 0.34, -0.33 + sin(g) * 0.16))
		"francesinha":
			for k in 13:
				var v := k / 6.0 - 1.0
				pts.append(u.lugar(v * 0.97, UnhaViva.linha_da_ponta(v) - 0.01, 0.05))
		"enfeite":
			for k in 14:
				var g := TAU * k / 14.0 + tempo * 0.6
				pts.append(u.lugar(cos(g) * 0.58, 0.54 + sin(g) * 0.30 / u.comprimento(), 0.06))
		_:  # a volta da unha
			for k in 9:
				pts.append(u.lugar(-1.03, lerpf(0.02, 0.98, k / 8.0), 0.03))
				pts.append(u.lugar(1.03, lerpf(0.02, 0.98, k / 8.0), 0.03))
			for k in range(1, 8):
				var v := k / 4.0 - 1.0
				pts.append(u.lugar(v, 1.03, 0.02))
				pts.append(u.lugar(v, -0.03, 0.04))
	var xf := _mao_dele.nos[atual].global_transform
	var tam := 0.020 * xf.basis.get_scale().x * (1.9 + 0.5 * pulsa)
	mm.visible_instance_count = mini(pts.size(), mm.instance_count)
	for k in mm.visible_instance_count:
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * tam), xf * pts[k]))


# --- O freguês ----------------------------------------------------------------------------------------------

func dizer(texto: String, dura := 2.6, humor := "") -> void:
	_fala.text = "“%s”" % texto
	_balao_t = dura
	if humor != "":
		var som := "resmungo_" + humor
		Visuais.tocar(som, -6.0)


func satisfacao() -> float:
	return PedidoUnhas.satisfacao(unhas, manchas, pedido)


func _pronto() -> void:
	if terminou or _ocupado or _spa != null:
		return
	var s := satisfacao()
	if s < 0.72 and not _avisou:
		_avisou = true
		var pior := ""
		for q: String in _notas:
			if pior == "" or float(_notas[q]) < float(_notas[pior]):
				pior = q
		dizer(Dados.t("cab_ja_acabou", {"falta": PedidoUnhas.desejo(pedido, pior)}), 4.0, "medio")
		_dica_t = 6.0
		_falta_t = 0.0
		return
	terminar(s)


## A mão inteira de novo, sem nada na frente, pra ver o resultado.
func terminar(s: float) -> void:
	ir_para(-1)
	terminou = true
	_pontos.multimesh.visible_instance_count = 0
	_ui.visible = false
	var n := PedidoUnhas.nota(s)
	pedido["final"] = unhas
	pedido["manchas_final"] = manchas
	pedido["satisfacao"] = s
	pedido["notas"] = PedidoUnhas.notas(unhas, manchas, pedido)
	var tw := create_tween()
	tw.tween_interval(0.5 if Acesso.calma else 0.9)
	tw.tween_callback(func():
		var som := "encaixe_" + n
		Visuais.tocar(som, -4.0)
		dizer(Dados.t("un_fim_" + n), 3.0, {"perfeito": "feliz", "bom": "feliz", "torto": "bravo"}[n])
		if n != "torto":
			for no in _mao_dele.nos:
				_faiscar(no.global_position + Vector3(0, 0.02, 0), 7)
			if n == "perfeito" and not Acesso.calma:
				Efeitos.confete_tela(self))
	tw.tween_interval(2.0)
	tw.tween_callback(func(): acabou.emit(n))


func sair() -> void:
	if _vp == null:
		return
	aberto = false
	remove_from_group("palco_mini")
	if is_inside_tree():
		get_viewport().disable_3d = false
		if get_tree().get_nodes_in_group("palco_mini").is_empty():
			Eventos.avisos_visiveis.emit(true)
	_topo(true)
	_vp = null
	_cam = null
	queue_free()


func _exit_tree() -> void:
	sair()
