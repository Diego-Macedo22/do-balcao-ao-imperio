extends Node
## Ponto de entrada: configura os controles, mostra o menu inicial e abre a loja.

const LOGO := "res://assets/ui/logo.svg"
const LOGO_CURVAS := "res://assets/ui/logo_curvas.svg"  # o letreiro em curvas (o Godot não desenha <text>)
const MENU_FUNDO := "res://assets/ui/menu_fundo.png"

var _menu: Control
var _loja: Loja
var _carregando := false


func _ready() -> void:
	Laboratorio.sair()  # voltou pro menu: o save que vale é o da carreira
	Laboratorio.separar_demo_antiga()
	_mostrar_menu()


# --- Menu inicial ---------------------------------------------------------------

func _mostrar_menu(animar := true) -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	_menu = Control.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.theme = Tema.criar()
	camada.add_child(_menu)
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(fundo)
	if ResourceLoader.exists(MENU_FUNDO):  # ilustração da Marin
		var arte := TextureRect.new()
		arte.texture = load(MENU_FUNDO)  # 2400×1080, já sem faixas: cobre o 20:9 do celular
		arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		arte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_menu.add_child(arte)
	# Com a ilustração, o menu fica no céu (metade de cima) e deixa a lanchonete à mostra.
	var com_arte := ResourceLoader.exists(MENU_FUNDO)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if com_arte else Control.PRESET_FULL_RECT)
	if com_arte:
		centro.offset_top = 16
		centro.offset_bottom = 380
	_menu.add_child(centro)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 10 if com_arte else 18)
	caixa.custom_minimum_size = Vector2(620, 0)
	centro.add_child(caixa)
	var titulo: Control
	if ResourceLoader.exists(LOGO):  # logo da Marin
		titulo = _logo()
	else:
		var l := Tema.titulo(Dados.t("titulo_jogo"), 72, Tema.DESTAQUE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titulo = l
	titulo.name = "Titulo"
	caixa.add_child(titulo)
	var sub := _plaquinha(Tema.rotulo(Dados.t("subtitulo"), 22, Tema.TEXTO))
	caixa.add_child(sub)
	var fileira := HFlowContainer.new()  # quebra em duas linhas em tela estreita (tablet 4:3)
	fileira.alignment = FlowContainer.ALIGNMENT_CENTER
	fileira.add_theme_constant_override("h_separation", 20)
	fileira.add_theme_constant_override("v_separation", 12)
	fileira.custom_minimum_size.x = minf(1180.0, get_viewport().get_visible_rect().size.x - 40.0)
	caixa.add_child(fileira)
	var botoes: Array[Control] = []
	var salvo := Jogo.carregar()
	if salvo:
		botoes.append(Tema.botao(Dados.t("menu_continuar", {"dia": Jogo.dia}), _iniciar_loja, Vector2(300, 72)))
	botoes.append(Tema.botao(Dados.t("menu_novo"), (_confirmar_novo if salvo else _nova_carreira).bind(camada), Vector2(300, 72)))
	var bt_demo := Tema.botao(Dados.t("menu_demo"), _abrir_laboratorio.bind(camada), Vector2(320, 72))
	bt_demo.name = "Demo"
	Tema.pintar_botao(bt_demo, Tema.DESTAQUE)
	Tema.por_icone(bt_demo, "acao_mexer", 48)
	botoes.append(bt_demo)
	var bt_graficos := Tema.botao(Dados.t("pausa_graficos", {"qual": Graficos.nome()}), func(): pass, Vector2(250, 72))
	bt_graficos.pressed.connect(func():
		Graficos.definir(Graficos.proxima())
		bt_graficos.text = Dados.t("pausa_graficos", {"qual": Graficos.nome()}))
	botoes.append(bt_graficos)
	var bt_opcoes := Tema.botao(Dados.t("pausa_opcoes"), _abrir_opcoes.bind(camada), Vector2(380, 72))
	bt_opcoes.name = "Opcoes"
	botoes.append(bt_opcoes)
	var bt_sair := Tema.botao(Dados.t("menu_sair"), func(): get_tree().quit(), Vector2(180, 72))
	bt_sair.name = "SairDoJogo"
	Tema.pintar_botao(bt_sair, Tema.ALERTA.darkened(0.15))
	botoes.append(bt_sair)
	for b in botoes:
		fileira.add_child(b)
	_menu.add_child(_idiomas_no_canto())
	_menu.add_child(_versao_no_canto())
	if animar and not Acesso.calma:
		_animar_menu(titulo, sub, botoes)


## Os três idiomas sempre à vista, embaixo: quem não lê português não precisa procurar.
func _idiomas_no_canto() -> Control:
	var h := HBoxContainer.new()
	h.name = "Idiomas"
	h.add_theme_constant_override("separation", 10)
	for b in TelaOpcoes.botoes_idioma(Vector2(0, 56)):
		b.pressed.connect(_refazer_menu, CONNECT_DEFERRED)
		h.add_child(b)
	h.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	h.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h.grow_vertical = Control.GROW_DIRECTION_BEGIN
	h.offset_bottom = -18
	return h


func _versao_no_canto() -> Control:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/versao.json"))
	var d: Dictionary = v if v is Dictionary else {}
	var l := Tema.rotulo(("v%s %s" % [d.get("versao", ""), d.get("commit", "")]).strip_edges(), 18, Tema.TEXTO)
	l.name = "Versao"
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var p := _plaquinha(l)
	p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_right = -18
	p.offset_bottom = -18
	return p


func _refazer_menu() -> void:
	if is_instance_valid(_menu):
		_menu.get_parent().queue_free()
	_mostrar_menu(false)


## Demo & Testes: o único botão de testes do jogo (TelaLaboratorio escolhe o que abrir).
func _abrir_laboratorio(camada: CanvasLayer) -> void:
	var t := TelaLaboratorio.new()
	t.abriu.connect(_iniciar_loja)
	camada.add_child(t)


func _abrir_opcoes(camada: CanvasLayer) -> void:
	var t := TelaOpcoes.new()
	t.fechou.connect(_refazer_menu, CONNECT_DEFERRED)
	camada.add_child(t)


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_menu) and _menu.is_inside_tree():
		TelaBase.focar_primeiro(_menu, event)


