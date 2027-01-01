class_name PalcoCabelo
extends Control
## O cabeleireiro: o freguês de verdade sentado na cadeira, que gira, e as ferramentas na mão. Nada é em sequência: qualquer
## ferramenta serve a qualquer hora e o cabelo responde no ponto em que ela passa (CabeloVivo). O pedido, o que falta e a nota vêm
## do PedidoCabelo. A ajuda (linha pontilhada, contorno branco, mão que mostra o gesto) some conforme o dono pega prática.

signal acabou(nota: String)

const FERRAMENTAS := ["pente", "xampu", "ducha", "secador", "tesoura", "maquina", "tonico", "spray", "modelador", "elastico", "pomada"]
## Tamanho do toque (em cabeças) e força por segundo de cada uma.
const RAIO := {"pente": 0.14, "xampu": 0.15, "ducha": 0.16, "secador": 0.17, "tesoura": 0.065, "maquina": 0.085, "tonico": 0.12, "spray": 0.14, "modelador": 0.125}
const FORCA := {"pente": 4.2, "xampu": 4.6, "ducha": 2.6, "secador": 2.2, "maquina": 9.0, "tonico": 0.75, "spray": 3.8, "modelador": 4.2}
const PENTES := PedidoCabelo.PENTES
const PEZINHO := 8  # a opção da máquina que só limpa o contorno
const TIQUE := 0.13  # s entre uma tesourada e outra
const MODELOS := {"pente": "salao_pente", "xampu": "salao_xampu", "ducha": "salao_ducha", "secador": "salao_secador", "tesoura": "salao_tesoura", "maquina": "salao_maquina",
	"tonico": "salao_tonico", "spray": "salao_spray", "modelador": "salao_babyliss", "elastico": "salao_elastico", "pomada": "salao_pomada"}
const SONS := {"pente": "vassoura", "xampu": "esfregar", "ducha": "agua_pia", "secador": "moto_vento", "maquina": "moto_motor", "tonico": "brilho", "spray": "spray", "modelador": "chapa_chiando"}
const BRANCO := Color("#FFFFFF")

static var aberto := false  # quem espera lê uma revista: a paciência anda mais devagar (ClienteServico)

var tela: TelaBase
var bancada: Node3D
var pedido: Dictionary
var cabelo: CabeloVivo
var ferramenta := "pente"
var opcoes := {"pente": 0, "secador": 0, "tesoura": 0, "maquina": 4, "spray": 0, "modelador": 0}
var fino := false  # spray de mecha
var giro := 0.0  # da cadeira; 0 = de frente pra nós
var terminou := false
var nivel := 0
var tempo := 0.0

var _lugar: Node3D  # fica no chão, embaixo da cadeira
var _gira: Node3D
var _corpo: Node3D
var _fios: MeshInstance3D
var _cam: Camera3D
var _cam_antiga: Camera3D
var _volta: Camera3D
var _altura := 0.22  # inclinação da câmera (rad)
var _vel_giro := 0.0
var _segura_giro := 0.0
var _giro_antes := 0.0
var _mola := 0.0
var _mola_v := 0.0
var _mao: Node3D
var _mao_modelo := ""
var _ponta := Vector2(640, 360)
var _ant := Vector2.ZERO
var _apertado := false
var _rodando := false  # arrastando a cadeira em vez de usar a ferramenta
var _por_tecla := false
var _tique := 0.0
var _som_t := 0.0
var _calor := PackedFloat32Array()
var _xy := PackedVector2Array()
var _ve := PackedByteArray()
var _px := 600.0  # pixels por cabeça
var _bolhas: MultiMeshInstance3D
var _pontos: MultiMeshInstance3D
var _caindo: MultiMeshInstance3D
var _mechas: Array = []  # {p, v, r, w, t}
var _gotas: CPUParticles3D
var _falta := {}
var _falta_t := 0.0
var _vez_da_nota := false
var _dica_t := 0.0  # a lâmpada acende as linhas por um tempo
var _notas := {}
var _feitos := {}
var _curto := false
var _avisou := false
var _pisca := 3.0
var _escondidos: Array = []
var _balao: PanelContainer
var _fala: Label
var _balao_t := 0.0

var _ui: Control
var _botoes := {}
var _op_linha: HFlowContainer
var _dica: Label
var _dica_caixa: PanelContainer
var _lista := {}
var _mao_guia: TextureRect
var _bt_esq: Button
var _bt_dir: Button
var _bt_pronto: Button


func iniciar(p_tela: TelaBase, p_bancada: Node3D, p_pedido: Dictionary, volta: Camera3D = null, cliente: Cliente = null) -> void:
	tela = p_tela
	bancada = p_bancada
	pedido = p_pedido
	_volta = volta
	cabelo = (pedido["inicio"] as CabeloVivo).copiar()
	nivel = PedidoCabelo.nivel()
	_calor.resize(CabeloVivo.N)
	_xy.resize(CabeloVivo.N)
	_ve.resize(CabeloVivo.N)
	name = "PalcoCabelo"
	aberto = true
	add_to_group("palco_mini")
	Eventos.avisos_visiveis.emit(false)
	tela.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_montar_cena(cliente)
	_montar_ui()
	_topo(false)
	escolher("pente")
	_ponta = get_viewport_rect().size * Vector2(0.5, 0.45)
	dizer(Dados.t("sv_%s_fala" % pedido["id"]), 4.5)


# --- A cena -------------------------------------------------------------------------------------------

