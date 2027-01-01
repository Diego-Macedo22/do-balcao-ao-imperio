class_name PalcoEstilo
extends Control
## O provador: o cliente de verdade em cima do tablado, à esquerda, e o acervo da loja em fotos, à direita. Ele descreve quem quer ser
## (ou pra onde vai) e cabe ao jogador ligar as pistas às peças. Perguntar rende dicas, o espelho mostra a parte mais fraca, e quem
## acerta sem perguntar ganha um pouco mais. Os pedidos vêm do PedidoEstilo; a nota, do Estilo.

signal acabou(nota: String)

const SECOES := {"cabelo": [1.06, 1.45], "cabeca": [1.12, 1.62], "rosto": [1.00, 1.15], "tronco": [0.72, 1.72], "pernas": [0.52, 1.50], "pes": [0.36, 1.25],
	"costas": [0.76, 1.85], "detalhe": [0.74, 1.50], "bracos": [0.70, 1.70], "maos": [0.74, 1.85]}  # [altura do meio, quanto cabe na tela]
const FOTO_DA_ABA := {"cosplay": {"cabelo": "cab_espetado", "cabeca": "cb_mago", "rosto": "rt_boca", "tronco": "tr_raio", "pernas": "pn_ninja", "pes": "pe_bota",
		"costas": "ct_capa", "detalhe": "dt_gema", "bracos": "br_luva", "maos": "mo_varinha"},
	"moda": {"cabelo": "cab_cachos", "cabeca": "cb_palha", "rosto": "rt_escuro", "tronco": "tr_listras", "pernas": "pn_jeans", "pes": "pe_tenis",
		"costas": "ct_tiracolo", "detalhe": "dt_lenco", "bracos": "br_relogio", "maos": "mo_sacola"}}
const ORDEM := ["tronco", "pernas", "pes", "cabelo", "cabeca", "rosto", "costas", "detalhe", "bracos", "maos"]
const CORTINA := {"cosplay": ["#5A3E9C", "#F2B33D", "#2E2456"], "moda": ["#B9566E", "#F3DFC8", "#6E3A48"]}
const BRANCO := Color("#FFFFFF")

static var aberto := false  # quem espera vê a prova de roupa: a paciência anda mais devagar

var tela: TelaBase
var bancada: Node3D
var pedido: Dictionary
var look := {}
var aba := "tronco"
var terminou := false

var _vp: SubViewport
var _quadro: TextureRect
var _mundo: Node3D
var _corpo: Node3D
var _cam: Camera3D
var _luzes: Array[MeshInstance3D] = []
var _giro := 0.0
var _giro_quer := 0.0
var _foco := Vector2(0.72, 1.8)
var _arrasta := false
var _t := 0.0

var _ui: Control
var _esq: VBoxContainer
var _dir: PanelContainer
var _fala: Label
var _notas: Label
var _abas := {}
var _grade: GridContainer
var _rolo: ScrollContainer
var _tons: HBoxContainer
var _nome: Label
var _bt_pergunta: Button
var _bt_espelho: Button
var _bt_pronto: Button
var _balao: PanelContainer
var _balao_txt: Label
var _balao_t := 0.0
var _coracoes: Label
var _fotografo: Vitrine
var _colecoes: Control
var _avisou := false
var _revelado: PanelContainer


func iniciar(p_tela: TelaBase, p_bancada: Node3D, p_pedido: Dictionary) -> void:
	tela = p_tela
	bancada = p_bancada
	pedido = p_pedido
	look = {}
	pedido["look"] = look
	name = "PalcoEstilo"
	aberto = true
	add_to_group("palco_mini")
	Eventos.avisos_visiveis.emit(false)
	tela.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_montar_cena()
	_montar_ui()
	_topo(false)
	mostrar("tronco")
	_arrumar()
	_camera(99.0)
	Visuais.tocar("cortina_provador", -4.0)
	if Estilo.feitos(pedido["tipo"]) == 0:
		dizer(Dados.t("prov_tutorial"), 9.0)
	elif pedido["gente"] != "" and PedidoEstilo.afinidade(pedido["gente"]) > 0:
		dizer(Dados.t("prov_voltei", {"nome": PedidoEstilo.quem(pedido)}), 3.5)