## Título cai do alto e quica, depois fica balançando de leve; botões entram um de cada vez.
func _animar_menu(titulo: Control, sub: Control, botoes: Array[Control]) -> void:
	await get_tree().process_frame  # deixa o container posicionar antes de animar
	if not is_instance_valid(titulo):
		return
	titulo.pivot_offset = titulo.size / 2.0
	var y_titulo := titulo.position.y
	titulo.position.y -= 420.0
	var tw := titulo.create_tween()
	tw.tween_property(titulo, "position:y", y_titulo, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		var bob := titulo.create_tween().set_loops()
		bob.tween_property(titulo, "rotation", 0.025, 1.2).set_trans(Tween.TRANS_SINE)
		bob.tween_property(titulo, "rotation", -0.025, 1.2).set_trans(Tween.TRANS_SINE))
	sub.modulate.a = 0.0
	sub.create_tween().tween_property(sub, "modulate:a", 1.0, 0.4).set_delay(0.6)
	for i in botoes.size():
		var b := botoes[i]
		b.pivot_offset = b.size / 2.0
		b.scale = Vector2.ZERO
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.35).set_delay(0.75 + 0.12 * i) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Logo da Marin: o hambúrguer vem do SVG; o letreiro é montado com a fonte do jogo,
## porque o importador de SVG do Godot não desenha <text>.
func _logo() -> Control:
	if ResourceLoader.exists(LOGO_CURVAS):
		var arte := TextureRect.new()
		arte.texture = load(LOGO_CURVAS)
		arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		arte.custom_minimum_size = Vector2(680, 210)
		return arte
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 18)
	var svg: Texture2D = load(LOGO)
	var k := svg.get_width() / 1100.0  # viewBox do logo.svg
	var recorte := AtlasTexture.new()
	recorte.atlas = svg
	recorte.region = Rect2(Vector2(76, 58) * k, Vector2(250, 222) * k)
	var burger := TextureRect.new()
	burger.texture = recorte
	burger.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	burger.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	burger.custom_minimum_size = Vector2(170, 150)
	linha.add_child(burger)
	var nome := VBoxContainer.new()
	nome.add_theme_constant_override("separation", -26)
	nome.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_child(nome)
	for parte: Array in [["Do Balcão", Tema.TEXTO], ["ao Império", Tema.DESTAQUE]]:
		var l := Tema.titulo(parte[0], 84, parte[1])
		l.add_theme_font_override("font", Tema.fonte(true))
		l.add_theme_color_override("font_outline_color", Tema.SUPERFICIE)
		l.add_theme_constant_override("outline_size", 18)
		l.add_theme_color_override("font_shadow_color", Color(Tema.TEXTO, 0.35))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		nome.add_child(l)
	return linha


## Cartão creme por trás de um texto, para ler bem em cima da ilustração.
func _plaquinha(conteudo: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(Tema.SUPERFICIE, 0.92)
	estilo.set_corner_radius_all(18)
	estilo.content_margin_left = 22
	estilo.content_margin_right = 22
	estilo.content_margin_top = 6
	estilo.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", estilo)
	if conteudo is Label:
		(conteudo as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		(conteudo as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	p.add_child(conteudo)
	return p


## Nova carreira: personagem, negócio, fachada e como começar (TelaInicio). Nada é gravado antes do último passo.
## Já tem jogo salvo: começar outro apaga esse, então pergunta antes.
func _confirmar_novo(camada: CanvasLayer) -> void:
	var fundo := ColorRect.new()
	fundo.name = "ConfirmarNovo"
	fundo.theme = _menu.theme
	fundo.color = Color(0, 0, 0, 0.55)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(centro)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Tema.cartao(30.0))
	centro.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	painel.add_child(v)
	var l := Tema.rotulo(Dados.t("cv_novo_confirma", {"dia": Jogo.dia}), 26)
	l.custom_minimum_size.x = 640
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	var nao := Tema.botao(Dados.t("acao_cancelar"), fundo.queue_free, Vector2(240, 72))
	nao.name = "Nao"
	h.add_child(nao)
	var sim := Tema.botao(Dados.t("cv_novo_sim"), func():
		fundo.queue_free()
		_nova_carreira(camada), Vector2(360, 72))
	sim.name = "Sim"
	Tema.pintar_botao(sim, Tema.ALERTA.darkened(0.15))
	h.add_child(sim)


func _nova_carreira(camada: CanvasLayer) -> void:
	var t := TelaInicio.new()
	t.comecar.connect(_iniciar_loja)
	camada.add_child(t)


func _iniciar_loja() -> void:
	if _carregando:
		return
	_carregando = true
	var unidade := str(Imperio.unidade(Imperio.atual()).get("nome", ""))
	var carga := Carregamento.abrir(get_tree(), Jogo.ramo, Imperio.nome(Imperio.atual()) if unidade != "" else Dados.t("titulo_jogo"))
	_menu.get_parent().queue_free()
	_loja = await carga.carregar_loja(self)
	carga.fechar()
	_carregando = false