func _montar_cena(cliente: Cliente) -> void:
	_lugar = Node3D.new()
	_lugar.name = "CadeiraDoSalao"
	bancada.add_child(_lugar)
	_lugar.position = Vector3(0.0, 0, 1.05)
	_gira = Node3D.new()
	_lugar.add_child(_gira)
	_gira.rotation.y = PI
	var cadeira := Visuais.modelo("oficina", "salao_cadeira", "", Vector3(0.5, 1.0, 0.5))
	_gira.add_child(cadeira)
	var modelo := str(pedido["modelo"])
	_corpo = Visuais.modelo("personagem_sentado", modelo, "", Vector3(0.6, 1.0, 0.6))
	if cliente != null and is_instance_valid(cliente):
		if cliente.fixo.has("familia"):
			Escola.tingir(_corpo, cliente.fixo["familia"])
	_gira.add_child(_corpo)
	Visuais.animar(_corpo, "comendo")
	for ap: AnimationPlayer in _corpo.find_children("*", "AnimationPlayer", true, false):
		ap.seek(0.0, true)
		ap.pause()
	_fios = cabelo.vestir(_corpo, true)
	CapaSalao.vestir(_corpo, Color("#7A3350"))
	_corpo.position = CapaSalao.lugar(_corpo)
	_bolhas = _multi(SphereMesh.new(), 420, _mat_bolha())
	(_bolhas.multimesh.mesh as SphereMesh).radial_segments = 8
	(_bolhas.multimesh.mesh as SphereMesh).rings = 4
	_fios.add_child(_bolhas)
	var ponto := SphereMesh.new()
	ponto.radial_segments = 8
	ponto.rings = 4
	_pontos = _multi(ponto, 150, _mat_ponto())
	_fios.add_child(_pontos)
	var mecha := CapsuleMesh.new()
	mecha.radius = 0.008
	mecha.height = 0.13
	mecha.radial_segments = 6
	mecha.rings = 2
	_caindo = _multi(mecha, 70, Forma.material(Color.WHITE, 0.4))
	(_caindo.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
	(_caindo.material_override as StandardMaterial3D).vertex_color_is_srgb = true
	_lugar.add_child(_caindo)
	_gotas = CPUParticles3D.new()
	_gotas.emitting = false
	_gotas.amount = 36
	_gotas.lifetime = 0.45
	_gotas.local_coords = false
	_gotas.mesh = ponto.duplicate()
	(_gotas.mesh as SphereMesh).radius = 0.006
	(_gotas.mesh as SphereMesh).height = 0.012
	_gotas.material_override = _mat_ponto(false)
	_lugar.add_child(_gotas)
	_mao = Node3D.new()
	_lugar.add_child(_mao)
	# a câmera fica parada na frente: quem gira é a cadeira
	_cam_antiga = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_lugar.add_child(_cam)
	if _cam_antiga != null:
		_cam.global_transform = _cam_antiga.global_transform
		_cam.fov = _cam_antiga.fov
	_cam.current = true
	_cam_antiga = _volta if is_instance_valid(_volta) else PalcoMini.de_verdade(_cam_antiga)
	_cam.set_meta("volta", _cam_antiga)
	var luz := OmniLight3D.new()
	luz.light_color = Color("#FFF0DC")
	luz.light_energy = 0.55
	luz.omni_range = 3.5
	luz.position = Vector3(0.7, 2.0, 1.5)
	_lugar.add_child(luz)
	_tirar_da_frente()


func _topo(sim: bool) -> void:
	if is_instance_valid(tela) and is_instance_valid(tela.loja) and tela.loja.hud != null and tela.loja.hud.has_method("mostrar_topo"):
		tela.loja.hud.mostrar_topo(sim)


func _multi(m: Mesh, n: int, mat: Material) -> MultiMeshInstance3D:
	var r := MultiMeshInstance3D.new()
	r.multimesh = MultiMesh.new()
	r.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	r.multimesh.use_colors = true
	r.multimesh.mesh = m
	r.multimesh.instance_count = n
	r.multimesh.visible_instance_count = 0
	r.material_override = mat
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	return r


func _mat_bolha() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#F7FCFF")
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = Color("#9FB6C4")
	m.emission_energy_multiplier = 0.35
	return m


func _mat_ponto(cor_do_ponto := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = cor_do_ponto
	m.vertex_color_is_srgb = true
	return m


## Móvel ou gente entre a câmera e a cadeira some enquanto o serviço durar.
func _tirar_da_frente() -> void:
	var loja := tela.loja
	if loja == null or not is_instance_valid(loja):
		return
	var base := _lugar.global_transform.affine_inverse()
	for n in loja.pecas + loja.funcionarios_nos + loja.clientes + [loja.jogador]:
		if not is_instance_valid(n) or n == bancada or not n is Node3D or not n.is_inside_tree() or not n.visible:
			continue
		var p: Vector3 = base * n.global_position
		var folga := 0.5
		if "tamanho" in n and n.tamanho is Vector3:
			folga = maxf(n.tamanho.x, n.tamanho.z) * 0.5 + 0.1
			if n.tamanho.y < 0.15:
				continue
		if absf(p.x) < 0.75 + folga and p.z > -0.55 - folga * 0.3 and p.z < 2.3 + folga and absf(p.y) < 2.2:
			n.visible = false
			_escondidos.append(n)


func _meio() -> Vector3:  # da cabeça, no espaço do lugar
	return _lugar.global_transform.affine_inverse() * (_fios.global_transform * Vector3(0, 0.24, 0))


# --- A tela -------------------------------------------------------------------------------------------

func _montar_ui() -> void:
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	# o pedido: a foto que ele trouxe e o que pediu
	var ficha := PanelContainer.new()
	ficha.name = "Ficha"
	ficha.add_theme_stylebox_override("panel", Tema.cartao())
	ficha.position = Vector2(14, 14)
	_ui.add_child(ficha)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	ficha.add_child(v)
	var t := Tema.titulo(Dados.t("cab_pedido_livre") if pedido["livre"] else Dados.t("cab_pedido"), 22)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	if not pedido["livre"]:
		var foto := RetratoCabelo.criar(str(pedido["modelo"]), pedido["alvo"], Vector2(210, 190))
		foto.name = "Referencia"
		v.add_child(foto)
	for q: String in (["limpo", "penteado", "mudanca", "ousadia"] if pedido["livre"] else PedidoCabelo.lista(pedido)):
		var h := HBoxContainer.new()
		v.add_child(h)
		var c := Tema.rotulo("○", 20, Tema.fraco(0.6))
		c.custom_minimum_size.x = 26
		h.add_child(c)
		if q == "cor":
			var bola := Panel.new()
			bola.custom_minimum_size = Vector2(20, 20)
			bola.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bola.add_theme_stylebox_override("panel", _disco(Color(PedidoCabelo.TINTAS[pedido["tinta"]]), false))
			h.add_child(bola)
		var l := Tema.rotulo(PedidoCabelo.desejo(pedido, q), 19)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		h.add_child(l)
		_lista[q] = c
	# a dica
	_dica_caixa = PanelContainer.new()
	_dica_caixa.add_theme_stylebox_override("panel", Tema.cartao())
	_dica_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_dica_caixa)
	_dica = Tema.rotulo("", 21)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.custom_minimum_size.x = 480
	_dica_caixa.add_child(_dica)
	# o que o freguês fala
	_balao = PanelContainer.new()
	_balao.name = "Fala"
	var fundo := Tema.cartao(12.0)
	fundo.bg_color = Color("#FFFFFF")
	_balao.add_theme_stylebox_override("panel", fundo)
	_balao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_balao)
	_fala = Tema.rotulo("", 21, Tema.DESTAQUE)
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fala.custom_minimum_size.x = 250
	_balao.add_child(_fala)
	# as ferramentas
	var barra := HBoxContainer.new()
	barra.name = "Ferramentas"
	barra.add_theme_constant_override("separation", 6)
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	barra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	barra.offset_left = 10
	barra.offset_right = -230
	barra.offset_bottom = -12
	barra.grow_vertical = Control.GROW_DIRECTION_BEGIN
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(barra)
	for f: String in FERRAMENTAS:
		var b := _botao_icone("cab_" + f if f != "modelador" else "cab_chapinha", escolher.bind(f), 84.0)
		b.name = "F_" + f
		b.tooltip_text = Dados.t("cab_f_" + f)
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
	_op_linha.offset_bottom = -108
	_op_linha.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_op_linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_op_linha)
	# girar
	_bt_esq = _botao_icone("cab_girar_esq", func(): pass, 92.0)
	_bt_dir = _botao_icone("cab_girar_dir", func(): pass, 92.0)
	_bt_esq.name = "GirarEsq"
	_bt_dir.name = "GirarDir"
	for par: Array in [[_bt_esq, -1.0], [_bt_dir, 1.0]]:
		(par[0] as Button).button_down.connect(func(): _segura_giro = par[1])
		(par[0] as Button).button_up.connect(func(): _segura_giro = 0.0)
		_ui.add_child(par[0])
	_bt_pronto = Tema.botao(Dados.t("cab_pronto"), _pronto, Vector2(206, 84))
	_bt_pronto.name = "Pronto"
	_bt_pronto.focus_mode = Control.FOCUS_NONE
	Tema.letra(_bt_pronto, 24)
	Tema.pintar_botao(_bt_pronto, Tema.SUCESSO)
	_ui.add_child(_bt_pronto)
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