# --- A cena ---------------------------------------------------------------------------------------------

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
	montar_provador(_mundo, pedido["tipo"], _luzes)
	_corpo = boneco(pedido)
	_mundo.add_child(_corpo)
	_corpo.position.y = 0.10
	Traje.vestir(_corpo, look, true)
	Visuais.animar(_corpo, "parado")
	_cam = Camera3D.new()
	_cam.fov = 26.0
	_cam.near = 0.05
	_cam.far = 20.0
	_mundo.add_child(_cam)
	get_viewport().disable_3d = true


## O cliente do pedido, pronto pra vestir.
static func boneco(p: Dictionary) -> Node3D:
	var c := Visuais.modelo("personagem", str(p["modelo"]), "", Vector3(0.6, 1.6, 0.6))
	c.set_meta("traje_fem", p["fem"])
	return c


## Tablado, tapete, cortina com pregas e as lâmpadas do camarim. Serve pro palco, pro retrato do fim e pro álbum.
static func montar_provador(pai: Node3D, tipo: String, lampadas: Array[MeshInstance3D] = []) -> void:
	var cor: Array = CORTINA[tipo]
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	(chao.mesh as PlaneMesh).size = Vector2(14, 8)
	chao.material_override = Forma.material(Color("#C9A27C") if tipo == "moda" else Color("#6A5499"), 0.15)
	pai.add_child(chao)
	for a: Array in [[0.74, 0.05, "#FFF6E6", 0.025], [0.64, 0.05, cor[1], 0.075]]:
		var disco := MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = a[0]
		m.bottom_radius = a[0] + 0.015
		m.height = a[1]
		m.radial_segments = 48
		m.rings = 1
		disco.mesh = m
		disco.material_override = Forma.material(Color(str(a[2])), 0.25)
		disco.position.y = a[3]
		pai.add_child(disco)
	var pano := MeshInstance3D.new()
	pano.mesh = _cortina(Color(str(cor[0])))
	pano.material_override = StandardMaterial3D.new()
	(pano.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
	(pano.material_override as StandardMaterial3D).roughness = 0.95
	(pano.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	pano.position = Vector3(0, 0, -1.35)
	pai.add_child(pano)
	var varao := MeshInstance3D.new()
	varao.mesh = BoxMesh.new()
	(varao.mesh as BoxMesh).size = Vector3(14, 0.09, 0.10)
	varao.material_override = Forma.material(Color(str(cor[1])), 0.5)
	varao.position = Vector3(0, 2.62, -1.30)
	pai.add_child(varao)
	for k in 11:  # o varal de lâmpadas
		var l := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.045
		s.height = 0.09
		s.radial_segments = 12
		s.rings = 6
		l.mesh = s
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("#FFE9B0")
		l.material_override = mat
		var x := (k - 5) * 0.52
		l.position = Vector3(x, 2.30 - 0.16 * cos(x * 2.4), -1.10)
		pai.add_child(l)
		lampadas.append(l)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.75, 0.55, 0)
	sol.light_energy = 0.60
	sol.light_color = Color("#FFF4E4")
	sol.shadow_enabled = bool(Graficos.perfil()["sombra"])
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 12.0
	sol.shadow_blur = 1.6
	sol.shadow_opacity = 0.6
	pai.add_child(sol)
	var contra := DirectionalLight3D.new()
	contra.rotation = Vector3(-0.5, 2.7, 0)
	contra.light_energy = 0.22
	contra.light_color = Color("#CFE0FF")
	contra.light_specular = 0.0
	pai.add_child(contra)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(str(cor[2]))
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF1E0")
	amb.environment.ambient_light_energy = 0.36
	pai.add_child(amb)


static func _cortina(cor: Color) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 280
	var fundo := func(x: float) -> float: return 0.075 * sin(x * 10.5) + 0.02 * sin(x * 23.0)
	for k in n + 1:
		var x := (float(k) / n - 0.5) * 14.0
		var z: float = fundo.call(x)
		var c := cor.darkened(clampf(0.34 - z * 3.6, 0.0, 0.55))
		var nn := Vector3(-0.79 * cos(x * 10.5), 0, 1).normalized()
		for y: float in [0.0, 2.62]:
			s.set_color(c.darkened(0.18) if y == 0.0 else c)
			s.set_normal(nn)
			s.add_vertex(Vector3(x, y, z))
	for k in n:
		var i := k * 2
		for v: int in [i, i + 1, i + 2, i + 1, i + 3, i + 2]:
			s.add_index(v)
	return s.commit()


func _topo(sim: bool) -> void:
	if is_instance_valid(tela) and is_instance_valid(tela.loja) and tela.loja.hud != null and tela.loja.hud.has_method("mostrar_topo"):
		tela.loja.hud.mostrar_topo(sim)


# --- A tela ---------------------------------------------------------------------------------------------

func _montar_ui() -> void:
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	_montar_pedido()
	_montar_acervo()
	_balao = PanelContainer.new()
	_balao.name = "Fala"
	var fundo := Tema.cartao(12.0)
	fundo.bg_color = BRANCO
	_balao.add_theme_stylebox_override("panel", fundo)
	_balao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_balao.visible = false
	add_child(_balao)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_balao.add_child(v)
	_coracoes = Tema.rotulo("", 24, Tema.ALERTA)
	_coracoes.visible = false
	v.add_child(_coracoes)
	_balao_txt = Tema.rotulo("", 19, Tema.DESTAQUE)
	_balao_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_balao_txt.custom_minimum_size.x = 230
	v.add_child(_balao_txt)
	_fotografo = Vitrine.new(Vector2i(192, 192))
	_fotografo.de_perto()
	_fotografo.foto_pronta.connect(_chegou_foto)
	add_child(_fotografo)
	if tela.bt_x != null:
		tela.bt_x.move_to_front()


func _montar_pedido() -> void:
	var caixa := PanelContainer.new()
	caixa.name = "Pedido"
	caixa.add_theme_stylebox_override("panel", Tema.cartao(12.0))
	caixa.position = Vector2(12, 12)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(caixa)
	_esq = VBoxContainer.new()
	_esq.add_theme_constant_override("separation", 4)
	_esq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(_esq)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_esq.add_child(h)
	var quem := PedidoEstilo.quem(pedido)
	h.add_child(_linha(quem if quem != "" else Dados.t("prov_pede_" + str(pedido["tipo"])), 19, Tema.DESTAQUE))
	h.add_child(_linha("★".repeat(int(pedido["dif"])) + "☆".repeat(3 - int(pedido["dif"])), 18, Tema.fraco(0.8)))
	if int(pedido["rar"]) > 0:
		h.add_child(_linha(Dados.t("prov_rar_%d" % int(pedido["rar"])), 17, cor_rar(int(pedido["rar"]))))
	if pedido["febre"]:
		h.add_child(_linha("🔥", 18, Tema.ALERTA))
	_fala = Tema.rotulo("“%s”" % PedidoEstilo.chave(pedido, "fala"), 19)
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fala.custom_minimum_size.x = 500
	_esq.add_child(_fala)
	_notas = Tema.rotulo("", 17, Tema.DESTAQUE)
	_notas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notas.custom_minimum_size.x = 500
	_notas.visible = false
	_esq.add_child(_notas)
	_bt_pergunta = Tema.botao("", perguntar, Vector2(190, 62))
	_bt_pergunta.name = "Perguntar"
	_bt_espelho = Tema.botao("", espelho, Vector2(190, 62))
	_bt_espelho.name = "Espelho"
	for b: Button in [_bt_pergunta, _bt_espelho]:
		b.focus_mode = Control.FOCUS_NONE
		Tema.letra(b, 19)
		_ui.add_child(b)
	_contar_botoes()


static func cor_rar(r: int) -> Color:
	return [Tema.TEXTO, Color("#2F7FB8"), Color("#8A3FB5"), Color("#C07A10")][r]


func _linha(t: String, tam: int, cor: Color) -> Label:
	var l := Tema.rotulo(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _contar_botoes() -> void:
	var faltam := PedidoEstilo.perguntas_max() - int(pedido["perguntas"])
	_bt_pergunta.text = Dados.t("prov_perguntar", {"n": faltam})
	_bt_pergunta.disabled = faltam <= 0
	var olha := PedidoEstilo.espelhos_max(pedido) - int(pedido["espelhos"])
	_bt_espelho.text = Dados.t("prov_espelho", {"n": olha})
	_bt_espelho.disabled = olha <= 0
	Tema.pintar_botao(_bt_pergunta, Tema.CREME)
	Tema.pintar_botao(_bt_espelho, Color("#BFE3EE"))


func _montar_acervo() -> void:
	_dir = PanelContainer.new()
	_dir.name = "Acervo"
	_dir.add_theme_stylebox_override("panel", Tema.cartao(12.0))
	_ui.add_child(_dir)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_dir.add_child(v)
	var abas := GridContainer.new()
	abas.columns = 10
	abas.add_theme_constant_override("h_separation", 4)
	v.add_child(abas)
	for l: String in ORDEM:
		var b := Tema.botao("", mostrar.bind(l), Vector2(50, 62))
		b.name = "Aba_" + l
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = Dados.t("prov_lugar_" + l)
		var f := TextureRect.new()
		f.name = "Foto"
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(f)
		f.position = Vector2(2, 4)
		f.size = Vector2(46, 48)
		abas.add_child(b)
		_abas[l] = b
	_nome = Tema.rotulo("", 20, Tema.DESTAQUE)
	_nome.clip_text = true
	v.add_child(_nome)
	_rolo = ScrollContainer.new()
	_rolo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_rolo)
	_tons = HBoxContainer.new()
	_tons.name = "Tons"
	_tons.add_theme_constant_override("separation", 8)
	_tons.custom_minimum_size.y = 58
	v.add_child(_tons)
	var pe := HBoxContainer.new()
	pe.add_theme_constant_override("separation", 8)
	v.add_child(pe)
	var ac := Tema.botao(Dados.t("prov_colecoes"), abrir_colecoes, Vector2(0, 64))
	ac.name = "Colecoes"
	ac.focus_mode = Control.FOCUS_NONE
	ac.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Tema.letra(ac, 19)
	Tema.pintar_botao(ac, Tema.CREME)
	pe.add_child(ac)
	_bt_pronto = Tema.botao(Dados.t("prov_pronto"), pronto, Vector2(0, 64))
	_bt_pronto.name = "Pronto"
	_bt_pronto.focus_mode = Control.FOCUS_NONE
	_bt_pronto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Tema.letra(_bt_pronto, 23)
	Tema.pintar_botao(_bt_pronto, Tema.SUCESSO)
	pe.add_child(_bt_pronto)


static func foto_de(id: String, tom := 0) -> String:
	return "traje:%s:%d" % [id, tom]


## Abre um lugar do corpo: as peças dele na grade e a câmera nele.
func mostrar(lugar: String) -> void:
	if terminou:
		return
	aba = lugar
	_foco = Vector2(SECOES[lugar][0], SECOES[lugar][1])
	_giro_quer = PI * 0.84 if lugar == "costas" else 0.24
	for c in _rolo.get_children():
		_rolo.remove_child(c)
		c.queue_free()
	_rolo.scroll_vertical = 0
	_grade = GridContainer.new()
	_grade.columns = 4
	_grade.add_theme_constant_override("h_separation", 8)
	_grade.add_theme_constant_override("v_separation", 8)
	_rolo.add_child(_grade)
	var ids := Estilo.acervo(pedido["tipo"], lugar)
	var fotos := ORDEM.map(func(l): return foto_de(str(look[l]["id"]), int(look[l]["tom"])) if look.has(l) else foto_de(FOTO_DA_ABA[pedido["tipo"]][l]))
	for id: String in ids:
		_grade.add_child(_cartao(id))
		fotos.append(foto_de(id))
	_fotografo._fila.clear()
	_fotografo.fotografar(fotos)
	_marcar()


func _cartao(id: String) -> Button:
	var b := Button.new()
	b.name = "Peca_" + id
	b.custom_minimum_size = Vector2(147, 142)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(tocar_peca.bind(id))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 6
	v.offset_bottom = -8
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var foto := TextureRect.new()
	foto.name = "Foto"
	foto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foto.texture = Vitrine.fotos.get(foto_de(id))
	v.add_child(foto)
	var n := _linha(Estilo.nome(id), 16, Tema.TEXTO)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(n)
	return b


func _chegou_foto(id: String, tex: Texture2D) -> void:
	var p := id.split(":")
	if p[0] != "traje":
		return
	var b := _grade.get_node_or_null("Peca_" + p[1]) if is_instance_valid(_grade) else null
	if b != null and int(p[2]) == 0:
		(b.find_child("Foto", true, false) as TextureRect).texture = tex
	_icones()


func _icones() -> void:
	for l: String in ORDEM:
		var k := foto_de(str(look[l]["id"]), int(look[l]["tom"])) if look.has(l) else foto_de(FOTO_DA_ABA[pedido["tipo"]][l])
		((_abas[l] as Button).get_node("Foto") as TextureRect).texture = Vitrine.fotos.get(k)


## Pinta o que está escolhido: abas vestidas, cartão marcado e os tons da peça.
func _marcar() -> void:
	for l: String in ORDEM:
		Tema.pintar_botao(_abas[l], Tema.DESTAQUE if l == aba else Color("#CDE8C4") if look.has(l) else Tema.CREME)
		((_abas[l] as Button).get_node("Foto") as TextureRect).modulate = BRANCO if look.has(l) or l == aba else Color(1, 1, 1, 0.6)
	_icones()
	var meu := str(look.get(aba, {}).get("id", ""))
	for b: Button in _grade.get_children():
		Tema.pintar_botao(b, Color("#FFE39A") if b.name == "Peca_" + meu else Tema.LANCHONETE_CREME)
	_nome.text = Dados.t("prov_lugar_" + aba) + (" · " + Estilo.nome(meu) if meu != "" else "")
	Forma.remover_filhos(_tons)
	if meu == "":
		var l := Tema.rotulo(Dados.t("prov_escolha"), 17, Tema.fraco(0.8))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tons.add_child(l)
		return
	var tons: Array = Estilo.peca(meu)["tons"]
	for k in tons.size():
		var b := Tema.botao("", tocar_tom.bind(k), Vector2(56, 56))
		b.name = "Tom_%d" % k
		b.focus_mode = Control.FOCUS_NONE
		var certo := k == int(look[aba]["tom"])
		for e in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(e, _bolinha(Color(str(tons[k][0])), certo))
		b.tooltip_text = PedidoEstilo.cores_ditas(Estilo.familias({"id": meu, "tom": k}))
		if (tons[k] as Array).size() > 1:  # a segunda cor no miolo
			var p := Panel.new()
			p.position = Vector2(17, 17)
			p.size = Vector2(22, 22)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_theme_stylebox_override("panel", _bolinha(Color(str(tons[k][1])), false, 2))
			b.add_child(p)
			p.position = Vector2(17, 17)
		_tons.add_child(b)
	var tirar := Tema.botao(Dados.t("prov_tirar"), tirar_peca, Vector2(110, 56))
	tirar.name = "Tirar"
	tirar.focus_mode = Control.FOCUS_NONE
	Tema.letra(tirar, 18)
	_tons.add_child(tirar)


static func _bolinha(cor: Color, marcado: bool, borda := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(30)
	s.border_color = Tema.DESTAQUE if marcado else cor.darkened(0.35)
	s.set_border_width_all(6 if marcado else borda)
	return s


# --- Vestir ---------------------------------------------------------------------------------------------

func tocar_peca(id: String) -> void:
	if terminou:
		return
	var lugar := str(Estilo.peca(id)["lugar"])
	if look.has(lugar) and str(look[lugar]["id"]) == id:
		tirar_peca()
		return
	var antes := look.keys()
	look = Estilo.por(look, id, 0)
	_vestiu()
	Visuais.tocar("cabide_arara", -6.0)
	for l: String in antes:
		if not look.has(l):  # o vestido tirou a calça
			dizer(Dados.t("prov_cobre"), 2.2)
			return
	match PedidoEstilo.reacao(pedido, id):
		1: dizer(Dados.t("prov_gostei_%d" % (1 + randi() % 4)), 1.8, "feliz")
		-1: dizer(Dados.t("prov_nao_gostei_%d" % (1 + randi() % 3)), 1.8, "medio")


func tocar_tom(k: int) -> void:
	if terminou or not look.has(aba):
		return
	look[aba]["tom"] = k
	Visuais.tocar("pop_ui", -10.0)
	_vestiu()


func tirar_peca() -> void:
	if terminou or not look.has(aba):
		return
	look.erase(aba)
	Visuais.tocar("pop_ui", -12.0)
	_vestiu()


func _vestiu() -> void:
	pedido["look"] = look
	Traje.vestir(_corpo, look, true)
	Efeitos.pulinho(_corpo, 0.05)
	_marcar()
	var fotos := []
	for l: String in look:
		fotos.append(foto_de(str(look[l]["id"]), int(look[l]["tom"])))
	_fotografo.fotografar(fotos)


# --- Conversar ------------------------------------------------------------------------------------------

func perguntar() -> void:
	if terminou or int(pedido["perguntas"]) >= PedidoEstilo.perguntas_max():
		return
	var n := int(pedido["perguntas"])
	var r := PedidoEstilo.resposta(pedido, n)
	pedido["perguntas"] = n + 1
	dizer(r, 6.0, "medio")
	if n < 2:  # o que ele contou fica anotado na ficha
		_notas.text += ("\n" if _notas.text != "" else "") + "✎ " + r
		_notas.visible = true
	Visuais.tocar("anotar", -8.0)
	_contar_botoes()


func espelho() -> void:
	if terminou or int(pedido["espelhos"]) >= PedidoEstilo.espelhos_max(pedido):
		return
	if not look.has("tronco"):
		dizer(Dados.t("prov_de_provador"), 3.0, "medio")
		return
	pedido["espelhos"] = int(pedido["espelhos"]) + 1
	_foco = Vector2(0.74, 1.85)
	_giro = wrapf(_giro, -PI, PI)
	_giro_quer = 0.0
	var r := PedidoEstilo.no_espelho(pedido)
	dizer(r["fala"], 5.5, "feliz" if int(r["coracoes"]) >= 4 else "medio")
	_coracoes.text = "♥".repeat(int(r["coracoes"])) + "♡".repeat(5 - int(r["coracoes"]))
	_coracoes.visible = true
	_contar_botoes()


func dizer(texto: String, dura := 2.6, humor := "") -> void:
	_coracoes.visible = false
	_balao_txt.text = "“%s”" % texto
	_balao_t = dura
	if humor != "":
		var som := "resmungo_" + humor
		Visuais.tocar(som, -7.0)


# --- As coleções ----------------------------------------------------------------------------------------

func abrir_colecoes() -> void:
	if terminou or _colecoes != null:
		return
	_colecoes = Control.new()
	_colecoes.name = "TelaColecoes"
	add_child(_colecoes)
	_colecoes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var veu := ColorRect.new()
	veu.color = Color(0.10, 0.06, 0.12, 0.62)
	_colecoes.add_child(veu)
	veu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", Tema.cartao(18.0))
	_colecoes.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	c.add_child(v)
	lista_de_colecoes(v, pedido["tipo"], func():
		fechar_colecoes()
		mostrar(aba)
		abrir_colecoes())
	var b := Tema.botao(Dados.t("fechar"), fechar_colecoes, Vector2(260, 60))
	b.name = "FecharColecoes"
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Tema.pintar_botao(b, Tema.SUCESSO)
	v.add_child(b)


func fechar_colecoes() -> void:
	if _colecoes != null:
		_colecoes.queue_free()
	_colecoes = null


## As coleções do acervo: o que a loja tem, o que falta pra abrir a próxima e o botão de comprar. Também aparece na tela da estação.
static func lista_de_colecoes(pai: Control, tipo: String, ao_comprar: Callable) -> void:
	pai.add_child(AppKit.rot(Dados.t("prov_colecoes_titulo", {"n": Estilo.acervo(tipo).size()}), 24, Tema.DESTAQUE))
	var rolo := ScrollContainer.new()
	rolo.custom_minimum_size = Vector2(880, 430)
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pai.add_child(rolo)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolo.add_child(v)
	for id: String in Estilo.colecoes(tipo):
		var d := Estilo.colecao(id)
		var t := Estilo.trava(id, tipo, Jogo.nivel_aqui())
		var c := AppKit.cartao(v, Color("#E7F0E2") if t == "tem" else Tema.LANCHONETE_CREME, 12)
		var h := AppKit.linha(c, 12)
		var w := AppKit.coluna(h, 0)
		w.add_child(AppKit.rot(Dados.t("tj_col_" + id), 21, Tema.DESTAQUE))
		w.add_child(AppKit.paragrafo(Dados.t("tj_col_%s_desc" % id), 16, Tema.fraco(0.85)))
		var n := Estilo.pecas_da_colecao(id).size()
		var falta := ""
		match t:
			"nivel": falta = Dados.t("prov_falta_nivel", {"n": int(d["nivel"])})
			"pratica": falta = Dados.t("prov_falta_pratica", {"n": int(d["pratica"]) - Estilo.feitos(tipo)})
			"dinheiro": falta = Dados.t("sem_dinheiro")
		w.add_child(AppKit.rot(Dados.t("prov_n_pecas", {"n": n}) + ("   " + falta if falta != "" else ""), 16, Tema.ALERTA if falta != "" else AppKit.VERDE))
		if t == "tem":
			h.add_child(AppKit.rot("✔", 30, AppKit.VERDE))
		else:
			var b := AppKit.botao(h, "R$ " + Dados.reais(float(d["preco"])), func():
				if comprar(id, tipo):
					ao_comprar.call(), Tema.SUCESSO, Vector2(160, 58), 20)
			b.name = "Comprar_" + id
			b.disabled = t != ""


static func comprar(id: String, tipo: String) -> bool:
	if Estilo.trava(id, tipo, Jogo.nivel_aqui()) != "" or not Jogo.gastar(float(Estilo.colecao(id)["preco"]), "equipamentos"):
		return false
	Estilo.estado()["colecoes"][id] = Jogo.dia
	Visuais.tocar("caixa_registradora", -4.0)
	Eventos.avisar(Dados.t("prov_comprou", {"nome": Dados.t("tj_col_" + id), "n": Estilo.pecas_da_colecao(id).size()}), "bom")
	return true


# --- O fim ----------------------------------------------------------------------------------------------

func pronto() -> void:
	if terminou:
		return
	if not look.has("tronco") or not (look.has("pernas") or Estilo.peca(str(look["tronco"]["id"])).get("inteiro", false)):
		dizer(Dados.t("prov_de_provador"), 3.5, "medio")
		return
	var n := Estilo.avaliar(look, pedido)
	if float(n["satisfacao"]) < 0.56 and not _avisou:  # uma chance de arrumar antes de ele aceitar o que tem
		_avisou = true
		dizer(Dados.t("prov_certeza") + " " + PedidoEstilo.falta(pedido), 5.0, "medio")
		return
	terminar(n)


func terminar(n: Dictionary) -> void:
	terminou = true
	fechar_colecoes()
	pedido["look"] = look
	pedido["satisfacao"] = float(n["satisfacao"])
	pedido["notas"] = n
	var nota := Estilo.nota(float(n["satisfacao"]))
	_ui.visible = false
	_balao.visible = false
	_balao_t = 0.0
	_foco = Vector2(0.92, 2.15)
	Visuais.tocar("cortina_provador", -3.0)
	var calma: bool = Acesso.calma
	var tw := create_tween()
	if not calma:
		tw.tween_property(self, "_giro", TAU, 1.5).from(0.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_giro_quer = 0.0
	tw.tween_callback(func():
		_giro = 0.0
		var som := "encaixe_" + nota
		Visuais.tocar(som, -4.0)
		_revelar(nota)
		if nota != "torto":
			Efeitos.rajada(_mundo, Vector3(0, 1.1, 0.2), Color(str(CORTINA[pedido["tipo"]][1])), 26, 0.05, 2.2)
			if nota == "perfeito":
				Efeitos.confete_tela(self)
				Visuais.tocar("comemoracao", -6.0))
	tw.tween_interval(3.4)
	tw.tween_callback(func(): acabou.emit(nota))


## Quem era, afinal. No cosplay é a hora em que o nome aparece.
func _revelar(nota: String) -> void:
	var p := PanelContainer.new()
	p.name = "Revelado"
	p.add_theme_stylebox_override("panel", Tema.cartao(18.0))
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	var certo := nota != "torto"
	var nome := PedidoEstilo.chave(pedido, "quem" if pedido["tipo"] == "cosplay" else "nome")
	var t := Tema.titulo(nome if certo else Dados.t("prov_quase"), 36)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := PedidoEstilo.chave(pedido, "obra") if pedido["tipo"] == "cosplay" else PedidoEstilo.quem(pedido)
	if not certo:
		sub = Dados.t("prov_era", {"nome": nome})
	if sub != "":
		var s := _linha(sub, 21, Tema.fraco(0.85))
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)
	var f := Tema.rotulo("“%s”" % Dados.t("prov_fim_%s_%d" % [nota, 1 + randi() % 3]), 22, Tema.DESTAQUE)
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f.custom_minimum_size.x = 430
	v.add_child(f)
	if certo and pedido["inedito"]:
		var a := _linha("📖 " + Dados.t("prov_pagina_nova"), 19, AppKit.VERDE)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(a)
	_revelado = p
	_por_cartao()
	Visuais.tocar("resmungo_feliz" if certo else "resmungo_bravo", -5.0)
	if not Acesso.calma:
		p.scale = Vector2.ONE * 0.6
		p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## O texto só sabe a altura que tem depois do primeiro desenho: confere a cada quadro.
func _por_cartao() -> void:
	if _revelado == null or not is_instance_valid(_revelado):
		return
	Tema.justo(_revelado)
	var a := get_viewport_rect().size
	_revelado.position = Vector2(a.x * 0.70 - _revelado.size.x / 2.0, a.y * 0.44 - _revelado.size.y / 2.0)
	_revelado.pivot_offset = _revelado.size / 2.0


# --- Todo quadro ----------------------------------------------------------------------------------------

func _largura_do_acervo() -> float:
	return 648.0


func _arrumar() -> void:
	var a := get_viewport_rect().size
	var esc := clampf(get_viewport().get_final_transform().get_scale().x, 0.5, 1.0 if Graficos.qualidade == "desempenho" else 2.0)
	var quer := Vector2i((a * esc).round())
	if _vp.size != quer:
		_vp.size = quer
	var w := _largura_do_acervo()
	_dir.position = Vector2(a.x - w - 12.0, 12.0)
	_dir.size = Vector2(w, a.y - 24.0)
	var livre := a.x - w - 24.0
	var ficha := _ui.get_node("Pedido") as Control
	_fala.custom_minimum_size.x = livre - 40.0
	_notas.custom_minimum_size.x = livre - 40.0
	Tema.justo(ficha)
	_bt_pergunta.position = Vector2(14, a.y - 76.0)
	_bt_espelho.position = Vector2(livre - 190.0, a.y - 76.0)
	Tema.justo(_balao)
	_balao.position = Vector2(livre - _balao.size.x - 2.0, a.y - 88.0 - _balao.size.y)


## Enquadra o cliente no espaço livre da esquerda, entre a ficha e os botões.
func _camera(delta: float) -> void:
	var a := get_viewport_rect().size
	var livre := Rect2(0, 0, a.x, a.y)
	if not terminou:
		var ficha := _ui.get_node("Pedido") as Control
		var y0 := ficha.position.y + ficha.size.y
		livre = Rect2(0, y0, a.x - _largura_do_acervo() - 24.0, a.y - y0 - 84.0)
	else:
		livre = Rect2(0, 0, a.x * 0.50, a.y)
	var alto := _foco.y * a.y / maxf(livre.size.y, 200.0)  # quantos metros a tela inteira mostra de alto
	alto = maxf(alto, 1.0 * a.y / maxf(livre.size.x, 200.0))
	var meio := livre.get_center()
	var x := (a.x / 2.0 - meio.x) / a.y * alto
	var y := 0.10 + _foco.y * 0.0 + _foco.x - (a.y / 2.0 - meio.y) / a.y * alto
	var quer := Vector3(x, y + 0.0, alto / (2.0 * tan(deg_to_rad(_cam.fov / 2.0))))
	var k := 1.0 - exp(-delta * 7.0)
	_cam.position = _cam.position.lerp(quer, k)
	_cam.rotation = Vector3.ZERO
	if not terminou and not _arrasta:
		_giro = lerpf(_giro, _giro_quer, k)
	_corpo.rotation.y = _giro


func _process(delta: float) -> void:
	if _vp == null or not is_inside_tree():
		return
	_t += delta
	_arrumar()
	_por_cartao()
	_camera(delta)
	_balao_t -= delta
	_balao.visible = _balao_t > 0.0 and not terminou
	if not Acesso.calma:
		for k in _luzes.size():
			(_luzes[k].material_override as StandardMaterial3D).albedo_color = Color("#FFE9B0").darkened(0.16 + 0.16 * sin(_t * 2.2 + k * 1.3))


func _gui_input(e: InputEvent) -> void:
	if terminou:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_arrasta = e.pressed
		if not e.pressed:
			_giro_quer = _giro
	elif e is InputEventMouseMotion and _arrasta:
		_giro += e.relative.x * 0.011
		_giro_quer = _giro


func satisfacao() -> float:
	return float(Estilo.avaliar(look, pedido)["satisfacao"])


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