func _arrumar() -> void:
	var a := get_viewport_rect().size
	_bt_esq.position = Vector2(a.x * 0.5 - 384.0, a.y * 0.44)
	_bt_dir.position = Vector2(a.x * 0.5 + 292.0, a.y * 0.44)
	if _bt_esq.position.x < 250.0:
		_bt_esq.position.x = 250.0
	_bt_pronto.position = a - _bt_pronto.size - Vector2(14, 12)
	(_botoes["_dica"] as Control).position = Vector2(a.x - 88.0, a.y - 184.0)
	Tema.justo(_dica_caixa)
	Tema.justo(_balao)
	_balao.position = Vector2(minf(a.x * 0.5 + 250.0, a.x - _balao.size.x - 16.0), 118.0)
	_dica_caixa.position = Vector2(clampf((a.x - _dica_caixa.size.x) / 2.0, 250.0, maxf(a.x - _dica_caixa.size.x - 104.0, 0.0)), 14.0)


func _opcoes_de(f: String) -> Array:  # [chave do texto, ícone ou cor]
	match f:
		"pente": return [["cab_op_desembaraca", "cab_pente"], ["cab_op_tras", ""], ["cab_op_lado", ""], ["cab_op_natural", ""]]
		"secador": return [["cab_op_secar", "cab_secador"], ["cab_op_volume", "cab_escova"]]
		"tesoura": return [["cab_op_reta", "cab_tesoura"], ["cab_op_repicar", "cab_tesoura_fio"]]
		"maquina": return range(5).map(func(k): return ["cab_op_pente%d" % k, ""]) + [["cab_op_degrade_baixo", "cab_maquina"], ["cab_op_degrade_medio", "cab_maquina"], ["cab_op_degrade_alto", "cab_maquina"], ["cab_op_pezinho", "cab_linha_reta"]]
		"spray": return PedidoCabelo.TINTAS.keys().map(func(k): return ["cab_cor_" + k, Color(PedidoCabelo.TINTAS[k])])
		"modelador": return [["cab_tex_liso", "cab_chapinha"], ["cab_tex_ondas", "cab_ondas"], ["cab_tex_cachos", "cab_cachos"], ["cab_tex_crespo", "cab_crespo"], ["cab_tex_trancado", "cab_trancado"]]
		"elastico": return CabeloVivo.PRESOS.map(func(k): return ["cab_preso_" + k, "cab_" + k]) + [["cab_preso_", "cab_soltar"]]
		"pomada": return CabeloVivo.ARMADOS.map(func(k): return ["cab_preso_" + k, "cab_" + k]) + [["cab_preso_", "cab_soltar"]]
	return []


func escolher(f: String) -> void:
	if terminou:
		return
	ferramenta = f
	_soltar()
	_mostrar_opcoes()
	_trocar_mao()
	_falta_t = 0.0


func _mostrar_opcoes() -> void:
	Forma.remover_filhos(_op_linha)
	var ops := _opcoes_de(ferramenta)
	for i in ops.size():
		var b: Button
		var marcado: bool = int(opcoes.get(ferramenta, -1)) == i
		if ops[i][1] is Color:
			b = Tema.botao("", opcao.bind(i), Vector2(50, 50))
			for e in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(e, _disco(ops[i][1], marcado))
		else:
			b = Tema.botao(Dados.t(ops[i][0]), opcao.bind(i), Vector2(0, 58))
			Tema.letra(b, 18)
			if str(ops[i][1]) != "" and Visuais.icone(ops[i][1]) != null:
				b.icon = Visuais.icone(ops[i][1])
				b.add_theme_constant_override("icon_max_width", 42)
			Tema.pintar_botao(b, Tema.DESTAQUE if marcado else Tema.CREME)
		b.tooltip_text = Dados.t(ops[i][0])
		b.focus_mode = Control.FOCUS_NONE
		b.name = "Op_%d" % i
		_op_linha.add_child(b)
	if ferramenta == "spray":
		var b := Tema.botao(Dados.t("cab_op_fino" if fino else "cab_op_grosso"), func():
			fino = not fino
			_mostrar_opcoes(), Vector2(0, 50))
		Tema.letra(b, 18)
		b.focus_mode = Control.FOCUS_NONE
		b.name = "Bico"
		_op_linha.add_child(b)


func opcao(i: int) -> void:
	if terminou:
		return
	if ferramenta in ["elastico", "pomada"]:
		var lista: Array = CabeloVivo.PRESOS if ferramenta == "elastico" else CabeloVivo.ARMADOS
		_prender(str(lista[i]) if i < lista.size() else "")
		return
	opcoes[ferramenta] = i
	Visuais.tocar("pop_ui", -10.0)
	_mostrar_opcoes()
	_trocar_mao()


func _prender(qual: String) -> void:
	if cabelo.media(cabelo.agua) > 0.25 and qual in CabeloVivo.ARMADOS:
		dizer(Dados.t("cab_molhado"))
		return
	if cabelo.prender(qual):
		if qual in CabeloVivo.ARMADOS and cabelo.sentido == 0:
			cabelo.sentido = 1
			cabelo.tudo_sujo()
		Visuais.tocar("mola" if qual != "" else "whoosh", -6.0)
		_faiscar(_fios.to_global(Vector3(0, 0.6, 0)))
	else:
		Visuais.tocar("encaixe_torto", -6.0)
		dizer(Dados.t("cab_curto_pra_prender"))
	_falta_t = 0.0


func _trocar_mao() -> void:
	var m: String = MODELOS[ferramenta]
	if ferramenta == "modelador" and int(opcoes["modelador"]) == 0:
		m = "salao_chapinha"
	elif ferramenta == "secador" and int(opcoes["secador"]) == 1:
		m = "salao_escova"
	if m != _mao_modelo:
		_mao_modelo = m
		Forma.remover_filhos(_mao)
		_mao.add_child(Visuais.modelo("oficina", m, "", Vector3(0.05, 0.05, 0.2), {"cru": true}))
	if ferramenta == "spray":
		Forma.tingir(_mao.get_child(-1), Color(PedidoCabelo.TINTAS.values()[int(opcoes["spray"])]), Color("#F4F1EA"))


# --- Ponteiro -----------------------------------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if terminou:
		return
	if e is InputEventMouseMotion:
		_por_tecla = false
		_mover(e.position, e.relative)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_por_tecla = false
			_ponta = _com_dedo(e.position)
			if e.pressed:
				_apertar(e.position)
			else:
				_soltar()
			accept_event()
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			_rodando = e.pressed
			accept_event()
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_vel_giro += 1.6 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.6
			accept_event()


## No celular o dedo tapa a ferramenta: ela trabalha um pouco acima dele.
func _com_dedo(p: Vector2) -> Vector2:
	return p + Vector2(0, -44) if Jogo.usar_toque() else p


func _mover(p: Vector2, rel: Vector2) -> void:
	if _rodando:
		giro += rel.x * 0.0085
		_altura = clampf(_altura + rel.y * 0.004, -0.10, 1.05)
		_vel_giro = rel.x * 0.25
		return
	_ponta = _com_dedo(p)


func _apertar(onde := Vector2.INF) -> void:
	_projetar()
	_ant = _ponta
	if ferramenta in ["elastico", "pomada"] or not _no_cabelo(_ponta):  # fora do cabelo, arrastar gira a cadeira
		_rodando = true
		return
	_apertado = true
	_tique = 0.0


func _soltar() -> void:
	_apertado = false
	_rodando = false
	if _gotas != null:
		_gotas.emitting = false


func _unhandled_key_input(e: InputEvent) -> void:
	if terminou or not e is InputEventKey or not e.pressed or e.echo:
		return
	var n: int = e.keycode - KEY_1 if e.keycode >= KEY_1 and e.keycode <= KEY_9 else (9 if e.keycode == KEY_0 else -1)
	if n >= 0:
		escolher(FERRAMENTAS[n])
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if terminou:
		return
	if e.is_action("interagir_tecla") and not e.is_echo():
		_por_tecla = true
		if e.is_pressed():
			_apertar()
		else:
			_soltar()
		get_viewport().set_input_as_handled()
	elif e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		escolher(FERRAMENTAS[posmod(FERRAMENTAS.find(ferramenta) + (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), FERRAMENTAS.size())])
		get_viewport().set_input_as_handled()


func _teclas(delta: float) -> void:
	var v := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
	if v.length() > 0.15:
		_por_tecla = true
		_ponta = (_ponta + v * 430.0 * delta).clamp(Vector2(40, 40), get_viewport_rect().size - Vector2(40, 120))
	var g := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	if absf(g) > 0.2:
		_vel_giro = g * 2.6
	if Input.is_key_pressed(KEY_Q):
		_vel_giro = -2.4
	elif Input.is_key_pressed(KEY_E):
		_vel_giro = 2.4


# --- Onde cada ponto do cabelo está na tela -------------------------------------------------------------

func _projetar() -> void:
	var xf := _fios.global_transform
	var olho := xf.affine_inverse() * _cam.global_position
	var C := CabeloVivo.C
	var w := C + 1
	for c in C:
		var de_frente := CabeloVivo._sen[c] * olho.x + CabeloVivo._cos[c] * olho.z > -0.25
		for j in CabeloVivo.L:
			var i := j * C + c
			var v := j * w + c
			# o alto da cabeça se alcança de qualquer lado: visto da frente ele é só um risco
			if j > CabeloVivo.DOBRA:
				# só na horizontal: o que vira pra baixo, na barra do cabelo redondo, também se alcança
				var n := Vector2(cabelo.nor[v].x, cabelo.nor[v].z)
				if n.length_squared() < 0.3:
					n = Vector2(CabeloVivo._sen[c], CabeloVivo._cos[c])
				if not de_frente or n.dot(Vector2(olho.x - cabelo.pos[v].x, olho.z - cabelo.pos[v].z)) < 0.0:
					_ve[i] = 0
					continue
			_ve[i] = 1
			_xy[i] = _cam.unproject_position(xf * cabelo.pos[v])
	_px = (_cam.unproject_position(xf * Vector3(0, 0.56, 0)) - _cam.unproject_position(xf * Vector3.ZERO)).length() / 0.56


func raio_px() -> float:
	return float(RAIO.get(ferramenta, 0.1)) * (0.42 if ferramenta == "spray" and fino else 1.0) * _px


func _no_cabelo(p: Vector2) -> bool:
	var r := raio_px() * 1.25
	for i in CabeloVivo.N:
		if _ve[i] == 1 and _xy[i].distance_squared_to(p) < r * r and (cabelo.tem(i) or i < CabeloVivo.C * CabeloVivo.E):
			return true
	return false


# --- Usar a ferramenta ----------------------------------------------------------------------------------

func _usar(delta: float) -> void:
	_projetar()
	var passos := clampi(ceili(_ant.distance_to(_ponta) / maxf(raio_px() * 0.6, 4.0)), 1, 6)
	if ferramenta == "tesoura":
		_tique -= delta
		if _tique > 0.0 and passos < 2:
			return
		_tique = TIQUE
	for k in passos:
		_passar(_ant.lerp(_ponta, (k + 1.0) / passos), delta / passos)
	_ant = _ponta
	_som(delta)


func _passar(p: Vector2, dt: float) -> void:
	if ferramenta == "tesoura":
		_tesourar(p)
		return
	var r := raio_px()
	var f: float = FORCA[ferramenta] * dt
	var op := int(opcoes.get(ferramenta, 0))
	var C := CabeloVivo.C
	var limite := C * CabeloVivo.E
	var alvo: CabeloVivo = pedido["alvo"]
	var guarda: bool = nivel <= 1 and not pedido["livre"]
	var molhado := 0
	var tocados := 0
	for i in CabeloVivo.N:
		if _ve[i] == 0:
			continue
		var d := _xy[i].distance_to(p) / r
		if d > 1.0:
			continue
		var g := f * (1.0 - d * d * 0.7)
		tocados += 1
		match ferramenta:
			"pente":
				cabelo.pentear(i, g)
				if op > 0 and i < C * (CabeloVivo.DOBRA + 1):
					_calor[i] += g
			"xampu": cabelo.ensaboar(i, g)
			"ducha": cabelo.molhar(i, g)
			"secador":
				cabelo.secar(i, g)
				cabelo.vento[i % C] = minf(cabelo.vento[i % C] + dt * 9.0, 1.0)
				if op == 1 and cabelo.agua[i] < 0.2:
					if not guarda or cabelo.alt[i] < alvo.alt[i] + 0.004:
						cabelo.armar(i, dt * 0.24 * (1.0 - d * 0.7))
			"maquina":
				if i >= limite:
					if cabelo.comp[i % C] < CabeloVivo.raiz(i % C) - 0.004 and op < PENTES.size() and not (guarda and alvo.comp[i % C] < CabeloVivo.raiz(i % C) - 0.02):
						_cair(i, cabelo.cortar(i % C, minf(CabeloVivo.y_solto(i % C, i / C - 1), CabeloVivo.raiz(i % C))))
					continue
				var ate := _pente_da_maquina(i, op)
				if ate < 0.0 or (guarda and alvo.alt[i] > ate + 0.016):
					continue
				var tirou := cabelo.aparar(i, ate, g * 1.5)
				if tirou > 0.012 and randf() < 0.12:
					_cair(i, tirou, 0.5)
			"tonico":
				var h0 := cabelo.alt[i]
				var c0 := cabelo.comp[i % C]
				cabelo.crescer(i, g)
				if not pedido["livre"]:  # o tônico para no tamanho pedido: passar dele só daria mais corte
					cabelo.comp[i % C] = minf(c0, maxf(cabelo.comp[i % C], alvo.comp[i % C] - 0.008))
					if i < limite:
						cabelo.alt[i] = maxf(h0, minf(cabelo.alt[i], alvo.alt[i] + 0.006))
			"spray":
				if cabelo.agua[i] > 0.4:
					molhado += 1
				else:
					cabelo.tingir(i, Color(PedidoCabelo.TINTAS.values()[op]), g)
			"modelador":
				if cabelo.agua[i] > 0.3:
					molhado += 1
				elif cabelo.tex[i] != op:
					_calor[i] += g
					if _calor[i] >= 1.0:
						_calor[i] = 0.0
						cabelo.modelar(i, op)
	if molhado > tocados / 2 and tocados > 0 and _balao_t <= 0.0:
		dizer(Dados.t("cab_molhado"))
	if ferramenta == "pente" and op > 0 and tocados > 0:
		var s := 0.0
		for i in C * (CabeloVivo.DOBRA + 1):
			s += minf(_calor[i], 1.0)
		if s / (C * (CabeloVivo.DOBRA + 1)) > 0.22:
			_calor.fill(0.0)
			if cabelo.sentido != op % 3:
				cabelo.sentido = op % 3
				cabelo.tudo_sujo()
				Visuais.tocar("whoosh", -8.0)


func _pente_da_maquina(i: int, op: int) -> float:
	if op < PENTES.size():
		return PENTES[op]
	var j := i / CabeloVivo.C
	if op == PEZINHO:  # o acabamento: nuca e costeletas na linha
		return 0.0 if j >= CabeloVivo.E - 2 and CabeloVivo.giro(i % CabeloVivo.C) > 0.75 else -1.0
	if j <= CabeloVivo.DOBRA or CabeloVivo.giro(i % CabeloVivo.C) < 0.62:
		return -1.0
	return CabeloVivo.degrade_em(op - PENTES.size(), j)


## Uma tesourada: as colunas embaixo da lâmina perdem tudo que passa da altura dela. No couro, apara um tantinho.
func _tesourar(p: Vector2) -> void:
	var r := raio_px()
	var C := CabeloVivo.C
	var E := CabeloVivo.E
	var alvo: CabeloVivo = pedido["alvo"]
	var ima: float = [0.06, 0.045, 0.030, 0.012][nivel] if not pedido["livre"] else 0.0
	var cortou := 0.0
	for c in C:
		if _ve[E * C + c] == 1 or _ve[(E - 1) * C + c] == 1:
			var x := _xy[(E - 1) * C + c] if _ve[(E - 1) * C + c] == 1 else _xy[E * C + c]
			var perto := INF
			var qual := -1
			for j in range(E - 1, CabeloVivo.L):
				var i := j * C + c
				if _ve[i] == 1 and _xy[i].distance_squared_to(p) < perto:
					perto = _xy[i].distance_squared_to(p)
					qual = i
			if qual < 0 or absf(x.x - p.x) > r * 1.6 or sqrt(perto) > r * 1.3:
				continue
			var y: float = cabelo.pos[(qual / C) * (C + 1) + c].y + (_xy[qual].y - p.y) / _px
			if y < cabelo.comp[c] - 0.02 or cabelo.comp[c] >= CabeloVivo.raiz(c) - 0.003:
				continue
			if int(opcoes["tesoura"]) == 1:
				y += 0.045 * (absf(fposmod(c / 4.0, 1.0) - 0.5) * 4.0 - 1.0)
			if ima > 0.0 and absf(y - alvo.comp[c]) < ima:  # quem está aprendendo tem a mão firme emprestada
				y = alvo.comp[c]
			var ficou_curto := y > alvo.comp[c] + 0.07 and cabelo.comp[c] <= alvo.comp[c] + 0.07
			var saiu := cabelo.cortar(c, y)
			if saiu > 0.0:
				cortou += saiu
				_cair(qual, saiu)
				if ficou_curto and not _curto and not pedido["livre"]:
					_curto = true
					dizer(Dados.t("cab_curto"), 3.0, "surpreso")
	if cortou <= 0.0:  # no alto da cabeça: desbasta
		var minimo := 0.03
		for i in C * E:
			if _ve[i] == 1 and _xy[i].distance_to(p) < r * 1.35:
				var piso := minimo
				if not pedido["livre"]:
					piso = maxf(minimo, alvo.alt[i] * [1.0, 1.0, 0.94, 0.85][nivel])
				var tirou := cabelo.aparar(i, piso, 0.42) if cabelo.alt[i] > piso else 0.0
				if tirou > 0.004:
					cortou += tirou
					if randf() < 0.25:
						_cair(i, tirou * 2.0, 0.6)
	if cortou > 0.0:
		Visuais.tocar("cortar", -7.0, randf_range(1.25, 1.5))
	_abrir_tesoura()


func _abrir_tesoura() -> void:
	for par: Array in [["lamina_a", 1.0], ["lamina_b", -1.0]]:
		var l := _mao.find_child(par[0], true, false) as Node3D
		if l != null:
			var tw := l.create_tween()
			tw.tween_property(l, "rotation:y", 0.34 * par[1], TIQUE * 0.35)
			tw.tween_property(l, "rotation:y", 0.03 * par[1], TIQUE * 0.5)


func _cair(i: int, quanto: float, tam := 1.0) -> void:
	if quanto < 0.008:
		return
	var C := CabeloVivo.C
	var p := _lugar.global_transform.affine_inverse() * (_fios.global_transform * cabelo.pos[(i / C) * (C + 1) + i % C])
	if _mechas.size() >= _caindo.multimesh.instance_count:
		_mechas.pop_front()
	var fora := (p - _meio()) * Vector3(1, 0, 1)
	_mechas.append({"p": p, "v": fora.normalized() * randf_range(0.2, 0.6) + Vector3(0, randf_range(0.1, 0.6), 0), "r": Vector3(randf() * TAU, randf() * TAU, 0),
		"w": Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5)), "t": clampf(quanto * 7.0, 0.45, 1.7) * tam, "c": cabelo.cor[i]})


func _cai_tudo(delta: float) -> void:
	var mm := _caindo.multimesh
	mm.visible_instance_count = _mechas.size()
	for k in _mechas.size():
		var m: Dictionary = _mechas[k]
		if m["p"].y > 0.02:
			m["v"].y -= 3.4 * delta
			m["v"] *= 1.0 - 1.2 * delta
			m["p"] += m["v"] * delta
			m["r"] += m["w"] * delta
			if m["p"].y <= 0.02:
				m["p"].y = 0.014
				m["r"] = Vector3(PI / 2.0, randf() * TAU, 0)
		mm.set_instance_transform(k, Transform3D(Basis.from_euler(m["r"]).scaled(Vector3.ONE * float(m["t"])), m["p"]))
		mm.set_instance_color(k, m["c"])


func _som(delta: float) -> void:
	_som_t -= delta
	if _som_t > 0.0 or not SONS.has(ferramenta):
		return
	_som_t = {"ducha": 0.9, "secador": 0.9, "maquina": 0.5, "modelador": 0.7, "tonico": 0.6}.get(ferramenta, 0.28)
	Visuais.tocar(SONS[ferramenta], -12.0 if ferramenta in ["secador", "maquina"] else -9.0, {"maquina": 2.1, "secador": 1.4, "ducha": 1.1}.get(ferramenta, 1.0))


# --- Quadro a quadro ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _fios == null:
		return
	tempo += delta
	cabelo.tempo = tempo
	if not terminou:
		_teclas(delta)
		if _segura_giro != 0.0:
			_vel_giro = _segura_giro * 2.5
			_altura = lerpf(_altura, minf(_altura, 0.35), 1.0 - exp(-4.0 * delta))  # quem olhava de cima volta pro lado
	giro += _vel_giro * delta
	_vel_giro = lerpf(_vel_giro, 0.0, 1.0 - exp(-7.0 * delta))
	_gira.rotation.y = PI + giro
	_camera(delta)
	if _apertado and not terminou:
		_usar(delta)
	elif _gotas.emitting:
		_gotas.emitting = false
	var venta := false
	for c in CabeloVivo.C:
		if cabelo.vento[c] > 0.0:
			cabelo.vento[c] = maxf(cabelo.vento[c] - delta * 2.4, 0.0)
			venta = true
	if venta:
		cabelo.ventar()
	if cabelo.atualizar():
		_espuma()
	_inercia(delta)
	_cai_tudo(delta)
	_segurar(delta)
	_falta_t -= delta
	_dica_t -= delta
	if _falta_t <= 0.0 and not terminou:
		_falta_t = 0.2
		_ver_o_que_falta()
	_guiar()
	_gente(delta)
	_arrumar()


## O cabelo fica pra trás quando a cadeira gira e passa do ponto quando ela para.
func _inercia(delta: float) -> void:
	var giro_agora := (giro - _giro_antes) / maxf(delta, 0.001)
	_giro_antes = giro
	var quer := clampf(giro_agora * 0.035, -0.13, 0.13)
	_mola_v += ((quer - _mola) * 70.0 - _mola_v * 7.0) * minf(delta, 0.033)
	_mola += _mola_v * minf(delta, 0.033)
	cabelo.balancar(Vector3(-_mola, 0, 0) if Acesso.calma else Vector3(-_mola, 0, 0).rotated(Vector3.UP, -_gira.rotation.y + PI), 0.0 if Acesso.calma else 1.0)


func _camera(delta: float) -> void:
	var m := _meio()
	m.x = 0.0
	m.z = 0.0
	m.y -= 0.10
	# cabelo comprido: a câmera desce até as pontas saírem de trás da barra de ferramentas
	var ponta := 0.0 if cabelo.preso in CabeloVivo.PRESOS else CabeloVivo.CAIDO
	if ponta < 0.0:
		ponta = 0.3
		for c in range(0, CabeloVivo.C, 2):
			ponta = minf(ponta, cabelo.comp[c])
	m.y = minf(m.y, (_fios.global_transform * Vector3(0, ponta + 0.44, 0)).y)
	var e := _fios.global_transform.basis.get_scale().y
	var dist := 2.75 * e
	var alvo := Transform3D(Basis(), m + Vector3(0, sin(_altura), cos(_altura)) * dist).looking_at(m, Vector3.UP)
	var f := 1.0 - exp(-7.0 * delta)
	_cam.transform = _cam.transform.interpolate_with(alvo, f if tempo < 1.2 else 1.0 - exp(-18.0 * delta))
	_cam.fov = lerpf(_cam.fov, 36.0, f)
	_cam.h_offset = lerpf(_cam.h_offset, 0.0, f)
	_cam.v_offset = lerpf(_cam.v_offset, -0.05, f)


## A ferramenta na ponta do dedo, virada pro cabelo.
func _segurar(_delta: float) -> void:
	_mao.visible = not terminou and not _rodando and (_apertado or not Jogo.usar_toque())
	if not _mao.visible:
		return
	var i := _mais_perto(_ponta) if _apertado else -1
	var fundo := _cam.global_position.distance_to(_fios.global_transform * Vector3(0, 0.25, 0)) - 0.42 * _fios.global_transform.basis.get_scale().y
	var p := _cam.project_position(_ponta, maxf(fundo, 0.3))
	if i >= 0:
		var C := CabeloVivo.C
		p = _cam.project_position(_ponta, maxf(-(_cam.global_transform.affine_inverse() * (_fios.global_transform * cabelo.pos[(i / C) * (C + 1) + i % C])).z - 0.03, 0.3))
	var treme := Vector3.ZERO
	if _apertado and not Acesso.calma:
		treme = {"maquina": Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.0016, "pente": Vector3(0, sin(tempo * 16.0) * 0.010, 0), "xampu": Vector3(sin(tempo * 13.0), cos(tempo * 13.0), 0) * 0.014}.get(ferramenta, Vector3.ZERO)
	_mao.global_position = p + _cam.global_basis * treme
	_mao.global_basis = _cam.global_basis * Basis.from_euler(Vector3(-0.35, 0.45, 0))
	var jato: Array = {"ducha": [Color("#BFE6F5"), 2.4, 14.0], "spray": [Color(PedidoCabelo.TINTAS.values()[int(opcoes["spray"])]), 1.2, 22.0], "secador": [Color("#FFF4DE", 0.8), 2.8, 12.0],
		"tonico": [Color("#8FD6A8"), 0.6, 20.0], "xampu": [Color("#FFFFFF"), 0.5, 60.0]}.get(ferramenta, [])
	_gotas.emitting = _apertado and not jato.is_empty()
	if not jato.is_empty():
		(_gotas.material_override as StandardMaterial3D).albedo_color = jato[0]
		_gotas.global_position = p + _cam.global_basis.z * 0.07
		_gotas.direction = _lugar.global_basis.inverse() * -_cam.global_basis.z
		_gotas.initial_velocity_min = jato[1] * 0.7
		_gotas.initial_velocity_max = jato[1]
		_gotas.spread = jato[2]
		_gotas.gravity = Vector3(0, -3.0 if ferramenta in ["ducha", "tonico"] else -0.4, 0)
		_gotas.scale_amount_min = 0.5
		_gotas.scale_amount_max = 1.2


func _mais_perto(p: Vector2) -> int:
	var melhor := -1
	var d := INF
	for i in range(0, CabeloVivo.N):
		if _ve[i] == 1:
			var x := _xy[i].distance_squared_to(p)
			if x < d:
				d = x
				melhor = i
	return melhor


func _espuma() -> void:
	var mm := _bolhas.multimesh
	var k := 0
	var C := CabeloVivo.C
	for i in range(C, CabeloVivo.N):
		if cabelo.espuma[i] > 0.08 and k < mm.instance_count and (i * 7) % 3 == 0 and cabelo.tem(i):
			var v := (i / C) * (C + 1) + i % C
			var t := cabelo.espuma[i] * (0.055 + 0.030 * CabeloVivo._acaso[i])
			mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * t), cabelo.pos[v] + cabelo.nor[v] * 0.012))
			mm.set_instance_color(k, BRANCO)
			k += 1
	mm.visible_instance_count = k


# --- Ajuda ------------------------------------------------------------------------------------------------

func ajuda_acesa() -> bool:
	return nivel <= 1 or _dica_t > 0.0


func _ver_o_que_falta() -> void:
	_vez_da_nota = not _vez_da_nota  # uma conta por vez: as duas juntas engasgariam o celular
	if _vez_da_nota and not _notas.is_empty():
		_notas = PedidoCabelo.notas(cabelo, pedido)
	else:
		_completar()
		_falta = PedidoCabelo.falta(cabelo, pedido)
		if _notas.is_empty():
			_notas = PedidoCabelo.notas(cabelo, pedido)
	for q: String in _lista:
		var ok := float(_notas.get(q, 0.0)) >= 0.86
		var c: Label = _lista[q]
		c.text = "✔" if ok and nivel < 3 else "○"
		c.add_theme_color_override("font_color", AppKit.VERDE if ok and nivel < 3 else Tema.fraco(0.6))
		if ok and not _feitos.has(q) and tempo > 2.0 and q in ["comprimento", "textura", "cor", "preso", "ousadia"]:
			_feitos[q] = true
			if _tem_o_que_comemorar(q):
				Visuais.tocar("estrela_charme", -6.0)
				Efeitos.coracoes(_lugar, _fios.to_global(Vector3(0, 0.75, 0)))
				dizer(Dados.t("cab_gostou_%d" % (1 + randi() % 4)), 2.2, "feliz")
		elif tempo <= 2.0 and ok:
			_feitos[q] = true
	if _falta.is_empty():
		_dica.text = Dados.t("cab_livre_dica") if pedido["livre"] and float(_notas.get("mudanca", 0.0)) < 0.6 else Dados.t("cab_tudo_certo")
	elif nivel <= 1 or _dica_t > 0.0:
		_dica.text = Dados.t("cab_passo_" + str(_falta["passo"]), {"cor": Dados.t("cab_cor_" + str(pedido["tinta"])) if pedido["tinta"] != "" else "", "textura": Dados.t("cab_tex_" + Penteado.TEXTURAS[(pedido["alvo"] as CabeloVivo).tex[0]]),
			"preso": Dados.t("cab_preso_" + (pedido["alvo"] as CabeloVivo).preso)})
	else:
		_dica.text = Dados.t("cab_a_vontade")
	_dica_caixa.visible = nivel < 3 or _dica_t > 0.0 or _falta.is_empty()


func _tem_o_que_comemorar(q: String) -> bool:
	return not (q == "ousadia" and not pedido["livre"])


## Faltou um fiozinho escondido: a ferramenta que fez quase tudo termina o resto. Ninguém caça pixel.
func _completar() -> void:
	if not _apertado:
		return
	match ferramenta:
		"xampu":
			if cabelo.media(cabelo.espuma) > 0.72 and cabelo.media(cabelo.espuma) < 0.97:
				cabelo.espuma.fill(1.0)
				cabelo.tudo_sujo()
				_brilhou()
		"ducha":
			if cabelo.media(cabelo.espuma) > 0.0 and cabelo.media(cabelo.espuma) < 0.06:
				cabelo.espuma.fill(0.0)
				cabelo.sujo.fill(0.0)
				cabelo.tudo_sujo()
				_brilhou()
		"secador":
			if cabelo.media(cabelo.agua) > 0.0 and cabelo.media(cabelo.agua) < 0.09:
				cabelo.agua.fill(0.0)
				cabelo.tudo_sujo()
				_brilhou()
		"pente":
			if cabelo.media(cabelo.no) > 0.0 and cabelo.media(cabelo.no) < 0.08:
				cabelo.no.fill(0.0)
				cabelo.tudo_sujo()
				_brilhou()
		"modelador":
			var op := int(opcoes["modelador"])
			var n := 0
			var t := 0
			for i in range(CabeloVivo.C, CabeloVivo.N):
				if cabelo.tem(i):
					t += 1
					n += int(cabelo.tex[i] == op)
			if n < t and n > t * 0.93:
				cabelo.tex.fill(op)
				cabelo.tudo_sujo()
				_brilhou()


## Faíscas miúdas: as da loja, tão perto da câmera, viram cartolina.
func _faiscar(onde: Vector3) -> void:
	var p := Efeitos.rajada(_lugar, onde, Efeitos.COR_BRILHO, 18, 0.025, 1.6, 0.0, 0.7)
	if p != null:
		p.spread = 180.0


func _brilhou() -> void:
	Visuais.tocar("brilho", -6.0)
	_faiscar(_fios.to_global(Vector3(0, 0.5, 0.2)))


## Linha pontilhada, pontos que piscam, contorno branco na ferramenta e a mão que mostra o gesto.
func _guiar() -> void:
	var on := ajuda_acesa() and not _falta.is_empty() and not terminou
	var pulsa := 0.5 + 0.5 * sin(tempo * 5.0)
	var certa: String = _falta.get("ferramenta", "")
	for f: String in FERRAMENTAS:
		var b: Button = _botoes[f]
		var marca := on and f == certa and f != ferramenta
		contornar(b, marca, pulsa, f == ferramenta)
	var op_certa: int = _falta.get("op", -1) if on and certa == ferramenta else -1
	for k in _op_linha.get_child_count():
		var b := _op_linha.get_child(k) as Button
		if b.name.begins_with("Op_"):
			b.modulate = Color(1, 1, 1).lerp(Color(1.35, 1.35, 1.35), pulsa) if k == op_certa and int(opcoes.get(ferramenta, -1)) != k else Color.WHITE
			b.pivot_offset = b.size / 2.0
			b.scale = Vector2.ONE * (1.0 + 0.07 * pulsa if k == op_certa and int(opcoes.get(ferramenta, -1)) != k else 1.0)
	if not terminou:
		contornar(_bt_pronto, _falta.is_empty() and not pedido["livre"], pulsa, false)
	_pontilhar(on, pulsa)
	# a mão e a seta de girar
	_mao_guia.visible = false
	var pts: PackedInt32Array = _falta.get("pontos", PackedInt32Array())
	var girar := 0
	if on and certa == ferramenta and not pts.is_empty():
		if not _apertado and Engine.get_process_frames() % 6 == 0:
			_projetar()
		var visto := Vector2.ZERO
		var de := Vector2.INF
		var ate := -Vector2.INF
		var n := 0
		var lado := 0.0
		for i in pts:
			if _ve[i] == 1:
				visto += _xy[i]
				de = de.min(_xy[i])
				ate = ate.max(_xy[i])
				n += 1
			else:
				lado += sin(TAU * (i % CabeloVivo.C) / CabeloVivo.C + giro)
		if n < mini(6, pts.size()) and pts.size() - n > 0:
			girar = -1 if lado > 0.0 else 1
		elif nivel == 0 and not _apertado:
			var meio := visto / n
			var vai := sin(tempo * 2.6)
			_mao_guia.visible = true
			_mao_guia.position = Vector2(lerpf(de.x, ate.x, 0.5 + 0.42 * vai), meio.y) - Vector2(34, 8)
	elif on and nivel == 0 and certa != ferramenta and certa != "":
		var b: Button = _botoes[certa]
		_mao_guia.visible = true
		_mao_guia.position = b.global_position + Vector2(b.size.x * 0.5 - 30.0, -16.0 - 14.0 * pulsa)
	for par: Array in [[_bt_esq, -1], [_bt_dir, 1]]:
		contornar(par[0], girar == par[1], pulsa, false)


## Borda branca que pulsa (é aqui que se toca) ou a cor da ferramenta que está na mão. O PalcoUnhas também usa.
static func contornar(b: Button, sim: bool, pulsa: float, na_mao: bool) -> void:
	var estado := 2 if sim else (1 if na_mao else 0)
	var borda: Panel = b.get_node_or_null("Contorno")
	if borda == null:
		borda = Panel.new()
		borda.name = "Contorno"
		borda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		borda.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -4)
		var s := StyleBoxFlat.new()
		s.draw_center = false
		s.border_color = BRANCO
		s.set_border_width_all(5)
		s.set_corner_radius_all(18)
		borda.add_theme_stylebox_override("panel", s)
		b.add_child(borda)
	borda.visible = estado > 0
	if estado > 0:
		borda.modulate = Color(1, 1, 1, 0.45 + 0.55 * pulsa) if estado == 2 else Color(Tema.DESTAQUE, 1.0)
	b.pivot_offset = b.size / 2.0
	b.scale = Vector2.ONE * (1.0 + 0.06 * pulsa if sim else (1.04 if na_mao else 1.0))


func _pontilhar(on: bool, pulsa: float) -> void:
	var mm := _pontos.multimesh
	var k := 0
	if on and _falta["passo"] in ["cortar", "crescer"] and ((_falta["pontos"] as PackedInt32Array).size() > 0):
		# a linha do corte: dá a volta na cabeça, na altura pedida
		var alvo: CabeloVivo = pedido["alvo"]
		for c in CabeloVivo.C:
			if alvo.comp[c] >= CabeloVivo.raiz(c) - 0.004 or cabelo.comp[c] > alvo.comp[c] - 0.012:
				continue
			var p := _na_altura(c, alvo.comp[c])
			_ponto(mm, k, p, 0.017, BRANCO)
			k += 1
			if k >= mm.instance_count:
				break
	if on and not _falta["passo"] in ["cortar", "prender"]:
		var pts: PackedInt32Array = _falta["pontos"]
		var pula := maxi(ceili(pts.size() / 90.0), 1)
		for n in range(0, pts.size(), pula):
			if k >= mm.instance_count:
				break
			var i := pts[n]
			var v := (i / CabeloVivo.C) * (CabeloVivo.C + 1) + i % CabeloVivo.C
			_ponto(mm, k, cabelo.pos[v] + cabelo.nor[v] * 0.02, 0.008 + 0.006 * pulsa, Color(1, 1, 1))
			k += 1
	mm.visible_instance_count = k


func _ponto(mm: MultiMesh, k: int, p: Vector3, t: float, cor: Color) -> void:
	mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * t * 2.0), p))
	mm.set_instance_color(k, cor)


func _na_altura(c: int, y: float) -> Vector3:
	var w := CabeloVivo.C + 1
	for j in range(CabeloVivo.E - 1, CabeloVivo.L - 1):
		var a := cabelo.pos[j * w + c]
		var b := cabelo.pos[(j + 1) * w + c]
		if y <= a.y and y >= b.y:
			var p := a.lerp(b, (a.y - y) / maxf(a.y - b.y, 0.0001))
			return p + Vector3(CabeloVivo._sen[c], 0, CabeloVivo._cos[c]) * 0.022
	var u := cabelo.pos[(CabeloVivo.L - 1) * w + c]
	return Vector3(u.x, y, u.z) + Vector3(CabeloVivo._sen[c], 0, CabeloVivo._cos[c]) * 0.022


# --- O freguês ----------------------------------------------------------------------------------------------

func dizer(texto: String, dura := 2.6, humor := "") -> void:
	_fala.text = "“%s”" % texto
	_balao_t = dura
	if humor != "":
		var som := "resmungo_" + humor
		Visuais.tocar(som, -6.0)


func _gente(delta: float) -> void:
	_balao_t -= delta
	_balao.visible = _balao_t > 0.0
	_balao.modulate.a = clampf(_balao_t * 2.0, 0.0, 1.0)
	_pisca -= delta
	if _pisca <= 0.0:
		Cara.fechar_olhos(_corpo, _pisca > -0.14)
		if _pisca < -0.14:
			_pisca = randf_range(2.0, 4.5)
	# molhando o cabelo ele fecha os olhos
	elif _apertado and ferramenta in ["ducha", "xampu", "secador"]:
		_pisca = minf(_pisca, 0.0)


func satisfacao() -> float:
	return PedidoCabelo.satisfacao(cabelo, pedido)


func _pronto() -> void:
	if terminou:
		return
	var s := satisfacao()
	if s < 0.72 and not _avisou:
		_avisou = true
		var pior := ""
		for q: String in _notas:
			if pior == "" or float(_notas[q]) < float(_notas[pior]):
				pior = q
		dizer(Dados.t("cab_ja_acabou", {"falta": PedidoCabelo.desejo(pedido, pior) if not pedido["livre"] else Dados.t("cab_q_" + pior)}), 4.0, "medio")
		_dica_t = 6.0
		_falta_t = 0.0
		return
	terminar(s)


func terminar(s: float) -> void:
	terminou = true
	_soltar()
	_pontos.multimesh.visible_instance_count = 0
	_ui.visible = false
	cabelo.espuma.fill(0.0)
	cabelo.tudo_sujo()
	var n := PedidoCabelo.nota(s)
	pedido["final"] = cabelo
	pedido["satisfacao"] = s
	pedido["notas"] = PedidoCabelo.notas(cabelo, pedido)
	# a volta olímpica: a cadeira dá um giro e ele se olha
	_vel_giro = 0.0
	Cara.fechar_olhos(_corpo, false)
	var fim := roundf(giro / TAU) * TAU + TAU
	var tw := create_tween()
	tw.tween_property(self, "giro", fim, 0.9 if Acesso.calma else 1.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	Visuais.tocar("encaixe_" + n, -4.0)
	tw.tween_callback(func():
		dizer(Dados.t("cab_fim_" + n), 3.0, {"perfeito": "feliz", "bom": "feliz", "torto": "bravo"}[n])
		if n == "torto":
			Cara.zangar(_corpo, true)
		else:
			Efeitos.coracoes(_lugar, _fios.to_global(Vector3(0, 0.8, 0)))
			if n == "perfeito" and not Acesso.calma:
				Efeitos.confete_tela(self))
	tw.tween_interval(1.6)
	tw.tween_callback(func(): acabou.emit(n))


## Devolve a câmera e a loja como estavam.
func sair() -> void:
	if not is_inside_tree() and _lugar == null:
		return
	aberto = false
	remove_from_group("palco_mini")
	if is_inside_tree() and get_tree().get_nodes_in_group("palco_mini").is_empty():
		Eventos.avisos_visiveis.emit(true)
	for n in _escondidos:
		if is_instance_valid(n):
			n.visible = true
	_escondidos.clear()
	_topo(true)
	if is_instance_valid(_cam) and _cam.current and is_instance_valid(_cam_antiga):
		_cam_antiga.current = true
	if is_instance_valid(_lugar):
		_lugar.queue_free()
	_lugar = null
	_fios = null
	queue_free()


func _exit_tree() -> void:
	if _lugar != null:
		sair()
